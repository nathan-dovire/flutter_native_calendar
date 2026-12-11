// See main.dart for why the example keeps material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_native_calendar/flutter_native_calendar.dart';

/// Every option of the plugin: the editor, direct insert and permissions.
class DemoScreen extends StatefulWidget {
  const DemoScreen({super.key});

  @override
  State<DemoScreen> createState() => _DemoScreenState();
}

class _DemoScreenState extends State<DemoScreen> {
  final _title = TextEditingController(text: 'Team review');
  bool _allDay = false;
  bool _withCoordinates = false;
  RecurrenceFrequency? _repeat;
  EventAvailability? _availability;
  final _reminders = <int>{15};
  String _log = 'Results show here.';
  CalendarPermission? _permission;

  @override
  void initState() {
    super.initState();
    _refreshPermission();
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  CalendarEvent _event() {
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    final start = _allDay
        ? DateTime(tomorrow.year, tomorrow.month, tomorrow.day)
        : DateTime(tomorrow.year, tomorrow.month, tomorrow.day, 14);
    return CalendarEvent(
      title: _title.text.isEmpty ? 'Untitled' : _title.text,
      startDate: start,
      endDate: _allDay ? start : start.add(const Duration(minutes: 45)),
      isAllDay: _allDay,
      description: 'Created by the flutter_native_calendar example.',
      location: _withCoordinates
          ? const EventLocation.withCoordinates(
              title: 'Ferry Building',
              address: '1 Ferry Building, San Francisco, CA',
              latitude: 37.7955,
              longitude: -122.3937,
              radius: 100,
            )
          : 'Room 4',
      reminders: [
        for (final minutes in _reminders.toList()..sort())
          Duration(minutes: minutes),
      ],
      recurrence: _repeat == null
          ? null
          : RecurrenceRule(frequency: _repeat!, count: 4),
      availability: _availability,
    );
  }

  Future<void> _run(String label, Future<Object?> Function() call) async {
    try {
      final value = await call();
      setState(() => _log = '$label: $value');
    } on CalendarException catch (error) {
      setState(() => _log = '$label failed: $error');
    }
    await _refreshPermission();
  }

  Future<void> _refreshPermission() async {
    final permission = await NativeCalendar.permissionStatus();
    if (mounted) setState(() => _permission = permission);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Full demo')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _title,
            decoration: const InputDecoration(labelText: 'Title'),
          ),
          SwitchListTile(
            title: const Text('All day'),
            value: _allDay,
            onChanged: (value) => setState(() => _allDay = value),
          ),
          SwitchListTile(
            title: const Text('Location with coordinates'),
            value: _withCoordinates,
            onChanged: (value) => setState(() => _withCoordinates = value),
          ),
          const Text('Reminders (minutes before)'),
          Wrap(
            spacing: 8,
            children: [
              for (final minutes in const [5, 15, 60, 1440])
                FilterChip(
                  label: Text('$minutes'),
                  selected: _reminders.contains(minutes),
                  onSelected: (on) => setState(
                    () => on
                        ? _reminders.add(minutes)
                        : _reminders.remove(minutes),
                  ),
                ),
            ],
          ),
          DropdownButtonFormField<RecurrenceFrequency?>(
            initialValue: _repeat,
            decoration: const InputDecoration(labelText: 'Repeat (4 times)'),
            items: [
              const DropdownMenuItem(child: Text('Never')),
              for (final frequency in RecurrenceFrequency.values)
                DropdownMenuItem(value: frequency, child: Text(frequency.name)),
            ],
            onChanged: (value) => setState(() => _repeat = value),
          ),
          DropdownButtonFormField<EventAvailability?>(
            initialValue: _availability,
            decoration: const InputDecoration(labelText: 'Availability'),
            items: [
              const DropdownMenuItem(child: Text('Platform default')),
              for (final value in EventAvailability.values)
                DropdownMenuItem(value: value, child: Text(value.name)),
            ],
            onChanged: (value) => setState(() => _availability = value),
          ),
          const Divider(height: 32),
          Text('Permission: ${_permission?.name ?? '...'}'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton(
                onPressed: () =>
                    _run('Editor', () => NativeCalendar.openEditor(_event())),
                child: const Text('Open editor'),
              ),
              OutlinedButton(
                onPressed: () => _run(
                  'Write-only request',
                  () => NativeCalendar.requestPermission(),
                ),
                child: const Text('Request write-only'),
              ),
              OutlinedButton(
                onPressed: () => _run(
                  'Full access request',
                  () => NativeCalendar.requestPermission(
                    access: CalendarAccess.fullAccess,
                  ),
                ),
                child: const Text('Request full access'),
              ),
              FilledButton.tonal(
                onPressed: () => _run(
                  'Inserted event id',
                  () => NativeCalendar.insertEvent(_event()),
                ),
                child: const Text('Insert directly'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SelectableText(_log),
        ],
      ),
    );
  }
}
