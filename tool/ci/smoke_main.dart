import 'package:flutter/widgets.dart';

// Widgets only: package:material_ui replaces material.dart from Flutter 3.47,
// and the smoke app must build on the 3.44 floor too.
void main() => runApp(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: Center(child: Text('flutter_native_calendar smoke')),
      ),
    );
