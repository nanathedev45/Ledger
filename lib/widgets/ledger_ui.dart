// lib/widgets/ledger_ui.dart
//
// Small shared pieces so every screen sets type and spacing the same way.

import 'package:flutter/material.dart';

import '../theme/ledger_theme.dart';
import '../utils/currency_format.dart';

const currencySymbol = 'GH₵';

/// `GH₵ 1,250.00`, with the symbol set smaller and lighter than the figures.
/// [sign] is prepended verbatim ('+', '−' or '').
class Money extends StatelessWidget {
  final double amount;
  final String sign;
  final TextStyle? style;
  final Color? color;
  final bool masked;

  const Money(
    this.amount, {
    Key? key,
    this.sign = '',
    this.style,
    this.color,
    this.masked = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final base = (style ?? DefaultTextStyle.of(context).style).copyWith(
      color: color,
      fontFeatures: tabular,
    );
    final size = base.fontSize ?? 14;
    final symbolStyle = base.copyWith(
      fontSize: size >= 24 ? size * 0.5 : size * 0.82,
      fontWeight: FontWeight.w500,
      letterSpacing: 0,
      color: (color ?? base.color)?.withOpacity(0.62),
    );
    return Text.rich(
      TextSpan(children: [
        TextSpan(text: '$sign$currencySymbol ', style: symbolStyle),
        TextSpan(text: masked ? '••••' : formatAmount(amount), style: base),
      ]),
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.visible,
    );
  }
}

/// Section heading inside a scrolling page.
class SectionLabel extends StatelessWidget {
  final String text;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  const SectionLabel(
    this.text, {
    Key? key,
    this.trailing,
    this.padding = const EdgeInsets.fromLTRB(20, 28, 20, 10),
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(child: Text(text.toUpperCase(), style: eyebrow(context))),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// Inline text tabs with an underline under the selected one.
class TextTabs<T> extends StatelessWidget {
  final List<T> values;
  final T selected;
  final String Function(T) label;
  final ValueChanged<T> onChanged;

  const TextTabs({
    Key? key,
    required this.values,
    required this.selected,
    required this.label,
    required this.onChanged,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Row(
      children: [
        for (final v in values)
          Semantics(
            selected: v == selected,
            button: true,
            child: InkWell(
              onTap: () => onChanged(v),
              borderRadius: BorderRadius.circular(6),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(0, 10, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      label(v),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight:
                            v == selected ? FontWeight.w600 : FontWeight.w500,
                        color: v == selected ? p.ink : p.inkMuted,
                        fontFeatures: tabular,
                      ),
                    ),
                    const SizedBox(height: 8),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      height: 2,
                      width: v == selected ? 18 : 0,
                      color: p.ink,
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Thin horizontal meter. [value] is clamped to 0..1.
class Meter extends StatelessWidget {
  final double value;
  final Color? color;
  final double height;

  const Meter({Key? key, required this.value, this.color, this.height = 4})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: SizedBox(
        width: double.infinity,
        height: height,
        child: Stack(
          children: [
            Positioned.fill(child: ColoredBox(color: p.wash)),
            FractionallySizedBox(
              widthFactor: value.isFinite ? value.clamp(0.0, 1.0) : 0,
              heightFactor: 1,
              child: ColoredBox(color: color ?? p.ink),
            ),
          ],
        ),
      ),
    );
  }
}

/// Quiet empty state: one line of ink, one of explanation.
class EmptyNote extends StatelessWidget {
  final String title;
  final String? body;

  const EmptyNote({Key? key, required this.title, this.body}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.titleMedium),
          if (body != null) ...[
            const SizedBox(height: 4),
            Text(body!, style: theme.textTheme.bodyMedium?.copyWith(
              color: context.palette.inkMuted,
              height: 1.4,
            )),
          ],
        ],
      ),
    );
  }
}

/// Modal bottom sheet with a title row and keyboard-aware padding.
Future<T?> showLedgerSheet<T>(
  BuildContext context, {
  required String title,
  required WidgetBuilder builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: Theme.of(ctx).textTheme.titleLarge),
            const SizedBox(height: 20),
            builder(ctx),
          ],
        ),
      ),
    ),
  );
}

/// Parses "1,250.50" or "1250.5". Null when not a finite number.
double? parseAmount(String text) {
  final parsed = double.tryParse(text.trim().replaceAll(',', ''));
  if (parsed == null || !parsed.isFinite) return null;
  return parsed;
}

/// The big amount field used in every entry sheet.
class AmountField extends StatelessWidget {
  final TextEditingController controller;
  final String? errorText;
  final bool autofocus;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TextInputAction? textInputAction;

  const AmountField({
    Key? key,
    required this.controller,
    this.errorText,
    this.autofocus = true,
    this.onChanged,
    this.onSubmitted,
    this.textInputAction,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return TextField(
      controller: controller,
      autofocus: autofocus,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textInputAction: textInputAction,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      style: TextStyle(
        fontSize: 36,
        fontWeight: FontWeight.w500,
        letterSpacing: -1,
        color: p.ink,
        fontFeatures: tabular,
      ),
      decoration: InputDecoration(
        filled: false,
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        errorBorder: InputBorder.none,
        focusedErrorBorder: InputBorder.none,
        contentPadding: EdgeInsets.zero,
        prefixIcon: Padding(
          padding: const EdgeInsets.only(right: 8, top: 4),
          child: Text(
            currencySymbol,
            style: TextStyle(fontSize: 18, color: p.inkMuted),
          ),
        ),
        prefixIconConstraints: const BoxConstraints(minWidth: 0),
        hintText: '0.00',
        hintStyle: TextStyle(color: p.inkFaint),
        errorText: errorText,
      ),
    );
  }
}

/// Choice row for categories: plain text pills, selected one inked.
class ChoiceWrap<T> extends StatelessWidget {
  final List<T> values;
  final T selected;
  final String Function(T) label;
  final ValueChanged<T> onChanged;

  const ChoiceWrap({
    Key? key,
    required this.values,
    required this.selected,
    required this.label,
    required this.onChanged,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final v in values)
          Semantics(
            selected: v == selected,
            button: true,
            child: Material(
              color: v == selected ? p.ink : Colors.transparent,
              shape: StadiumBorder(
                side: BorderSide(color: v == selected ? p.ink : p.rule),
              ),
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: () => onChanged(v),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  child: Text(
                    label(v),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: v == selected ? p.paper : p.ink,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
