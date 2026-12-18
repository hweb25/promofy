import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../config/theme.dart';
import 'soft_ui.dart';
import 'package:promofy/config/i18n.dart';

/// Shared pieces for ordering, booking and tracking screens.

const _jakarta = 'Jakarta';

/// White top bar: back button, title and a small line under it.
class FlowTopBar extends StatelessWidget {
  final String title;
  final String? subtitle;
  final VoidCallback onBack;
  final Widget? trailing;
  const FlowTopBar({super.key, required this.title, this.subtitle, required this.onBack, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16, MediaQuery.of(context).padding.top + 8, 16, 10),
      child: Row(
        children: [
          SoftIconButton(icon: Icons.arrow_back_rounded, onTap: onBack),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontFamily: _jakarta, fontSize: 18, fontWeight: FontWeight.w700, color: Soft.ink, letterSpacing: -0.3)),
                if (subtitle != null)
                  Text(subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontFamily: _jakarta, fontSize: 12.5, color: AppTheme.textSecondary)),
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// Black button pinned to the bottom of the screen.
class BottomCta extends StatelessWidget {
  final String label;
  final String? trailing;
  final VoidCallback? onTap;
  final bool loading;
  final String? note;
  const BottomCta({super.key, required this.label, this.trailing, this.onTap, this.loading = false, this.note});

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null && !loading;
    return Container(
      padding: EdgeInsets.fromLTRB(20, 12, 20, MediaQuery.of(context).padding.bottom + 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Soft.line)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (note != null) ...[
            Text(note!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontFamily: _jakarta, fontSize: 12, height: 1.4, color: AppTheme.textSecondary)),
            const SizedBox(height: 8),
          ],
          Material(
            color: enabled ? Soft.ink : Soft.ink.withOpacity(0.25),
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: enabled
                  ? () {
                      HapticFeedback.lightImpact();
                      onTap!();
                    }
                  : null,
              child: SizedBox(
                height: 56,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: loading
                      ? const Center(
                          child: SizedBox(
                              width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white)))
                      : Row(
                          children: [
                            Expanded(
                              child: Text(label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: trailing == null ? TextAlign.center : TextAlign.start,
                                  style: const TextStyle(
                                      fontFamily: _jakarta, fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
                            ),
                            if (trailing != null)
                              Text(trailing!,
                                  style: const TextStyle(
                                      fontFamily: _jakarta, fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
                          ],
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// − 2 + control. Shows a single "+" while the quantity is 0.
class QtyStepper extends StatelessWidget {
  final int qty;
  final ValueChanged<int> onChanged;
  final int max;
  const QtyStepper({super.key, required this.qty, required this.onChanged, this.max = 50});

  @override
  Widget build(BuildContext context) {
    Widget btn(IconData icon, VoidCallback? onTap, {bool dark = false}) => Material(
          color: dark ? Soft.ink : Colors.white,
          shape: const CircleBorder(side: BorderSide(color: Soft.line)),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap == null
                ? null
                : () {
                    HapticFeedback.selectionClick();
                    onTap();
                  },
            child: SizedBox(width: 34, height: 34, child: Icon(icon, size: 18, color: dark ? Colors.white : Soft.ink)),
          ),
        );
    if (qty <= 0) return btn(Icons.add_rounded, () => onChanged(1), dark: true);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        btn(qty == 1 ? Icons.delete_outline_rounded : Icons.remove_rounded, () => onChanged(qty - 1)),
        SizedBox(
          width: 30,
          child: Text('$qty',
              textAlign: TextAlign.center,
              style: const TextStyle(fontFamily: _jakarta, fontSize: 15, fontWeight: FontWeight.w700, color: Soft.ink)),
        ),
        btn(Icons.add_rounded, qty >= max ? null : () => onChanged(qty + 1), dark: true),
      ],
    );
  }
}

/// Pill choices in a wrap ("Efectivo", "Tarjeta"…).
class PillChoice<T> extends StatelessWidget {
  final List<(T, String, IconData?)> options;
  final T? value;
  final ValueChanged<T> onChanged;
  const PillChoice({super.key, required this.options, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final (v, label, icon) in options)
          Material(
            color: v == value ? Soft.ink : Colors.white,
            shape: StadiumBorder(side: BorderSide(color: v == value ? Soft.ink : Soft.line)),
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: () {
                HapticFeedback.selectionClick();
                onChanged(v);
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: 17, color: v == value ? Colors.white : Soft.ink),
                      const SizedBox(width: 7),
                    ],
                    Text(label,
                        style: TextStyle(
                            fontFamily: _jakarta,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: v == value ? Colors.white : Soft.ink)),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Two-option switch ("Para recoger | A domicilio").
class ModeSwitch extends StatelessWidget {
  final String value;
  final List<(String, String, IconData)> options;
  final ValueChanged<String> onChanged;
  const ModeSwitch({super.key, required this.value, required this.options, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: Soft.grey, borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          for (final (v, label, icon) in options)
            Expanded(
              child: GestureDetector(
                onTap: () {
                  if (v == value) return;
                  HapticFeedback.selectionClick();
                  onChanged(v);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  height: 44,
                  decoration: BoxDecoration(
                    color: v == value ? Colors.white : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: v == value ? Soft.float : null,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(icon, size: 18, color: v == value ? Soft.ink : AppTheme.textSecondary),
                      const SizedBox(width: 7),
                      Text(label,
                          style: TextStyle(
                              fontFamily: _jakarta,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: v == value ? Soft.ink : AppTheme.textSecondary)),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Small grey title above a block of a form.
class FormLabel extends StatelessWidget {
  final String text;
  final String? hint;
  const FormLabel(this.text, {super.key, this.hint});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(text, style: Soft.section.copyWith(fontSize: 16)),
          if (hint != null) ...[
            const SizedBox(width: 8),
            Expanded(
              child: Text(hint!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontFamily: _jakarta, fontSize: 12.5, color: AppTheme.textSecondary)),
            ),
          ],
        ],
      ),
    );
  }
}

/// "Subtotal ........ $120" row.
class MoneyRow extends StatelessWidget {
  final String label;
  final String value;
  final bool strong;
  final Color? color;
  final IconData? icon;
  final String? struck;
  const MoneyRow(this.label, this.value, {super.key, this.strong = false, this.color, this.icon, this.struck});

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontFamily: _jakarta,
      fontSize: strong ? 17 : 14,
      fontWeight: strong ? FontWeight.w700 : FontWeight.w500,
      color: color ?? (strong ? Soft.ink : const Color(0xFF4A4F5C)),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          if (icon != null) ...[Icon(icon, size: 16, color: color ?? AppTheme.textSecondary), const SizedBox(width: 6)],
          Expanded(child: Text(label, style: style)),
          if (struck != null) ...[
            Text(struck!,
                style: style.copyWith(
                    decoration: TextDecoration.lineThrough, color: AppTheme.textLight, fontWeight: FontWeight.w500)),
            const SizedBox(width: 6),
          ],
          Text(value, style: style),
        ],
      ),
    );
  }
}

/// Soft grey note with an icon.
class InfoNote extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color? background;
  final Color? color;
  const InfoNote({super.key, required this.icon, required this.text, this.background, this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(color: background ?? Soft.grey, borderRadius: BorderRadius.circular(14)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color ?? Soft.ink),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text,
                style: TextStyle(fontFamily: _jakarta, fontSize: 13.5, height: 1.45, color: color ?? const Color(0xFF3A3F4B))),
          ),
        ],
      ),
    );
  }
}

