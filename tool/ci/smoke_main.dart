import 'package:flutter/material.dart';
import 'package:flutter_native_calendar/native_calendar.dart';

void main() => runApp(const SmokeApp());

class SmokeApp extends StatelessWidget {
  const SmokeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: Center(
          child: ElevatedButton(
            onPressed: () => NativeCalendar.openCalendarWithEvent(
              CalendarEvent(title: 'Smoke', startDate: DateTime.now()),
            ),
            child: const Text('Open editor'),
          ),
        ),
      ),
    );
  }
}
