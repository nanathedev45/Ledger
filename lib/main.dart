// lib/main.dart

import 'package:flutter/material.dart';

import 'app.dart';
import 'bootstrap.dart';
import 'storage/pin_store.dart';
import 'theme/appearance.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Kick off both slow reads before the first frame; neither blocks runApp.
  final stores = loadStores();
  final hasPin = PinStore.instance.hasPin();
  // If either fails before the first frame listens, don't report it as an
  // uncaught error — LaunchGate still receives it and shows an error screen.
  stores.ignore();
  hasPin.ignore();
  // Theme choice is one small read; wait briefly so the first frame is
  // already in the right colours, but never hold the app up for it.
  final appearance = Appearance();
  await appearance
      .load()
      .timeout(const Duration(milliseconds: 400), onTimeout: () {});
  runApp(LedgerApp(stores: stores, hasPin: hasPin, appearance: appearance));
}
