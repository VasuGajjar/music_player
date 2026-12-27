import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app.dart';
import 'config/dependencies.dart';
import 'licenses.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Phones only: large screens may ignore this, so layouts still adapt.
  // Not awaited, as that never ends when a tap on the widget started the app
  // without a screen. Android has it in its manifest too.
  unawaited(
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]),
  );
  registerLicenses();
  runApp(RejoyApp(dependencies: await Dependencies.live()));
}
