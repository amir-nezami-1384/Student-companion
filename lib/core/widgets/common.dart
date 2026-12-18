import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../theme/app_theme.dart';

class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.onTap, this.padding = const EdgeInsets.all(16), this.color, this.margin = EdgeInsets.zero});
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding, margin;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(20);
    return Container(
      margin: margin,
      decoration: BoxDecoration(color: color ?? context.card, borderRadius: r, border: Border.all(color: context.border)),
      child: ClipRRect(
        borderRadius: r,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
        ),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.action, this.onAction});
  final String text;
  final String? action;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
        child: Row(children: [
          Expanded(child: Text(text, style: context.tt.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
          if (action != null) TextButton(onPressed: onAction, child: Text(action!)),
        ]),
      );
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, this.message, this.actionLabel, this.onAction});
  final IconData icon;
  final String title;
  final String? message, actionLabel;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 84, height: 84,
              decoration: BoxDecoration(color: tint(context.cs.primary, 0.12), shape: BoxShape.circle),
              child: Icon(icon, size: 40, color: context.cs.primary),
            ),
            const SizedBox(height: 16),
            Text(title, style: context.tt.titleMedium?.copyWith(fontWeight: FontWeight.w700), textAlign: TextAlign.center),
            if (message != null) ...[
              const SizedBox(height: 6),
              Text(message!, style: TextStyle(color: context.muted), textAlign: TextAlign.center),
            ],
            if (actionLabel != null) ...[
              const SizedBox(height: 16),
              FilledButton.icon(onPressed: onAction, icon: const Icon(Icons.add), label: Text(actionLabel!)),
            ],
          ]),
        ),
      );
}

/// نمایش یکپارچه وضعیت Loading / خطا / داده برای AsyncValue.
Widget asyncBody<T>(AsyncValue<T> v, Widget Function(T) builder) => v.when(
      data: builder,
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Padding(padding: const EdgeInsets.all(24), child: Text('خطا در بارگذاری اطلاعات:\n$e', textAlign: TextAlign.center))),
    );

void showMsg(BuildContext context, String text, {bool error = false}) {
  final m = ScaffoldMessenger.of(context);
  m.hideCurrentSnackBar();
  m.showSnackBar(SnackBar(content: Text(text), backgroundColor: error ? Colors.red.shade700 : null));
}

Future<bool> confirmDialog(BuildContext context, String title, String message, {String confirm = 'تأیید', bool danger = false}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('انصراف')),
        FilledButton(
          style: danger ? FilledButton.styleFrom(backgroundColor: Colors.red.shade600, foregroundColor: Colors.white) : null,
          onPressed: () => Navigator.pop(c, true),
          child: Text(confirm),
        ),
      ],
    ),
  );
  return r ?? false;
}

class Chip2 extends StatelessWidget {
  const Chip2(this.text, {super.key, required this.color, this.icon});
  final String text;
  final Color color;
  final IconData? icon;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: tint(color, 0.16), borderRadius: BorderRadius.circular(20)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 14, color: color), const SizedBox(width: 4)],
          Flexible(child: Text(text, style: TextStyle(fontSize: 12, color: context.dark ? color : Color.alphaBlend(const Color(0x66000000), color), fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis)),
        ]),
      );
}

class SimpleBarChart extends StatelessWidget {
  const SimpleBarChart({super.key, required this.values, required this.labels, required this.valueLabel, this.color, this.height = 150, this.highlightLast = false});
  final List<double> values;
  final List<String> labels;
  final String Function(double) valueLabel;
  final Color? color;
  final double height;
  final bool highlightLast;
  @override
  Widget build(BuildContext context) {
    final maxV = values.fold<double>(0, (a, b) => b > a ? b : a);
    final c = color ?? context.cs.primary;
    return SizedBox(
      height: height + 44,
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        for (var i = 0; i < values.length; i++)
          Expanded(
            child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
              Text(values[i] > 0 ? valueLabel(values[i]) : '', style: TextStyle(fontSize: 10, color: context.muted), maxLines: 1),
              const SizedBox(height: 3),
              AnimatedContainer(
                duration: const Duration(milliseconds: 500),
                curve: Curves.easeOutCubic,
                width: 18,
                height: maxV <= 0 ? 3.0 : (values[i] / maxV * height).clamp(3.0, height).toDouble(),
                decoration: BoxDecoration(
                  color: values[i] <= 0 ? tint(c, 0.2) : (highlightLast && i == values.length - 1 ? AppColors.yellow : c),
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              const SizedBox(height: 6),
              Text(labels[i], style: TextStyle(fontSize: 10, color: context.muted), maxLines: 1, overflow: TextOverflow.clip),
            ]),
          ),
      ]),
    );
  }
}
