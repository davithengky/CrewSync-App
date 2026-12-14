import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import 'dialogs.dart';

class Opt<T> {
  final T value;
  final String label;
  final String? sub;
  const Opt(this.value, this.label, [this.sub]);
}

InputDecoration inputDeco(String? hint, {Widget? suffix, IconData? prefix, bool error = false}) {
  OutlineInputBorder b(Color c, [double w = 1]) =>
      OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.input), borderSide: BorderSide(color: c, width: w));
  return InputDecoration(
    hintText: hint,
    hintStyle: AppText.body.copyWith(color: AppColors.textMuted),
    filled: true,
    fillColor: Colors.white,
    suffixIcon: suffix,
    prefixIcon: prefix == null ? null : Icon(prefix, size: 20, color: AppColors.textMuted),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    border: b(AppColors.border),
    enabledBorder: b(AppColors.border),
    focusedBorder: b(AppColors.primary, 1.5),
    errorBorder: b(AppColors.danger),
    focusedErrorBorder: b(AppColors.danger, 1.5),
    disabledBorder: b(AppColors.border),
    errorStyle: AppText.caption.copyWith(color: AppColors.danger),
  );
}

class FieldShell extends StatelessWidget {
  final String label;
  final Widget child;
  final String? error;
  final bool required;
  const FieldShell({super.key, required this.label, required this.child, this.error, this.required = false});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpace.lg),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text.rich(TextSpan(text: label, style: AppText.label, children: [
            if (required) TextSpan(text: ' *', style: AppText.label.copyWith(color: AppColors.danger)),
          ])),
          const SizedBox(height: 6),
          child,
          if (error != null)
            Padding(padding: const EdgeInsets.only(top: 6, left: 4), child: Text(error!, style: AppText.caption.copyWith(color: AppColors.danger))),
        ]),
      );
}

class AppTextField extends StatelessWidget {
  final String label;
  final TextEditingController? controller;
  final String? hint;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final bool obscure, enabled, required;
  final int maxLines;
  final Widget? suffix;
  final IconData? prefix;
  final ValueChanged<String>? onChanged;
  final TextInputAction? action;
  final ValueChanged<String>? onSubmitted;
  final Iterable<String>? autofillHints;

  const AppTextField({super.key, required this.label, this.controller, this.hint, this.validator, this.keyboardType,
      this.obscure = false, this.enabled = true, this.required = false, this.maxLines = 1, this.suffix, this.prefix,
      this.onChanged, this.action, this.onSubmitted, this.autofillHints});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.lg),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text.rich(TextSpan(text: label, style: AppText.label, children: [
          if (required) TextSpan(text: ' *', style: AppText.label.copyWith(color: AppColors.danger)),
        ])),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          validator: validator,
          keyboardType: maxLines > 1 ? TextInputType.multiline : keyboardType,
          obscureText: obscure,
          enabled: enabled,
          maxLines: obscure ? 1 : maxLines,
          minLines: maxLines > 1 ? 3 : 1,
          onChanged: onChanged,
          textInputAction: action,
          onFieldSubmitted: onSubmitted,
          autofillHints: autofillHints,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          style: AppText.bodyLg.copyWith(fontSize: 15),
          decoration: inputDeco(hint, suffix: suffix, prefix: prefix),
        ),
      ]),
    );
  }
}

class _Box extends StatelessWidget {
  final String text;
  final bool placeholder, enabled, error;
  final IconData icon;
  final VoidCallback? onTap;
  const _Box(this.text, this.placeholder, this.icon, this.onTap, this.enabled, this.error);
  @override
  Widget build(BuildContext context) => Material(
        color: enabled ? Colors.white : AppColors.neutralLight,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.input),
          side: BorderSide(color: error ? AppColors.danger : AppColors.border),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.input),
          onTap: enabled ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(children: [
              Expanded(
                  child: Text(text,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.bodyLg.copyWith(fontSize: 15, color: placeholder ? AppColors.textMuted : AppColors.textPrimary))),
              Icon(icon, size: 20, color: AppColors.textMuted),
            ]),
          ),
        ),
      );
}

