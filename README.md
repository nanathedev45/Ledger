# Ledger

A personal money ledger for Android, iOS, desktop and the web, built with Flutter. Everything stays on the device, encrypted. No accounts, no network, no third-party UI packages.

Amounts are in Ghanaian cedi (GH₵).

## What it does

**Day.** The home tab shows one day at a time. The top of the page is the balance: what you had at 00:00, what came in, what went out, and where the day ended (or where it stands now, for today). Below that are the day's entries, newest first, filterable by in or out. Step between days with the arrows or a swipe, or tap the date to open a month calendar where days with activity are dotted.

Amounts start hidden. The eye icon shows them.

**Recording.** *Money out* and *Money in* open the same sheet: amount, category, an optional note. Entries are stamped with the current time.

**Reports.** Week and month views, with arrows to step back through earlier periods. Each shows totals, a chart with money in above the line and money out below it, and spending by category. Any period can be narrowed to weekdays or weekends. The *Habits* view reads the last 30 days and describes the pattern (for example *Steady saver* or *Running short*), the four measures behind it, and a few specific things to try. It's a set of plain rules in `lib/ml/financial_profile.dart`, not a model, so every number can be traced.

**Budget.** A monthly limit per category. The page leads with what's left this month and what that works out to per remaining day. Categories closest to their limit sort first, and anything over is marked in red. Red is used nowhere else.

**Savings.** A monthly target and a history of money put aside.

**Settings.**
- Appearance: match the device, or force light or dark. There are five themes (Paper, Stone, Sage, Chalk, Archive), or you can mix a paper tone and an accent colour of your own. The accent colours money coming in.
- Change PIN.
- Backup and restore: an encrypted file locked with a password you choose.
- Erase all data, which asks you to type ERASE first.

**Security.** A six-digit PIN is set on first launch and asked for on every launch. Five wrong tries lock entry for 30 seconds, doubling up to an hour. A forgotten PIN can only be reset by erasing the device's data.

## Design

The look is a paper ledger: a warm off-white page, near-black ink, and one accent. Rules separate things; there are no cards, shadows or gradients. Figures use tabular numerals so columns line up, and the currency symbol is set smaller than the amount. Spending is shown in ink rather than red, because spending is normal. All colours come from `LedgerPalette` in `lib/theme/`, and no screen picks its own.

## Project layout

```
lib/
  main.dart, app.dart        start-up; theme applied from saved appearance
  bootstrap.dart             opens the encrypted database while the PIN screen shows
  theme/
    ledger_theme.dart        palette tokens and the ThemeData built from them
    appearance.dart          light/dark/system, paper tones, accents, saved choice
  models/                    MoneyTransaction, categories
  state/                     LedgerState, BudgetState (ChangeNotifiers)
  reports/                   pure functions for day/week/month totals; SavingsGoal
  ml/                        the habits rules
  storage/                   encrypted SQLite snapshot, PIN store, backup cipher
  screens/
    app_shell.dart           bottom tabs
    home_screen.dart         Day
    reports_screen.dart      Week, Month, and Habits (habits_view.dart)
    budget_screen.dart
    savings_screen.dart
    settings_screen.dart     appearance, PIN, backup, erase
    backup_screen.dart
    launch_gate.dart, pin_setup_screen.dart, pin_unlock_screen.dart
  widgets/
    ledger_ui.dart           Money, TextTabs, Meter, sheets, amount field
    balance_card.dart, transaction_tile.dart, entry_sheet.dart
    flow_chart.dart, day_picker_sheet.dart, pin_pad.dart, pin_scaffold.dart
```

`reports/` and `ml/` have no Flutter imports and are tested as plain Dart.

## Running

```
flutter pub get
flutter run
flutter test
flutter analyze
```

The code keeps to Dart 2.19 syntax (no records, patterns or switch expressions). Desktop and test runs use SQLite through FFI, so `libsqlite3.so` must be available on Linux. Web builds store SQLite in IndexedDB and need the bundled worker and WASM files.

## Not done yet

- Backdating. Entries can only be recorded at the current time.
- Editing or deleting a single entry.
- A currency setting. GH₵ is fixed for now.

## License

Personal project. No license granted; all rights reserved.