/// Big buttons on a business page or a deal: "Pedir para recoger",
/// "Pedir a domicilio", "Agendar cita".
class OrderButtons extends StatelessWidget {
  final VoidCallback? onPickup;
  final VoidCallback? onDelivery;
  final VoidCallback? onBook;
  final String? caption;
  const OrderButtons({super.key, this.onPickup, this.onDelivery, this.onBook, this.caption});

  @override
  Widget build(BuildContext context) {
    final items = <(IconData, String, VoidCallback)>[
      if (onPickup != null) (Icons.shopping_bag_outlined, tr('Pedir para recoger'), onPickup!),
      if (onDelivery != null) (Icons.delivery_dining_outlined, tr('Pedir a domicilio'), onDelivery!),
      if (onBook != null) (Icons.event_available_outlined, tr('Agendar cita'), onBook!),
    ];
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: Material(
                  color: i == 0 ? Soft.ink : Soft.grey,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () {
                      HapticFeedback.lightImpact();
                      items[i].$3();
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
                      child: Column(
                        children: [
                          Icon(items[i].$1, size: 22, color: i == 0 ? Colors.white : Soft.ink),
                          const SizedBox(height: 6),
                          Text(items[i].$2,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              style: TextStyle(
                                  fontFamily: _jakarta,
                                  fontSize: 12.5,
                                  height: 1.2,
                                  fontWeight: FontWeight.w700,
                                  color: i == 0 ? Colors.white : Soft.ink)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
        if (caption != null) ...[
          const SizedBox(height: 8),
          Text(caption!,
              textAlign: TextAlign.center,
              style: const TextStyle(fontFamily: _jakarta, fontSize: 12, color: AppTheme.textSecondary)),
        ],
      ],
    );
  }
}

/// Vertical steps for an order: done steps in ink, the current one pulsing blue.
class StepsTimeline extends StatelessWidget {
  final List<(String, String?)> steps;
  final int current;
  final bool failed;
  const StepsTimeline({super.key, required this.steps, required this.current, this.failed = false});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < steps.length; i++)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 26,
                  child: Column(
                    children: [
                      Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: failed && i == current
                              ? AppTheme.errorColor
                              : i < current
                                  ? Soft.ink
                                  : i == current
                                      ? Soft.accent
                                      : Colors.white,
                          border: Border.all(color: i <= current ? Colors.transparent : Soft.line, width: 2),
                        ),
                        child: i < current
                            ? const Icon(Icons.check_rounded, size: 14, color: Colors.white)
                            : i == current
                                ? Icon(failed ? Icons.close_rounded : Icons.circle, size: failed ? 14 : 8, color: Colors.white)
                                : null,
                      ),
                      if (i < steps.length - 1)
                        Expanded(
                          child: Container(width: 2, color: i < current ? Soft.ink : Soft.line),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(bottom: i < steps.length - 1 ? 18 : 0, top: 1),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(steps[i].$1,
                            style: TextStyle(
                                fontFamily: _jakarta,
                                fontSize: 14.5,
                                fontWeight: i == current ? FontWeight.w700 : FontWeight.w500,
                                color: i <= current ? Soft.ink : AppTheme.textLight)),
                        if (steps[i].$2 != null)
                          Text(steps[i].$2!,
                              style: const TextStyle(fontFamily: _jakarta, fontSize: 12.5, color: AppTheme.textSecondary)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

void showFlowError(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message), behavior: SnackBarBehavior.floating));
}
