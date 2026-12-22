import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ledger/theme/appearance.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('appearance choices survive a restart', () async {
    FlutterSecureStorage.setMockInitialValues({});
    final first = Appearance();
    await first.load();
    expect(first.named?.name, 'Paper');

    first.setMode(ThemeMode.dark);
    first.apply(namedThemes.firstWhere((t) => t.name == 'Chalk'));
    first.setAccent(Accent.plum); // now a custom mix
    await Future<void>.delayed(Duration.zero);

    final second = Appearance();
    await second.load();
    expect(second.mode, ThemeMode.dark);
    expect(second.tone, PaperTone.white);
    expect(second.accent, Accent.plum);
    expect(second.named, isNull);
  });

  test('accent drives the income colour in both brightnesses', () {
    for (final b in Brightness.values) {
      final p = paletteFor(PaperTone.cool, Accent.ochre, b);
      expect(p.income, accentColor(Accent.ochre, b));
    }
  });
}
