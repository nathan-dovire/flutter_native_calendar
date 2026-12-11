package com.dovireinfotech.native_calendar

import android.Manifest
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.provider.CalendarContract
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result
import io.flutter.plugin.common.PluginRegistry
import java.util.TimeZone

/** NativeCalendarPlugin */
class NativeCalendarPlugin : FlutterPlugin, MethodCallHandler, ActivityAware,
    PluginRegistry.RequestPermissionsResultListener {
    /// The MethodChannel that will the communication between Flutter and native Android
    ///
    /// This local reference serves to register the plugin with the Flutter Engine and unregister it
    /// when the Flutter Engine is detached from the Activity
    private lateinit var channel: MethodChannel
    private var context: Context? = null
    private var activity: android.app.Activity? = null
    private var activityBinding: ActivityPluginBinding? = null
    private var pendingResult: Result? = null

    companion object {
        private const val CALENDAR_PERMISSION_REQUEST_CODE = 1001
    }

    override fun onAttachedToEngine(flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {
        channel = MethodChannel(flutterPluginBinding.binaryMessenger, "flutter_native_calendar")
        channel.setMethodCallHandler(this)
        context = flutterPluginBinding.applicationContext
    }

    override fun onMethodCall(call: MethodCall, result: Result) {
        when (call.method) {
            "getPlatformVersion" -> {
                result.success("Android ${android.os.Build.VERSION.RELEASE}")
            }

            "openCalendarWithEvent" -> {
                openCalendarWithEvent(call.arguments as Map<String, Any>, result)
            }

            "addEventToCalendar" -> {
                addEventToCalendar(call.arguments as Map<String, Any>, result)
            }

            "hasCalendarPermissions" -> {
                result.success(hasCalendarPermissions())
            }

            "requestCalendarPermissions" -> {
                requestCalendarPermissions(result)
            }

            else -> {
                result.notImplemented()
            }
        }
    }

    private fun openCalendarWithEvent(eventData: Map<String, Any>, result: Result) {
        try {
            val extras = EventMapping.insertIntentExtras(eventData)
            val intent = Intent(Intent.ACTION_INSERT).apply {
                type = "vnd.android.cursor.dir/event"
                putEventExtras(extras)
            }

            intent.flags = Intent.FLAG_ACTIVITY_NEW_TASK

            try {
                activity?.startActivity(intent) ?: context?.startActivity(intent)
                result.success(true)
            } catch (e: Exception) {
                // Fallback to ContentURI approach
                val fallbackIntent = Intent(Intent.ACTION_INSERT).apply {
                    data = CalendarContract.Events.CONTENT_URI
                    putEventExtras(extras)
                    flags = Intent.FLAG_ACTIVITY_NEW_TASK
                }

                activity?.startActivity(fallbackIntent) ?: context?.startActivity(fallbackIntent)
                result.success(true)
            }
        } catch (e: Exception) {
            result.success(false)
        }
    }

    private fun addEventToCalendar(eventData: Map<String, Any>, result: Result) {
        if (!hasCalendarPermissions()) {
            result.success(false)
            return
        }

        try {
            val androidSettings = eventData["androidSettings"] as? Map<*, *>
            val calendarId = EventMapping.toLong(androidSettings?.get("calendarId"))
                ?: findWritableCalendarId()
            if (calendarId == null) {
                result.success(false)
                return
            }

            val values = EventMapping.eventValues(eventData, calendarId, TimeZone.getDefault())
            val uri = context?.contentResolver?.insert(
                CalendarContract.Events.CONTENT_URI,
                contentValuesOf(values)
            )

            if (uri != null) {
                insertReminders(uri, EventMapping.reminderMinutes(androidSettings))
            }

            result.success(uri != null)
        } catch (e: Exception) {
            result.success(false)
        }
    }

    private fun hasCalendarPermissions(): Boolean {
        return context?.let {
            ContextCompat.checkSelfPermission(
                it,
                Manifest.permission.WRITE_CALENDAR
            ) == PackageManager.PERMISSION_GRANTED &&
                    ContextCompat.checkSelfPermission(
                        it,
                        Manifest.permission.READ_CALENDAR
                    ) == PackageManager.PERMISSION_GRANTED
        } ?: false
    }

    private fun requestCalendarPermissions(result: Result) {
        val currentActivity = activity
        if (currentActivity == null) {
            result.success(false)
            return
        }

        // Overwriting the pending result would leave the first caller's Future open forever.
        if (pendingResult != null) {
            result.error(
                "ALREADY_REQUESTING",
                "A calendar permission request is already in progress.",
                null
            )
            return
        }

        pendingResult = result
        ActivityCompat.requestPermissions(
            currentActivity,
            arrayOf(Manifest.permission.WRITE_CALENDAR, Manifest.permission.READ_CALENDAR),
            CALENDAR_PERMISSION_REQUEST_CODE
        )
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ): Boolean {
        if (requestCode == CALENDAR_PERMISSION_REQUEST_CODE) {
            val granted = grantResults.isNotEmpty() &&
                    grantResults.all { it == PackageManager.PERMISSION_GRANTED }
            pendingResult?.success(granted)
            pendingResult = null
            return true
        }
        return false
    }

    /** The primary calendar first, else any visible, synced calendar the user can write to. */
    private fun findWritableCalendarId(): Long? {
        val resolver = context?.contentResolver ?: return null
        val selection = "${CalendarContract.Calendars.VISIBLE} = 1" +
                " AND ${CalendarContract.Calendars.SYNC_EVENTS} = 1" +
                " AND ${CalendarContract.Calendars.CALENDAR_ACCESS_LEVEL} >= " +
                "${CalendarContract.Calendars.CAL_ACCESS_CONTRIBUTOR}"
        try {
            resolver.query(
                CalendarContract.Calendars.CONTENT_URI,
                arrayOf(CalendarContract.Calendars._ID),
                selection,
                null,
                "${CalendarContract.Calendars.IS_PRIMARY} DESC"
            )?.use { cursor ->
                if (cursor.moveToFirst()) {
                    return cursor.getLong(0)
                }
            }
        } catch (e: Exception) {
            // No readable calendar provider: treated as "no writable calendar".
        }
        return null
    }

    private fun insertReminders(eventUri: Uri, reminderMinutes: List<Int>) {
        try {
            val eventId = eventUri.lastPathSegment?.toLongOrNull() ?: return
            for (minutes in reminderMinutes) {
                val reminderValues = ContentValues().apply {
                    put(CalendarContract.Reminders.EVENT_ID, eventId)
                    put(CalendarContract.Reminders.MINUTES, minutes)
                    put(CalendarContract.Reminders.METHOD, CalendarContract.Reminders.METHOD_ALERT)
                }
                context?.contentResolver?.insert(CalendarContract.Reminders.CONTENT_URI, reminderValues)
            }
        } catch (e: Exception) {
            // A failed reminder does not fail the event, which is already saved.
        }
    }

    private fun contentValuesOf(values: Map<String, Any>): ContentValues = ContentValues().apply {
        for ((key, value) in values) {
            when (value) {
                is String -> put(key, value)
                is Long -> put(key, value)
                is Int -> put(key, value)
                is Boolean -> put(key, value)
            }
        }
    }

    private fun Intent.putEventExtras(extras: Map<String, Any>) {
        for ((key, value) in extras) {
            when (value) {
                is String -> putExtra(key, value)
                is Long -> putExtra(key, value)
                is Int -> putExtra(key, value)
                is Boolean -> putExtra(key, value)
            }
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        attachToActivity(binding)
    }

    override fun onDetachedFromActivityForConfigChanges() {
        // The pending permission result survives: the recreated activity delivers it.
        detachFromActivity()
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        attachToActivity(binding)
    }

    override fun onDetachedFromActivity() {
        detachFromActivity()
        pendingResult?.success(false)
        pendingResult = null
    }

    private fun attachToActivity(binding: ActivityPluginBinding) {
        activityBinding = binding
        activity = binding.activity
        binding.addRequestPermissionsResultListener(this)
    }

    private fun detachFromActivity() {
        activityBinding?.removeRequestPermissionsResultListener(this)
        activityBinding = null
        activity = null
    }
}
