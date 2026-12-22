// lib/theme/appearance.dart
//
// What the app looks like: light/dark/system, a paper tone and an accent.
// Named themes are just tone + accent pairs; picking the two separately is
// a custom theme. Saved on the device next to the PIN record.

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'ledger_theme.dart';

enum PaperTone { warm, cool, green, white }

enum Accent { forest, teal, indigo, plum, ochre }

class NamedTheme {
  final String name;
  final PaperTone tone;
  final Accent accent;
  const NamedTheme(this.name, this.tone, this.accent);
}

const namedThemes = [
  NamedTheme('Paper', PaperTone.warm, Accent.forest),
  NamedTheme('Stone', PaperTone.cool, Accent.teal),
  NamedTheme('Sage', PaperTone.green, Accent.forest),
  NamedTheme('Chalk', PaperTone.white, Accent.indigo),
  NamedTheme('Archive', PaperTone.warm, Accent.ochre),
];

String toneName(PaperTone t) {
  switch (t) {
    case PaperTone.warm:
      return 'Warm';
    case PaperTone.cool:
      return 'Cool';
    case PaperTone.green:
      return 'Green';
    case PaperTone.white:
      return 'White';
  }
}

String accentName(Accent a) {
  switch (a) {
    case Accent.forest:
      return 'Forest';
    case Accent.teal:
      return 'Teal';
    case Accent.indigo:
      return 'Indigo';
    case Accent.plum:
      return 'Plum';
    case Accent.ochre:
      return 'Ochre';
  }
}

Color accentColor(Accent a, Brightness b) {
  final dark = b == Brightness.dark;
  switch (a) {
    case Accent.forest:
      return dark ? const Color(0xFF86C3A0) : const Color(0xFF2E6A4C);
    case Accent.teal:
      return dark ? const Color(0xFF7CC4C2) : const Color(0xFF1D6869);
    case Accent.indigo:
      return dark ? const Color(0xFF9EABEA) : const Color(0xFF384C9E);
    case Accent.plum:
      return dark ? const Color(0xFFD69CC8) : const Color(0xFF7A3A6D);
    case Accent.ochre:
      return dark ? const Color(0xFFE2B66C) : const Color(0xFF85570F);
  }
}

LedgerPalette paletteFor(PaperTone tone, Accent accent, Brightness b) {
  final dark = b == Brightness.dark;
  final income = accentColor(accent, b);
  final danger = dark ? const Color(0xFFE6866F) : const Color(0xFFB23B26);
  LedgerPalette make(List<int> c) => LedgerPalette(
        paper: Color(c[0]),
        sheet: Color(c[1]),
        ink: Color(c[2]),
        inkMuted: Color(c[3]),
        inkFaint: Color(c[4]),
        rule: Color(c[5]),
        wash: Color(c[6]),
        income: income,
        danger: danger,
      );

  // paper, sheet, ink, muted, faint, rule, wash
  switch (tone) {
    case PaperTone.warm:
      return make(dark
          ? const [0xFF131311, 0xFF1C1B19, 0xFFEDE9E1, 0xFF9A958B, 0xFF5F5B54, 0xFF2C2B27, 0xFF252421]
          : const [0xFFF4F1EA, 0xFFFBFAF6, 0xFF1B1A17, 0xFF6E6A61, 0xFFA9A499, 0xFFDDD8CC, 0xFFE9E5DB]);
    case PaperTone.cool:
      return make(dark
          ? const [0xFF111315, 0xFF191B1E, 0xFFE7EAEC, 0xFF8E959B, 0xFF565C62, 0xFF272A2E, 0xFF212428]
          : const [0xFFEFF0EE, 0xFFF8F8F7, 0xFF16181A, 0xFF646A70, 0xFFA2A7AB, 0xFFD7DADB, 0xFFE3E5E4]);
    case PaperTone.green:
      return make(dark
          ? const [0xFF111410, 0xFF191C17, 0xFFE8ECE3, 0xFF939B8B, 0xFF5A6155, 0xFF282C25, 0xFF22261F]
          : const [0xFFEDF0E8, 0xFFF7F9F3, 0xFF191D17, 0xFF687062, 0xFFA5AC9F, 0xFFD6DBCF, 0xFFE2E7DB]);
    case PaperTone.white:
      return make(dark
          ? const [0xFF000000, 0xFF121212, 0xFFF2F2F2, 0xFF9A9A9A, 0xFF5C5C5C, 0xFF262626, 0xFF1C1C1C]
          : const [0xFFFFFFFF, 0xFFFFFFFF, 0xFF111111, 0xFF6B6B6B, 0xFFA8A8A8, 0xFFE4E4E4, 0xFFF0F0F0]);
  }
}

class Appearance extends ChangeNotifier {
  Appearance({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  static const _key = 'ledger.appearance.v1';
  final FlutterSecureStorage _storage;

  ThemeMode _mode = ThemeMode.system;
  PaperTone _tone = PaperTone.warm;
  Accent _accent = Accent.forest;

  ThemeMode get mode => _mode;
  PaperTone get tone => _tone;
  Accent get accent => _accent;

  /// The named theme matching the current tone + accent, or null (custom).
  NamedTheme? get named {
    for (final t in namedThemes) {
      if (t.tone == _tone && t.accent == _accent) return t;
    }
    return null;
  }

  ThemeData theme(Brightness b) =>
      buildLedgerTheme(b, paletteFor(_tone, _accent, b));

  Future<void> load() async {
    try {
      final raw = await _storage.read(key: _key);
      if (raw == null) return;
      final m = jsonDecode(raw) as Map<String, dynamic>;
      _mode = _byName(ThemeMode.values, m['mode'], _mode);
      _tone = _byName(PaperTone.values, m['tone'], _tone);
      _accent = _byName(Accent.values, m['accent'], _accent);
      notifyListeners();
    } catch (_) {
      // A damaged or unreadable record just means default looks.
    }
  }

  void setMode(ThemeMode mode) => _update(() => _mode = mode);
  void setTone(PaperTone tone) => _update(() => _tone = tone);
  void setAccent(Accent accent) => _update(() => _accent = accent);
  void apply(NamedTheme t) => _update(() {
        _tone = t.tone;
        _accent = t.accent;
      });

  void _update(VoidCallback change) {
    change();
    notifyListeners();
    _storage
        .write(
          key: _key,
          value: jsonEncode({
            'mode': _mode.name,
            'tone': _tone.name,
            'accent': _accent.name,
          }),
        )
        .catchError((Object _) {});
  }

  static T _byName<T extends Enum>(List<T> values, Object? name, T fallback) {
    for (final v in values) {
      if (v.name == name) return v;
    }
    return fallback;
  }
}

/// Makes [Appearance] reachable from Settings without threading it through
/// every constructor.
class AppearanceScope extends InheritedNotifier<Appearance> {
  const AppearanceScope({
    Key? key,
    required Appearance appearance,
    required Widget child,
  }) : super(key: key, notifier: appearance, child: child);

  static Appearance of(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<AppearanceScope>()!
      .notifier!;

  static Appearance? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<AppearanceScope>()
      ?.notifier;
}
