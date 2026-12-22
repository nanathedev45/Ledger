// lib/app.dart

import 'package:flutter/material.dart';

import 'bootstrap.dart';
import 'screens/launch_gate.dart';
import 'theme/appearance.dart';

class LedgerApp extends StatelessWidget {
  final Future<LedgerStores> stores;
  final Future<bool> hasPin;
  final Appearance appearance;

  const LedgerApp({
    Key? key,
    required this.stores,
    required this.hasPin,
    required this.appearance,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return AppearanceScope(
      appearance: appearance,
      child: AnimatedBuilder(
        animation: appearance,
        builder: (context, _) => MaterialApp(
          title: 'Ledger',
          debugShowCheckedModeBanner: false,
          themeMode: appearance.mode,
          theme: appearance.theme(Brightness.light),
          darkTheme: appearance.theme(Brightness.dark),
          home: LaunchGate(stores: stores, hasPin: hasPin),
        ),
      ),
    );
  }
}
