// lib/widgets/pin_scaffold.dart
//
// Shared layout for the PIN screens: wordmark, title, message line, pad.

import 'package:flutter/material.dart';

import '../theme/ledger_theme.dart';

class PinScaffold extends StatelessWidget {
  final String title;
  final String message;
  final bool messageIsError;
  final Widget pad;
  final Widget? footer;
  final PreferredSizeWidget? appBar;

  const PinScaffold({
    Key? key,
    required this.title,
    required this.message,
    required this.pad,
    this.messageIsError = false,
    this.footer,
    this.appBar,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    return Scaffold(
      appBar: appBar,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (appBar == null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(32, 20, 32, 0),
                        child: Text('LEDGER', style: eyebrow(context)),
                      ),
                    const Spacer(),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 32),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontSize: 28,
                              letterSpacing: -0.6,
                            ),
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            height: 44,
                            child: Text(
                              message,
                              style: TextStyle(
                                fontSize: 15,
                                height: 1.4,
                                color: messageIsError ? p.danger : p.inkMuted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    pad,
                    if (footer != null) footer! else const SizedBox(height: 48),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