class SelectField<T> extends StatelessWidget {
  final String label, hint;
  final T? value;
  final List<Opt<T>> options;
  final ValueChanged<T?> onChanged;
  final String? Function(T?)? validator;
  final bool enabled, required, searchable, allowClear;

  const SelectField({super.key, required this.label, this.hint = 'Pilih', this.value, required this.options,
      required this.onChanged, this.validator, this.enabled = true, this.required = false, this.searchable = false, this.allowClear = false});

  @override
  Widget build(BuildContext context) {
    return FormField<T>(
      key: ValueKey('$label-$value-${options.length}'),
      initialValue: value,
      validator: validator,
      enabled: enabled,
      builder: (st) {
        final sel = options.where((o) => o.value == value).toList();
        return FieldShell(
          label: label,
          required: required,
          error: st.errorText,
          child: _Box(sel.isEmpty ? hint : sel.first.label, sel.isEmpty, Icons.keyboard_arrow_down, () async {
            FocusScope.of(context).unfocus();
            final r = await showSelectSheet<T>(context, title: label, options: options, selected: value, searchable: searchable, allowClear: allowClear);
            if (r != null) onChanged(r.value);
          }, enabled, st.hasError),
        );
      },
    );
  }
}

class DateField extends StatelessWidget {
  final String label;
  final DateTime? value;
  final ValueChanged<DateTime?> onChanged;
  final DateTime? first, last;
  final String? Function(DateTime?)? validator;
  final bool required, enabled;
  const DateField({super.key, required this.label, this.value, required this.onChanged, this.first, this.last,
      this.validator, this.required = false, this.enabled = true});

  @override
  Widget build(BuildContext context) {
    return FormField<DateTime>(
      key: ValueKey('$label-${value?.toIso8601String()}'),
      initialValue: value,
      validator: validator,
      builder: (st) => FieldShell(
        label: label,
        required: required,
        error: st.errorText,
        child: _Box(value == null ? 'Pilih tanggal' : Fmt.date(value), value == null, Icons.calendar_today_outlined, () async {
          final now = DateTime.now();
          final r = await showDatePicker(
            context: context,
            initialDate: value ?? now,
            firstDate: first ?? DateTime(now.year - 3),
            lastDate: last ?? DateTime(now.year + 3),
          );
          if (r != null) onChanged(r);
        }, enabled, st.hasError),
      ),
    );
  }
}

class TimeField extends StatelessWidget {
  final String label;
  final TimeOfDay? value;
  final ValueChanged<TimeOfDay?> onChanged;
  final String? Function(TimeOfDay?)? validator;
  final bool required;
  const TimeField({super.key, required this.label, this.value, required this.onChanged, this.validator, this.required = false});

  @override
  Widget build(BuildContext context) {
    return FormField<TimeOfDay>(
      key: ValueKey('$label-${value?.hour}-${value?.minute}'),
      initialValue: value,
      validator: validator,
      builder: (st) => FieldShell(
        label: label,
        required: required,
        error: st.errorText,
        child: _Box(value == null ? 'Pilih jam' : Fmt.tod(value!), value == null, Icons.access_time, () async {
          final r = await showTimePicker(
            context: context,
            initialTime: value ?? TimeOfDay.now(),
            builder: (c, w) => MediaQuery(data: MediaQuery.of(c).copyWith(alwaysUse24HourFormat: true), child: w!),
          );
          if (r != null) onChanged(r);
        }, true, st.hasError),
      ),
    );
  }
}

/// Banner error form (mis. konflik jadwal dari backend).
class FormErrorBanner extends StatelessWidget {
  final String? message;
  const FormErrorBanner(this.message, {super.key});
  @override
  Widget build(BuildContext context) {
    if (message == null) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpace.lg),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.dangerLight,
        borderRadius: BorderRadius.circular(AppRadius.input),
        border: Border.all(color: AppColors.danger.withOpacity(0.3)),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Icon(Icons.error_outline, color: AppColors.danger, size: 20),
        const SizedBox(width: 10),
        Expanded(child: Text(message!, style: AppText.body.copyWith(color: AppColors.danger))),
      ]),
    );
  }
}
