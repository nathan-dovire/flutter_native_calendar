// material_ui replaces material.dart from Flutter 3.47; the example keeps
// material.dart so it still builds on the 3.44 floor.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_native_calendar/flutter_native_calendar.dart';

import 'demo_screen.dart';

void main() => runApp(const ExampleApp());

class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Native Calendar',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.indigo),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  Future<void> _addToCalendar(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final start = DateTime.now().add(const Duration(days: 1));
    try {
      final result = await NativeCalendar.openEditor(
        CalendarEvent(
          title: 'Coffee with Sam',
          startDate: DateTime(start.year, start.month, start.day, 10),
          location: 'Blue Bottle, Hayes Valley',
        ),
      );
      messenger.showSnackBar(
        SnackBar(content: Text('Editor closed: ${result.name}')),
      );
    } on CalendarException catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Native Calendar')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FilledButton.icon(
              icon: const Icon(Icons.event),
              label: const Text('Add to calendar'),
              onPressed: () => _addToCalendar(context),
            ),
            const SizedBox(height: 8),
            const Text('Opens the system editor. No permission needed.'),
            const SizedBox(height: 32),
            OutlinedButton(
              child: const Text('Full demo'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const DemoScreen()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
