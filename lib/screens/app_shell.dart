// lib/screens/app_shell.dart
//
// The five top-level places, kept alive side by side so switching tabs
// doesn't lose scroll position or the selected day.

import 'package:flutter/material.dart';

import '../bootstrap.dart';
import '../theme/ledger_theme.dart';
import 'budget_screen.dart';
import 'home_screen.dart';
import 'reports_screen.dart';
import 'savings_screen.dart';
import 'settings_screen.dart';

class AppShell extends StatefulWidget {
  final LedgerStores stores;
  const AppShell({Key? key, required this.stores}) : super(key: key);

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final s = widget.stores;
    final pages = [
      HomeScreen(ledger: s.ledger, budget: s.budget, savings: s.savings),
      ReportsScreen(ledger: s.ledger, budget: s.budget),
      BudgetScreen(ledger: s.ledger, budget: s.budget),
      SavingsScreen(savings: s.savings),
      SettingsScreen(ledger: s.ledger, budget: s.budget, savings: s.savings),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: context.palette.rule),
          ),
        ),
        child: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (i) => setState(() => _index = i),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.today_outlined),
              selectedIcon: Icon(Icons.today),
              label: 'Day',
            ),
            NavigationDestination(
              icon: Icon(Icons.bar_chart_outlined),
              selectedIcon: Icon(Icons.bar_chart),
              label: 'Reports',
            ),
            NavigationDestination(
              icon: Icon(Icons.donut_large_outlined),
              selectedIcon: Icon(Icons.donut_large),
              label: 'Budget',
            ),
            NavigationDestination(
              icon: Icon(Icons.savings_outlined),
              selectedIcon: Icon(Icons.savings),
              label: 'Savings',
            ),
            NavigationDestination(
              icon: Icon(Icons.tune_outlined),
              selectedIcon: Icon(Icons.tune),
              label: 'Settings',
            ),
          ],
        ),
      ),
    );
  }
}
