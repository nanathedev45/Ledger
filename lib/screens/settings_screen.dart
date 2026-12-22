// lib/screens/settings_screen.dart
//
// Settings tab: how the app looks, the PIN, and the data on this device.

import 'package:flutter/material.dart';

import '../reports/savings.dart';
import '../state/budget_state.dart';
import '../state/ledger_state.dart';
import '../theme/appearance.dart';
import '../theme/ledger_theme.dart';
import '../widgets/ledger_ui.dart';
import 'backup_screen.dart';
import 'pin_setup_screen.dart';

class SettingsScreen extends StatelessWidget {
  final LedgerState ledger;
  final BudgetState budget;
  final SavingsGoal savings;

  const SettingsScreen({
    Key? key,
    required this.ledger,
    required this.budget,
    required this.savings,
  }) : super(key: key);

  void _changePin(BuildContext context) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (routeContext) => PinSetupScreen(
        isChange: true,
        onDone: () async {
          Navigator.of(routeContext).pop();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('PIN changed')),
          );
        },
      ),
    ));
  }

  void _openBackup(BuildContext context) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => BackupScreen(
        ledger: ledger,
        budget: budget,
        savings: savings,
      ),
    ));
  }

  Future<void> _confirmReset(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => _EraseDialog(
        entries: ledger.transactions.length,
        budgets: budget.limits.length,
        contributions: savings.contributions.length,
      ),
    );
    if (ok != true) return;
    await Future.wait([
      ledger.clearAll(),
      budget.clearAll(),
      savings.clearAll(),
    ]);
    messenger.showSnackBar(
      const SnackBar(content: Text('All data erased')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final appearance = AppearanceScope.maybeOf(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          if (appearance != null) _AppearanceSection(appearance: appearance),
          const SectionLabel('Security'),
          const Divider(),
          _Row(
            title: 'Change PIN',
            detail: 'The six digits that open Ledger',
            onTap: () => _changePin(context),
          ),
          const SectionLabel('Data'),
          const Divider(),
          _Row(
            title: 'Backup and restore',
            detail: 'Save an encrypted copy, or load one back',
            onTap: () => _openBackup(context),
          ),
          _Row(
            title: 'Erase all data',
            detail: 'Entries, budgets and savings on this device',
            color: p.danger,
            onTap: () => _confirmReset(context),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 28, 20, 0),
            child: Text(
              'Ledger 1.1. Everything stays on this device, encrypted.',
              style: TextStyle(fontSize: 12, color: p.inkFaint),
            ),
          ),
        ],
      ),
    );
  }
}

class _AppearanceSection extends StatelessWidget {
  final Appearance appearance;
  const _AppearanceSection({required this.appearance});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final brightness = Theme.of(context).brightness;
    final named = appearance.named;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel('Appearance', padding: EdgeInsets.fromLTRB(20, 12, 20, 10)),
        const Divider(),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
          child: TextTabs<ThemeMode>(
            values: const [ThemeMode.system, ThemeMode.light, ThemeMode.dark],
            selected: appearance.mode,
            label: (m) {
              switch (m) {
                case ThemeMode.system:
                  return 'Match device';
                case ThemeMode.light:
                  return 'Light';
                case ThemeMode.dark:
                  return 'Dark';
              }
            },
            onChanged: appearance.setMode,
          ),
        ),
        const SizedBox(height: 20),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              for (var i = 0; i < namedThemes.length; i++) ...[
                if (i > 0) const SizedBox(width: 10),
                Expanded(
                  child: _ThemeSwatch(
                    name: namedThemes[i].name,
                    palette: paletteFor(
                        namedThemes[i].tone, namedThemes[i].accent, brightness),
                    selected: named == namedThemes[i],
                    onTap: () => appearance.apply(namedThemes[i]),
                  ),
                ),
              ],
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
          child: Row(
            children: [
              Text('CUSTOM', style: eyebrow(context)),
              const SizedBox(width: 8),
              if (named == null)
                Text('in use',
                    style: TextStyle(fontSize: 12, color: p.inkMuted)),
            ],
          ),
        ),
        _PickerRow<PaperTone>(
          label: 'Paper',
          values: PaperTone.values,
          selected: appearance.tone,
          name: toneName,
          color: (t) => paletteFor(t, appearance.accent, brightness).paper,
          onChanged: appearance.setTone,
        ),
        _PickerRow<Accent>(
          label: 'Accent',
          values: Accent.values,
          selected: appearance.accent,
          name: accentName,
          color: (a) => accentColor(a, brightness),
          onChanged: appearance.setAccent,
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
          child: Text(
            'The accent marks money coming in.',
            style: TextStyle(fontSize: 12, color: p.inkFaint),
          ),
        ),
      ],
    );
  }
}

