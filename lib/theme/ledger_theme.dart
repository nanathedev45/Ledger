// lib/theme/ledger_theme.dart
//
// Paper and ink. One accent (green, for money coming in); everything else is
// ink at different strengths. Screens read colours from [LedgerPalette] via
// `context.palette` rather than reaching for Colors.*.

import 'package:flutter/material.dart';

@immutable
class LedgerPalette extends ThemeExtension<LedgerPalette> {
  final Color paper; // page background
  final Color sheet; // raised surfaces: sheets, dialogs, inputs
  final Color ink; // primary text and filled controls
  final Color inkMuted; // secondary text
  final Color inkFaint; // tertiary text, disabled
  final Color rule; // hairlines
  final Color wash; // quiet fills: tracks, pressed states
  final Color income;
  final Color danger;

  const LedgerPalette({
    required this.paper,
    required this.sheet,
    required this.ink,
    required this.inkMuted,
    required this.inkFaint,
    required this.rule,
    required this.wash,
    required this.income,
    required this.danger,
  });

  static const light = LedgerPalette(
    paper: Color(0xFFF4F1EA),
    sheet: Color(0xFFFBFAF6),
    ink: Color(0xFF1B1A17),
    inkMuted: Color(0xFF6E6A61),
    inkFaint: Color(0xFFA9A499),
    rule: Color(0xFFDDD8CC),
    wash: Color(0xFFE9E5DB),
    income: Color(0xFF2E6A4C),
    danger: Color(0xFFB23B26),
  );

  static const dark = LedgerPalette(
    paper: Color(0xFF131311),
    sheet: Color(0xFF1C1B19),
    ink: Color(0xFFEDE9E1),
    inkMuted: Color(0xFF9A958B),
    inkFaint: Color(0xFF5F5B54),
    rule: Color(0xFF2C2B27),
    wash: Color(0xFF252421),
    income: Color(0xFF86C3A0),
    danger: Color(0xFFE6866F),
  );

  @override
  LedgerPalette copyWith() => this;

  @override
  LedgerPalette lerp(ThemeExtension<LedgerPalette>? other, double t) {
    if (other is! LedgerPalette) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return LedgerPalette(
      paper: l(paper, other.paper),
      sheet: l(sheet, other.sheet),
      ink: l(ink, other.ink),
      inkMuted: l(inkMuted, other.inkMuted),
      inkFaint: l(inkFaint, other.inkFaint),
      rule: l(rule, other.rule),
      wash: l(wash, other.wash),
      income: l(income, other.income),
      danger: l(danger, other.danger),
    );
  }
}

extension LedgerThemeContext on BuildContext {
  LedgerPalette get palette {
    final theme = Theme.of(this);
    return theme.extension<LedgerPalette>() ??
        (theme.brightness == Brightness.dark
            ? LedgerPalette.dark
            : LedgerPalette.light);
  }
}

/// Figures line up in columns.
const tabular = [FontFeature.tabularFigures()];

/// Small label above a value: "OPENED", "SPENT". Used sparingly.
TextStyle eyebrow(BuildContext context) => TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.9,
      height: 1.2,
      color: context.palette.inkMuted,
    );

ThemeData buildLedgerTheme(Brightness brightness, [LedgerPalette? palette]) {
  final p = palette ??
      (brightness == Brightness.dark ? LedgerPalette.dark : LedgerPalette.light);

  final scheme = ColorScheme(
    brightness: brightness,
    primary: p.ink,
    onPrimary: p.paper,
    primaryContainer: p.wash,
    onPrimaryContainer: p.ink,
    secondary: p.income,
    onSecondary: p.paper,
    error: p.danger,
    onError: p.paper,
    surface: p.paper,
    onSurface: p.ink,
    onSurfaceVariant: p.inkMuted,
    surfaceContainerLowest: p.sheet,
    surfaceContainerLow: p.sheet,
    surfaceContainer: p.sheet,
    surfaceContainerHigh: p.sheet,
    surfaceContainerHighest: p.wash,
    outline: p.rule,
    outlineVariant: p.rule,
    inverseSurface: p.ink,
    onInverseSurface: p.paper,
  );

  final base = ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
  );

  final text = base.textTheme.apply(
    bodyColor: p.ink,
    displayColor: p.ink,
  );

  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(10));

  return base.copyWith(
    scaffoldBackgroundColor: p.paper,
    canvasColor: p.paper,
    splashFactory: InkSparkle.splashFactory,
    extensions: [p],
    textTheme: text.copyWith(
      headlineSmall: text.headlineSmall?.copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: -0.4,
      ),
      titleLarge: text.titleLarge?.copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: -0.3,
      ),
      titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w500),
      bodySmall: text.bodySmall?.copyWith(color: p.inkMuted),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: p.paper,
      foregroundColor: p.ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      toolbarHeight: 64,
      titleSpacing: 20,
      titleTextStyle: text.headlineSmall?.copyWith(
        fontSize: 26,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.6,
        color: p.ink,
      ),
    ),
    dividerTheme: DividerThemeData(color: p.rule, thickness: 1, space: 1),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: p.paper,
      surfaceTintColor: Colors.transparent,
      indicatorColor: p.wash,
      elevation: 0,
      height: 64,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
            fontSize: 12,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w600
                : FontWeight.w500,
            color: states.contains(WidgetState.selected) ? p.ink : p.inkMuted,
          )),
      iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
            size: 22,
            color: states.contains(WidgetState.selected) ? p.ink : p.inkMuted,
          )),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: p.ink,
        foregroundColor: p.paper,
        disabledBackgroundColor: p.wash,
        disabledForegroundColor: p.inkFaint,
        minimumSize: const Size(64, 50),
        shape: shape,
        textStyle: text.labelLarge?.copyWith(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: p.ink,
        side: BorderSide(color: p.rule),
        minimumSize: const Size(64, 50),
        shape: shape,
        textStyle: text.labelLarge?.copyWith(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: p.ink,
        shape: shape,
        textStyle: text.labelLarge?.copyWith(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(foregroundColor: p.ink),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.sheet,
      labelStyle: TextStyle(color: p.inkMuted),
      floatingLabelStyle: TextStyle(color: p.ink),
      hintStyle: TextStyle(color: p.inkFaint),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: p.rule),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: p.rule),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: p.ink, width: 1.4),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: p.danger),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: p.danger, width: 1.4),
      ),
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: p.ink,
      selectionColor: p.ink.withOpacity(0.18),
      selectionHandleColor: p.ink,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.sheet,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      titleTextStyle: text.titleLarge?.copyWith(
        fontWeight: FontWeight.w600,
        color: p.ink,
      ),
      contentTextStyle: text.bodyMedium?.copyWith(
        color: p.inkMuted,
        height: 1.45,
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: p.sheet,
      surfaceTintColor: Colors.transparent,
      modalBackgroundColor: p.sheet,
      showDragHandle: true,
      dragHandleColor: p.rule,
      dragHandleSize: const Size(36, 4),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: p.ink,
      contentTextStyle: TextStyle(color: p.paper, fontSize: 14),
      actionTextColor: p.paper,
      shape: shape,
      elevation: 0,
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: p.ink,
      linearTrackColor: p.wash,
      circularTrackColor: Colors.transparent,
    ),
    listTileTheme: ListTileThemeData(
      iconColor: p.inkMuted,
      textColor: p.ink,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: p.ink,
        borderRadius: BorderRadius.circular(6),
      ),
      textStyle: TextStyle(color: p.paper, fontSize: 12),
    ),
  );
}
