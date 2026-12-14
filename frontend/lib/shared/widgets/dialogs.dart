import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text_styles.dart';
import 'app_widgets.dart';
import 'form_fields.dart';

class Picked<T> {
  final T? value;
  const Picked(this.value);
}

Future<bool> confirmDialog(BuildContext context,
    {required String title, required String message, String confirmLabel = 'Ya, lanjutkan', bool danger = false}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.dialog)),
      title: Text(title, style: AppText.h3),
      content: Text(message, style: AppText.body),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('Batal', style: AppText.bodySemi.copyWith(color: AppColors.textSecondary))),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: FilledButton.styleFrom(
              backgroundColor: danger ? AppColors.danger : AppColors.primary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.button + 2))),
          child: Text(confirmLabel, style: AppText.button),
        ),
      ],
    ),
  );
  return r == true;
}

/// Dialog input catatan (alasan penolakan, catatan revisi, dll).
Future<String?> reasonDialog(BuildContext context,
    {required String title, required String label, bool requiredField = true, String confirmLabel = 'Kirim', bool danger = false, String? hint}) {
  return showDialog<String>(
    context: context,
    builder: (ctx) => _ReasonDialog(title, label, requiredField, confirmLabel, danger, hint),
  );
}

class _ReasonDialog extends StatefulWidget {
  final String title, label, confirm;
  final bool req, danger;
  final String? hint;
  const _ReasonDialog(this.title, this.label, this.req, this.confirm, this.danger, this.hint);
  @override
  State<_ReasonDialog> createState() => _ReasonDialogState();
}

class _ReasonDialogState extends State<_ReasonDialog> {
  final _c = TextEditingController();
  String? _err;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.dialog)),
        title: Text(widget.title, style: AppText.h3),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(widget.label, style: AppText.label),
          const SizedBox(height: 8),
          TextField(
            controller: _c,
            maxLines: 3,
            autofocus: true,
            style: AppText.body,
            decoration: inputDeco(widget.hint ?? 'Tulis di sini...').copyWith(errorText: _err),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text('Batal', style: AppText.bodySemi.copyWith(color: AppColors.textSecondary))),
          FilledButton(
            onPressed: () {
              if (widget.req && _c.text.trim().isEmpty) {
                setState(() => _err = 'Wajib diisi');
                return;
              }
              Navigator.pop(context, _c.text.trim());
            },
            style: FilledButton.styleFrom(
                backgroundColor: widget.danger ? AppColors.danger : AppColors.primary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.button + 2))),
            child: Text(widget.confirm, style: AppText.button),
          ),
        ],
      );
}

Future<Picked<T>?> showSelectSheet<T>(BuildContext context,
    {required String title, required List<Opt<T>> options, T? selected, bool searchable = false, bool allowClear = false}) {
  return showModalBottomSheet<Picked<T>>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => _SelectSheet<T>(title, options, selected, searchable || options.length > 8, allowClear),
  );
}

class _SelectSheet<T> extends StatefulWidget {
  final String title;
  final List<Opt<T>> options;
  final T? selected;
  final bool searchable, allowClear;
  const _SelectSheet(this.title, this.options, this.selected, this.searchable, this.allowClear);
  @override
  State<_SelectSheet<T>> createState() => _SelectSheetState<T>();
}

class _SelectSheetState<T> extends State<_SelectSheet<T>> {
  String _q = '';
  @override
  Widget build(BuildContext context) {
    final list = widget.options.where((o) => o.label.toLowerCase().contains(_q.toLowerCase())).toList();
    final h = MediaQuery.of(context).size.height;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: h * 0.75),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.xl),
            child: Row(children: [
              Expanded(child: Text(widget.title, style: AppText.h3)),
              if (widget.allowClear)
                TextButton(onPressed: () => Navigator.pop(context, Picked<T>(null)), child: const Text('Reset')),
            ]),
          ),
          if (widget.searchable)
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.xl, 8, AppSpace.xl, 8),
              child: SearchBarField(hint: 'Cari...', onChanged: (v) => setState(() => _q = v)),
            ),
          Flexible(
            child: list.isEmpty
                ? Padding(padding: const EdgeInsets.all(32), child: Text('Tidak ada pilihan', style: AppText.secondary))
                : ListView.builder(
                    shrinkWrap: true,
                    itemCount: list.length,
                    itemBuilder: (_, i) {
                      final o = list[i];
                      final on = o.value == widget.selected;
                      return ListTile(
                        title: Text(o.label, style: AppText.bodyMedium),
                        subtitle: o.sub == null ? null : Text(o.sub!, style: AppText.caption),
                        trailing: on ? const Icon(Icons.check_circle, color: AppColors.primary) : null,
                        tileColor: on ? AppColors.primaryLight.withOpacity(0.5) : null,
                        onTap: () => Navigator.pop(context, Picked<T>(o.value)),
                      );
                    }),
          ),
          const SizedBox(height: 12),
        ]),
      ),
    );
  }
}

/// Hasil proses (sukses/gagal) dengan alasan yang jelas, bukan sekadar "Gagal".
Future<void> showResultSheet(BuildContext context,
    {required bool success, required String title, required String message, IconData? icon,
    String? actionLabel, VoidCallback? onAction, List<Widget> details = const []}) {
  final color = success ? AppColors.success : AppColors.danger;
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppSpace.xl, 4, AppSpace.xl, AppSpace.xl),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(shape: BoxShape.circle, color: success ? AppColors.successLight : AppColors.dangerLight),
            child: Icon(icon ?? (success ? Icons.check_rounded : Icons.error_outline), size: 36, color: color),
          ),
          const SizedBox(height: 16),
          Text(title, style: AppText.h2, textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Text(message, style: AppText.secondary, textAlign: TextAlign.center),
          ...details,
          const SizedBox(height: 20),
          if (actionLabel != null) ...[
            PrimaryButton(actionLabel, onPressed: () {
              Navigator.pop(ctx);
              onAction?.call();
            }),
            const SizedBox(height: 10),
            SecondaryButton('Tutup', onPressed: () => Navigator.pop(ctx)),
          ] else
            PrimaryButton('Selesai', onPressed: () => Navigator.pop(ctx)),
        ]),
      ),
    ),
  );
}

/// Dialog loading non-dismissible dengan pesan yang dapat diperbarui.
class ProgressDialog {
  final ValueNotifier<String> message;
  final BuildContext _ctx;
  ProgressDialog._(this._ctx, String m) : message = ValueNotifier(m);

  static ProgressDialog show(BuildContext context, String initial) {
    final p = ProgressDialog._(context, initial);
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      useRootNavigator: true,
      builder: (_) => PopScope(
        canPop: false,
        child: AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.dialog)),
          content: Row(children: [
            const SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 3)),
            const SizedBox(width: 18),
            Expanded(child: ValueListenableBuilder<String>(valueListenable: p.message, builder: (_, v, __) => Text(v, style: AppText.bodyMedium))),
          ]),
        ),
      ),
    );
    return p;
  }

  void close() {
    if (_ctx.mounted) Navigator.of(_ctx, rootNavigator: true).pop();
    message.dispose();
  }
}
