import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Runs around every test file.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  // Fail a stuck test quickly; the default is ten minutes.
  AutomatedTestWidgetsFlutterBinding.ensureInitialized().defaultTestTimeout =
      const Timeout(Duration(seconds: 20));

  // Lay text out with the app's real font, so overflow tests mean something.
  final font = FontLoader('Schibsted Grotesk')
    ..addFont(rootBundle.load('assets/fonts/SchibstedGrotesk.ttf'));
  await font.load();

  await testMain();
}
