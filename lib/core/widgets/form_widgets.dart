import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../utils/fa.dart';
import 'jalali_picker.dart';

InputDecoration inputDeco(BuildContext c, String label, {String? hint, Widget? suffix, Widget? prefix}) => InputDecoration(
      labelText: label,
      hintText: hint,
      suffixIcon: suffix,
      prefixIcon: prefix,
      filled: true,
      fillColor: c.fieldFill,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: c.cs.primary, width: 1.5)),
      errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Colors.redAccent)),
      focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Colors.redAccent, width: 1.5)),
    );

class AppField extends StatelessWidget {
  const AppField({super.key, required this.controller, required this.label, this.validator, this.maxLines = 1, this.keyboard, this.hint, this.onChanged});
  final TextEditingController controller;
  final String label;
  final String? hint;
  final String? Function(String?)? validator;
  final int maxLines;
  final TextInputType? keyboard;
  final ValueChanged<String>? onChanged;
  @override
  Widget build(BuildContext context) => TextFormField(
        controller: controller,
        validator: validator,
        maxLines: maxLines,
        minLines: maxLines > 1 ? 3 : 1,
        keyboardType: keyboard ?? (maxLines > 1 ? TextInputType.multiline : TextInputType.text),
        onChanged: onChanged,
        decoration: inputDeco(context, label, hint: hint),
      );
}

class PickerField extends StatelessWidget {
  const PickerField({super.key, required this.label, required this.value, required this.icon, required this.onTap});
  final String label, value;
  final IconData icon;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: InputDecorator(
          decoration: inputDeco(context, label, suffix: Icon(icon, color: context.muted)),
          child: Text(value),
        ),
      );
}

class DateField extends StatelessWidget {
  const DateField({super.key, required this.label, required this.value, required this.onChanged});
  final String label;
  final DateTime value;
  final ValueChanged<DateTime> onChanged;
  @override
  Widget build(BuildContext context) => PickerField(
        label: label,
        value: jDateLong(value),
        icon: Icons.calendar_month_rounded,
        onTap: () async {
          final d = await pickJalaliDate(context, initial: value);
          if (d != null) onChanged(d);
        },
      );
}

class TimeField extends StatelessWidget {
  const TimeField({super.key, required this.label, required this.minutes, required this.onChanged});
  final String label;
  final int minutes; // دقیقه از نیمه‌شب
  final ValueChanged<int> onChanged;
  @override
  Widget build(BuildContext context) => PickerField(
        label: label,
        value: minToHm(minutes),
        icon: Icons.schedule_rounded,
        onTap: () async {
          final t = await showTimePicker(context: context, initialTime: TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60));
          if (t != null) onChanged(t.hour * 60 + t.minute);
        },
      );
}

class DropdownField<T> extends StatelessWidget {
  const DropdownField({super.key, required this.label, required this.value, required this.items, required this.onChanged, this.validator});
  final String label;
  final T value;
  final Map<T, String> items;
  final ValueChanged<T> onChanged;
  final String? Function(T?)? validator;
  @override
  Widget build(BuildContext context) => DropdownButtonFormField<T>(
        value: value,
        isExpanded: true,
        validator: validator,
        decoration: inputDeco(context, label),
        items: [for (final e in items.entries) DropdownMenuItem<T>(value: e.key, child: Text(e.value, overflow: TextOverflow.ellipsis))],
        onChanged: (v) => onChanged(v as T),
      );
}

const reminderOptions = <int?, String>{
  null: 'بدون یادآوری',
  10: '۱۰ دقیقه قبل',
  30: '۳۰ دقیقه قبل',
  60: '۱ ساعت قبل',
  180: '۳ ساعت قبل',
  1440: '۱ روز قبل',
  2880: '۲ روز قبل',
  10080: '۱ هفته قبل',
};

class ColorPickerRow extends StatelessWidget {
  const ColorPickerRow({super.key, required this.selected, required this.onChanged});
  final int selected;
  final ValueChanged<int> onChanged;
  @override
  Widget build(BuildContext context) => Wrap(spacing: 10, runSpacing: 10, children: [
        for (final c in AppColors.palette)
          GestureDetector(
            onTap: () => onChanged(c.toARGB32Compat()),
            child: Container(
              width: 38, height: 38,
              decoration: BoxDecoration(color: c, shape: BoxShape.circle, border: Border.all(color: selected == c.toARGB32Compat() ? context.cs.onSurface : Colors.transparent, width: 3)),
              child: selected == c.toARGB32Compat() ? const Icon(Icons.check, color: Colors.white, size: 20) : null,
            ),
          ),
      ]);
}

extension ColorInt on Color {
  /// مقدار ARGB به‌صورت عدد صحیح، سازگار با نسخه‌های مختلف Flutter.
  // ignore: deprecated_member_use
  int toARGB32Compat() => value;
}
