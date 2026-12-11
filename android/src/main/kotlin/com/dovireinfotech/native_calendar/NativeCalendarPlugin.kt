package com.dovireinfotech.native_calendar

import android.Manifest
import android.content.ActivityNotFoundException
import android.content.ContentUris
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.content.pm.PackageInfo
import android.content.pm.PackageManager
import android.os.Build
import android.provider.CalendarContract.Calendars
import android.provider.CalendarContract.Events
import android.provider.CalendarContract.Reminders
import android.util.Log
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.PluginRegistry
import java.util.TimeZone

class NativeCalendarPlugin :
    FlutterPlugin,
    ActivityAware,
    NativeCalendarHostApi,
    PluginRegistry.RequestPermissionsResultListener {

    private var context: Context? = null
    private var activityBinding: ActivityPluginBinding? = null
    private var pendingPermission: ((Result<PlatformPermission>) -> Unit)? = null

    private companion object {
        const val TAG = "NativeCalendarPlugin"
        const val PERMISSION_REQUEST_CODE = 0x4E43
        const val PREFS = "flutter_native_calendar"
        const val PREF_REQUESTED = "permission_requested"
        const val EVENT_MIME_TYPE = "vnd.android.cursor.dir/event"
    }

    // ------------------------------------------------------------------------------------------------------------------

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        NativeCalendarHostApi.setUp(binding.binaryMessenger, this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        NativeCalendarHostApi.setUp(binding.binaryMessenger, null)
        context = null
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) = attach(binding)

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) = attach(binding)

    // A request survives a configuration change: the result reaches the listener on the new binding.
    override fun onDetachedFromActivityForConfigChanges() = detach()

    override fun onDetachedFromActivity() {
        detach()
        completePendingPermission()
    }

    private fun attach(binding: ActivityPluginBinding) {
        activityBinding = binding
        binding.addRequestPermissionsResultListener(this)
    }

    private fun detach() {
        activityBinding?.removeRequestPermissionsResultListener(this)
        activityBinding = null
    }

    // ------------------------------------------------------------------------------------------------------------------

    override fun getPlatformVersion(): String = "Android ${Build.VERSION.RELEASE}"

    override fun openEditor(event: PlatformEvent, callback: (Result<PlatformEditorResult>) -> Unit) {
        val ctx = context ?: return callback(notAttached())
        try {
            validateEvent(event, TimeZone.getAvailableIDs().toSet())
            val intent = Intent(Intent.ACTION_INSERT).setDataAndType(Events.CONTENT_URI, EVENT_MIME_TYPE)
            for ((key, value) in editorExtras(event, TimeZone.getDefault())) {
                when (value) {
                    is String -> intent.putExtra(key, value)
                    is Long -> intent.putExtra(key, value)
                    is Int -> intent.putExtra(key, value)
                    is Boolean -> intent.putExtra(key, value)
                }
            }
            if (intent.resolveActivity(ctx.packageManager) == null) {
                throw calendarError(
                    ErrorCodes.CALENDAR_APP_UNAVAILABLE,
                    "No app on this device handles ACTION_INSERT for events.",
                )
            }
            val activity = activityBinding?.activity
            if (activity != null) {
                activity.startActivity(intent)
            } else {
                ctx.startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
            }
            // Calendar apps do not report whether the person saved the event.
            callback(Result.success(PlatformEditorResult.UNKNOWN))
        } catch (e: ActivityNotFoundException) {
            callback(Result.failure(calendarError(ErrorCodes.CALENDAR_APP_UNAVAILABLE, e.message ?: "No calendar app.")))
        } catch (e: Exception) {
            callback(Result.failure(asCalendarError(e)))
        }
    }

    override fun insertEvent(event: PlatformEvent, callback: (Result<String>) -> Unit) {
        val ctx = context ?: return callback(notAttached())
        try {
            validateEvent(event, TimeZone.getAvailableIDs().toSet())
            requireGranted(ctx, Manifest.permission.WRITE_CALENDAR)
            val calendarId = event.androidCalendarId ?: run {
                requireGranted(ctx, Manifest.permission.READ_CALENDAR)
                pickCalendar(queryCalendars(ctx)) ?: throw calendarError(
                    ErrorCodes.NO_WRITABLE_CALENDAR,
                    "No visible, synced and writable calendar found.",
                )
            }
            val uri = ctx.contentResolver.insert(
                Events.CONTENT_URI,
                contentValuesOf(eventValues(event, calendarId, TimeZone.getDefault())),
            ) ?: throw calendarError(ErrorCodes.UNKNOWN, "The calendar provider did not insert the event.")
            val eventId = ContentUris.parseId(uri)
            insertReminders(ctx, eventId, event.reminderMinutes)
            callback(Result.success(eventId.toString()))
        } catch (e: Exception) {
            callback(Result.failure(asCalendarError(e)))
        }
    }

    // ------------------------------------------------------------------------------------------------------------------

    override fun permissionStatus(): PlatformPermission {
        val ctx = context ?: return PlatformPermission.NOT_DETERMINED
        val write = isGranted(ctx, Manifest.permission.WRITE_CALENDAR)
        val read = isGranted(ctx, Manifest.permission.READ_CALENDAR)
        return when {
            write && read -> PlatformPermission.FULL_ACCESS
            write -> PlatformPermission.WRITE_ONLY
            wasRequested(ctx) -> PlatformPermission.DENIED
            else -> PlatformPermission.NOT_DETERMINED
        }
    }

    override fun requestPermission(access: PlatformAccess, callback: (Result<PlatformPermission>) -> Unit) {
        val ctx = context ?: return callback(notAttached())
        val declared = declaredPermissions(ctx)
        val needed = mutableListOf(Manifest.permission.WRITE_CALENDAR)
        // READ_CALENDAR lets an insert pick a calendar, so a write-only request asks for it when the app declares it.
        if (access == PlatformAccess.FULL_ACCESS || Manifest.permission.READ_CALENDAR in declared) {
            needed += Manifest.permission.READ_CALENDAR
        }
        needed.firstOrNull { it !in declared }?.let {
            return callback(Result.failure(missingManifestPermission(it)))
        }
        if (needed.all { isGranted(ctx, it) } || Build.VERSION.SDK_INT < Build.VERSION_CODES.M) {
            return callback(Result.success(permissionStatus()))
        }
        if (pendingPermission != null) {
            return callback(
                Result.failure(calendarError(ErrorCodes.REQUEST_IN_PROGRESS, "A permission request is already open.")),
            )
        }
        val activity = activityBinding?.activity ?: return callback(
            Result.failure(calendarError(ErrorCodes.UNKNOWN, "A permission request needs a foreground activity.")),
        )
        ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().putBoolean(PREF_REQUESTED, true).apply()
        pendingPermission = callback
        activity.requestPermissions(needed.toTypedArray(), PERMISSION_REQUEST_CODE)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ): Boolean {
        if (requestCode != PERMISSION_REQUEST_CODE) return false
        completePendingPermission()
        return true
    }

    private fun completePendingPermission() {
        val callback = pendingPermission ?: return
        pendingPermission = null
        callback(Result.success(permissionStatus()))
    }

    // ------------------------------------------------------------------------------------------------------------------

    private fun isGranted(ctx: Context, permission: String): Boolean =
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) {
            permission in declaredPermissions(ctx)
        } else {
            ctx.checkSelfPermission(permission) == PackageManager.PERMISSION_GRANTED
        }

    private fun requireGranted(ctx: Context, permission: String) {
        if (isGranted(ctx, permission)) return
        if (permission !in declaredPermissions(ctx)) throw missingManifestPermission(permission)
        throw calendarError(
            ErrorCodes.PERMISSION_DENIED,
            "$permission is not granted. Call requestPermission() first.",
            permission,
        )
    }

    private fun declaredPermissions(ctx: Context): Set<String> {
        val pm = ctx.packageManager
        val info: PackageInfo = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            pm.getPackageInfo(
                ctx.packageName,
                PackageManager.PackageInfoFlags.of(PackageManager.GET_PERMISSIONS.toLong()),
            )
        } else {
            @Suppress("DEPRECATION")
            pm.getPackageInfo(ctx.packageName, PackageManager.GET_PERMISSIONS)
        }
        return info.requestedPermissions?.toSet() ?: emptySet()
    }

    private fun wasRequested(ctx: Context): Boolean =
        ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getBoolean(PREF_REQUESTED, false)

    private fun missingManifestPermission(permission: String) = calendarError(
        ErrorCodes.MISSING_MANIFEST_PERMISSION,
        "Add <uses-permission android:name=\"$permission\" /> to android/app/src/main/AndroidManifest.xml.",
        permission,
    )

    // ------------------------------------------------------------------------------------------------------------------

    private fun queryCalendars(ctx: Context): List<CalendarRow> {
        val projection = arrayOf(
            Calendars._ID,
            Calendars.VISIBLE,
            Calendars.IS_PRIMARY,
            Calendars.SYNC_EVENTS,
            Calendars.CALENDAR_ACCESS_LEVEL,
        )
        val rows = mutableListOf<CalendarRow>()
        ctx.contentResolver.query(Calendars.CONTENT_URI, projection, null, null, null)?.use { cursor ->
            while (cursor.moveToNext()) {
                rows += CalendarRow(
                    id = cursor.getLong(0),
                    visible = cursor.getInt(1) == 1,
                    isPrimary = !cursor.isNull(2) && cursor.getInt(2) == 1,
                    syncEvents = cursor.getInt(3) == 1,
                    accessLevel = cursor.getInt(4),
                )
            }
        }
        return rows
    }

    private fun insertReminders(ctx: Context, eventId: Long, minutes: List<Long>) {
        for (minute in minutes) {
            val values = ContentValues().apply {
                put(Reminders.EVENT_ID, eventId)
                put(Reminders.MINUTES, minute.toInt())
                put(Reminders.METHOD, Reminders.METHOD_ALERT)
            }
            // The event exists at this point, so a failed reminder must not turn the insert into an error.
            try {
                ctx.contentResolver.insert(Reminders.CONTENT_URI, values)
            } catch (e: Exception) {
                Log.w(TAG, "Event $eventId was created, but a $minute-minute reminder failed.", e)
            }
        }
    }

    private fun contentValuesOf(map: Map<String, Any>) = ContentValues().apply {
        for ((key, value) in map) {
            when (value) {
                is String -> put(key, value)
                is Long -> put(key, value)
                is Int -> put(key, value)
            }
        }
    }

    private fun asCalendarError(e: Exception): CalendarFlutterError = when (e) {
        is CalendarFlutterError -> e
        is SecurityException -> calendarError(ErrorCodes.PERMISSION_DENIED, e.message ?: "Calendar access denied.")
        is IllegalArgumentException ->
            calendarError(ErrorCodes.INVALID_EVENT, e.message ?: "The calendar provider rejected the event.")
        else -> calendarError(ErrorCodes.UNKNOWN, e.message ?: e.javaClass.name)
    }

    private fun notAttached() = Result.failure<Nothing>(
        calendarError(ErrorCodes.UNKNOWN, "The plugin is not attached to a Flutter engine."),
    )
}
