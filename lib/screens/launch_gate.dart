// lib/screens/launch_gate.dart
//
// First screen. Shows PIN setup or unlock straight away while the encrypted
// database finishes loading in the background (see bootstrap.dart), then
// swaps to Home with a quick fade instead of a full page slide.

import 'package:flutter/material.dart';

import '../bootstrap.dart';
import '../storage/pin_store.dart';
import '../theme/ledger_theme.dart';
import 'app_shell.dart';
import 'pin_setup_screen.dart';
import 'pin_unlock_screen.dart';

class LaunchGate extends StatefulWidget {
  final Future<LedgerStores> stores;
  final Future<bool> hasPin;

  const LaunchGate({Key? key, required this.stores, required this.hasPin})
      : super(key: key);

  @override
  State<LaunchGate> createState() => _LaunchGateState();
}

class _LaunchGateState extends State<LaunchGate> {
  late Future<bool> _hasPin = widget.hasPin;
  Object? _loadError;

  @override
  void initState() {
    super.initState();
    // Listen now so a load failure surfaces immediately (and is never an
    // unhandled async error), not only once the PIN is entered.
    widget.stores.then((_) {}, onError: (Object error) {
      if (mounted) setState(() => _loadError = error);
    });
  }

  Future<void> _openHome() async {
    final stores = await widget.stores;
    if (!mounted) return;
    Navigator.of(context).pushReplacement(PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 180),
      pageBuilder: (_, __, ___) => AppShell(stores: stores),
      transitionsBuilder: (_, animation, __, child) =>
          FadeTransition(opacity: animation, child: child),
    ));
  }

  Future<void> _eraseAndReset() async {
    final stores = await widget.stores;
    await stores.clearAll();
    await PinStore.instance.clear();
    if (!mounted) return;
    setState(() => _hasPin = Future.value(false));
  }

  @override
  Widget build(BuildContext context) {
    final error = _loadError;
    if (error != null) return _LoadError(error: error);

    return FutureBuilder<bool>(
      future: _hasPin,
      builder: (context, snapshot) {
        if (snapshot.hasError) return _LoadError(error: snapshot.error!);
        if (!snapshot.hasData) return const _Splash();
        if (snapshot.data!) {
          return PinUnlockScreen(
            onUnlocked: _openHome,
            onForgotPin: _eraseAndReset,
          );
        }
        return PinSetupScreen(onDone: _openHome);
      },
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Text(
          'Ledger',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontSize: 28,
                letterSpacing: -0.6,
              ),
        ),
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  final Object error;
  const _LoadError({required this.error});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Ledger couldn\'t open your data',
                    style: theme.textTheme.titleLarge),
                const SizedBox(height: 8),
                Text(
                  'Close the app and open it again. If it happens again, '
                  'the error below says what went wrong.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: context.palette.inkMuted,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 20),
                SelectableText(
                  '$error',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontFamily: 'monospace',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