class _ThemeSwatch extends StatelessWidget {
  final String name;
  final LedgerPalette palette;
  final bool selected;
  final VoidCallback onTap;

  const _ThemeSwatch({
    required this.name,
    required this.palette,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      label: '$name theme',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              height: 76,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: palette.paper,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: selected ? p.ink : p.rule,
                  width: selected ? 2 : 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FractionallySizedBox(
                    widthFactor: 0.7,
                    child: Container(height: 6, color: palette.ink),
                  ),
                  const SizedBox(height: 6),
                  Container(width: 22, height: 3, color: palette.inkFaint),
                  const Spacer(),
                  Row(
                    children: [
                      Container(width: 14, height: 4, color: palette.income),
                      const SizedBox(width: 4),
                      Expanded(
                          child: Container(height: 1, color: palette.rule)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              name,
              style: TextStyle(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: selected ? p.ink : p.inkMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PickerRow<T> extends StatelessWidget {
  final String label;
  final List<T> values;
  final T selected;
  final String Function(T) name;
  final Color Function(T) color;
  final ValueChanged<T> onChanged;

  const _PickerRow({
    required this.label,
    required this.values,
    required this.selected,
    required this.name,
    required this.color,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
      child: Row(
        children: [
          SizedBox(
            width: 64,
            child: Text(label,
                style: const TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w500)),
          ),
          Expanded(
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final v in values)
                  Tooltip(
                    message: name(v),
                    child: Semantics(
                      button: true,
                      selected: v == selected,
                      label: '$label ${name(v)}',
                      excludeSemantics: true,
                      child: InkResponse(
                        onTap: () => onChanged(v),
                        radius: 20,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          width: 32,
                          height: 32,
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: v == selected ? p.ink : Colors.transparent,
                              width: 1.5,
                            ),
                          ),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: color(v),
                              border: Border.all(color: p.rule),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final String title;
  final String detail;
  final VoidCallback onTap;
  final Color? color;

  const _Row({
    required this.title,
    required this.detail,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 14, 12, 14),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: p.rule)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: color ?? p.ink,
                      )),
                  const SizedBox(height: 2),
                  Text(detail,
                      style: TextStyle(fontSize: 13, color: p.inkMuted)),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: p.inkFaint),
          ],
        ),
      ),
    );
  }
}

/// Makes the user type ERASE so a stray tap can't wipe the ledger.
class _EraseDialog extends StatefulWidget {
  final int entries;
  final int budgets;
  final int contributions;

  const _EraseDialog({
    required this.entries,
    required this.budgets,
    required this.contributions,
  });

  @override
  State<_EraseDialog> createState() => _EraseDialogState();
}

class _EraseDialogState extends State<_EraseDialog> {
  final _confirm = TextEditingController();

  @override
  void dispose() {
    _confirm.dispose();
    super.dispose();
  }

  String _count(int n, String one, String many) => '$n ${n == 1 ? one : many}';

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final ready = _confirm.text.trim().toUpperCase() == 'ERASE';
    return AlertDialog(
      title: const Text('Erase all data?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'This deletes ${_count(widget.entries, 'entry', 'entries')}, '
            '${_count(widget.budgets, 'budget', 'budgets')} and '
            '${_count(widget.contributions, 'saving', 'savings')} from this '
            'device. Your PIN and theme stay. There is no undo, so make a '
            'backup first if you might want any of it.',
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _confirm,
            autofocus: true,
            textCapitalization: TextCapitalization.characters,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Type ERASE to confirm',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: p.danger,
            foregroundColor: p.paper,
            minimumSize: const Size(64, 44),
          ),
          onPressed: ready ? () => Navigator.of(context).pop(true) : null,
          child: const Text('Erase'),
        ),
      ],
    );
  }
}
