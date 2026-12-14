import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';

PreferredSizeWidget crewAppBar(String title, {List<Widget>? actions, PreferredSizeWidget? bottom}) =>
    _CrewAppBar(title, actions, bottom);

class _CrewAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final List<Widget>? actions;
  final PreferredSizeWidget? bottom;
  const _CrewAppBar(this.title, this.actions, this.bottom);

  @override
  Size get preferredSize => Size.fromHeight(64 + (bottom?.preferredSize.height ?? 0));

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();
    return AppBar(
      automaticallyImplyLeading: false,
      leadingWidth: canPop ? 64 : 0,
      leading: canPop
          ? Padding(
              padding: const EdgeInsets.only(left: 20),
              child: Center(
                child: Material(
                  color: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: AppColors.border)),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => Navigator.of(context).maybePop(),
                    child: const SizedBox(width: 40, height: 40, child: Icon(Icons.arrow_back_rounded, size: 20, color: AppColors.navy)),
                  ),
                ),
              ),
            )
          : null,
      titleSpacing: canPop ? 4 : AppSpace.pageH,
      title: Text(title, style: AppText.h2.copyWith(letterSpacing: -0.2)),
      toolbarHeight: 64,
      backgroundColor: AppColors.background,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      actions: [...?actions, const SizedBox(width: 8)],
      bottom: bottom,
    );
  }
}

/// Tab bar bergaya segmented-pill (indikator navy).
PreferredSizeWidget crewTabBar(List<String> labels) => PreferredSize(
      preferredSize: const Size.fromHeight(62),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppSpace.pageH, 0, AppSpace.pageH, 12),
        child: Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
          child: TabBar(
            dividerColor: Colors.transparent,
            indicatorSize: TabBarIndicatorSize.tab,
            indicator: BoxDecoration(color: AppColors.navy, borderRadius: BorderRadius.circular(12)),
            labelColor: Colors.white,
            unselectedLabelColor: AppColors.textSecondary,
            labelStyle: AppText.bodySemi,
            unselectedLabelStyle: AppText.bodyMedium,
            splashBorderRadius: BorderRadius.circular(12),
            tabs: [for (final l in labels) Tab(height: 40, text: l)],
          ),
        ),
      ),
    );

void showSnack(BuildContext context, String msg, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Row(children: [
        Icon(error ? Icons.error_outline : Icons.check_circle_outline, color: Colors.white, size: 20),
        const SizedBox(width: 10),
        Expanded(child: Text(msg, style: AppText.body.copyWith(color: Colors.white))),
      ]),
      backgroundColor: error ? AppColors.danger : AppColors.success,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ));
}

class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final Color? color;
  final Color? borderColor;
  const AppCard({super.key, required this.child, this.padding = const EdgeInsets.all(AppSpace.lg), this.onTap, this.color, this.borderColor});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color ?? AppColors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: BorderSide(color: borderColor ?? AppColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.card),
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

class _BadgeStyle {
  final String label;
  final Color fg, bg;
  final IconData icon;
  const _BadgeStyle(this.label, this.fg, this.bg, this.icon);
}

_BadgeStyle _styleFor(String s) {
  const n = AppColors.textSecondary, nb = AppColors.neutralLight;
  switch (s) {
    case 'active': return const _BadgeStyle('Active', AppColors.success, AppColors.successLight, Icons.check_circle);
    case 'inactive': return const _BadgeStyle('Inactive', n, nb, Icons.remove_circle_outline);
    case 'draft': return const _BadgeStyle('Draft', n, nb, Icons.edit_note);
    case 'published': return const _BadgeStyle('Published', AppColors.info, AppColors.infoLight, Icons.public);
    case 'pending': return const _BadgeStyle('Pending', AppColors.warning, AppColors.warningLight, Icons.schedule);
    case 'approved': return const _BadgeStyle('Approved', AppColors.success, AppColors.successLight, Icons.check_circle);
    case 'rejected': return const _BadgeStyle('Rejected', AppColors.danger, AppColors.dangerLight, Icons.cancel);
    case 'cancelled': return const _BadgeStyle('Cancelled', AppColors.danger, AppColors.dangerLight, Icons.block);
    case 'in_progress': return const _BadgeStyle('In Progress', AppColors.info, AppColors.infoLight, Icons.autorenew);
    case 'submitted': return const _BadgeStyle('Submitted', AppColors.warning, AppColors.warningLight, Icons.upload_file);
    case 'revision_requested': return const _BadgeStyle('Revision Requested', AppColors.warning, AppColors.warningLight, Icons.replay);
    case 'completed': return const _BadgeStyle('Completed', AppColors.success, AppColors.successLight, Icons.task_alt);
    case 'late': return const _BadgeStyle('Late', AppColors.danger, AppColors.dangerLight, Icons.alarm);
    case 'present': return const _BadgeStyle('Present', AppColors.success, AppColors.successLight, Icons.check_circle);
    case 'absent': return const _BadgeStyle('Absent', AppColors.danger, AppColors.dangerLight, Icons.person_off);
    case 'incomplete': return const _BadgeStyle('Incomplete', AppColors.warning, AppColors.warningLight, Icons.timelapse);
    case 'corrected': return const _BadgeStyle('Corrected', AppColors.info, AppColors.infoLight, Icons.edit);
    case 'not_started': return const _BadgeStyle('Not Started', n, nb, Icons.hourglass_empty);
    case 'todo': return const _BadgeStyle('To Do', n, nb, Icons.radio_button_unchecked);
    case 'low': return const _BadgeStyle('Low', n, nb, Icons.arrow_downward);
    case 'medium': return const _BadgeStyle('Medium', AppColors.info, AppColors.infoLight, Icons.remove);
    case 'high': return const _BadgeStyle('High', AppColors.warning, AppColors.warningLight, Icons.arrow_upward);
    case 'urgent': return const _BadgeStyle('Urgent', AppColors.danger, AppColors.dangerLight, Icons.priority_high);
    default: return _BadgeStyle(Fmt.humanize(s), n, nb, Icons.circle);
  }
}

/// Status konsisten di seluruh aplikasi (ikon + label, bukan hanya warna).
class StatusBadge extends StatelessWidget {
  final String status;
  final bool compact;
  const StatusBadge(this.status, {super.key, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final s = _styleFor(status);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 10, vertical: 4),
      decoration: BoxDecoration(color: s.bg, borderRadius: BorderRadius.circular(AppRadius.badge)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(s.icon, size: 12, color: s.fg),
        const SizedBox(width: 4),
        Text(s.label, style: AppText.caption.copyWith(color: s.fg, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}

Color statusColor(String s) => _styleFor(s).fg;

class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool loading, danger, expand, accent;
  final IconData? icon;
  const PrimaryButton(this.label, {super.key, this.onPressed, this.loading = false, this.danger = false, this.icon, this.expand = true, this.accent = false});

  @override
  Widget build(BuildContext context) {
    final bg = danger ? AppColors.danger : (accent ? AppColors.primary : AppColors.navy);
    return FilledButton(
      onPressed: loading ? null : onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: bg,
        foregroundColor: Colors.white,
        disabledBackgroundColor: loading ? bg.withOpacity(0.7) : AppColors.neutralLight,
        disabledForegroundColor: loading ? Colors.white : AppColors.textMuted,
        minimumSize: Size(expand ? double.infinity : 0, 54),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.button)),
        textStyle: AppText.button,
      ),
      child: loading
          ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
          : Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
              if (icon != null) ...[Icon(icon, size: 18), const SizedBox(width: 8)],
              Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
            ]),
    );
  }
}

class SecondaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool expand, danger;
  const SecondaryButton(this.label, {super.key, this.onPressed, this.icon, this.expand = true, this.danger = false});

  @override
  Widget build(BuildContext context) {
    final fg = danger ? AppColors.danger : AppColors.navy;
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: fg,
        backgroundColor: Colors.white,
        side: BorderSide(color: danger ? AppColors.danger.withOpacity(0.4) : AppColors.border),
        minimumSize: Size(expand ? double.infinity : 0, 54),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.button)),
        textStyle: AppText.button.copyWith(color: fg),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
        if (icon != null) ...[Icon(icon, size: 18), const SizedBox(width: 8)],
        Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
      ]),
    );
  }
}

class AppAvatar extends StatelessWidget {
  final String name;
  final double size;
  final bool dark, strong;
  const AppAvatar(this.name, {super.key, this.size = 44, this.dark = false, this.strong = false});

  @override
  Widget build(BuildContext context) {
    final bg = dark ? Colors.white.withOpacity(0.16) : (strong ? AppColors.navy : AppColors.softIndigo);
    final fg = dark || strong ? Colors.white : AppColors.navy;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(size * 0.32)),
      child: Text(Fmt.initials(name), style: AppText.bodySemi.copyWith(fontSize: size * 0.34, color: fg)),
    );
  }
}

class SectionHeader extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;
  const SectionHeader(this.title, {super.key, this.action, this.onAction});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpace.md),
        child: Row(children: [
          Expanded(child: Text(title, style: AppText.h3.copyWith(fontSize: 16))),
          if (action != null) TextButton(onPressed: onAction, child: Text(action!, style: AppText.bodySemi.copyWith(color: AppColors.primary))),
        ]),
      );
}

class InfoRow extends StatelessWidget {
  final String label;
  final String? value;
  final IconData? icon;
  final Widget? trailing;
  const InfoRow(this.label, this.value, {super.key, this.icon, this.trailing});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (icon != null) ...[Icon(icon, size: 18, color: AppColors.textMuted), const SizedBox(width: 10)],
          SizedBox(width: 120, child: Text(label, style: AppText.secondary)),
          Expanded(child: trailing ?? Text((value == null || value!.isEmpty) ? '-' : value!, style: AppText.bodyMedium)),
        ]),
      );
}

class SummaryCard extends StatelessWidget {
  final String label, value;
  final String? desc;
  final IconData icon;
  final Color color;
  final Color bg;
  final VoidCallback? onTap;
  const SummaryCard({super.key, required this.label, required this.value, required this.icon, this.desc,
      this.color = AppColors.primary, this.bg = AppColors.primaryLight, this.onTap});

  @override
  Widget build(BuildContext context) => AppCard(
        onTap: onTap,
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(label, style: AppText.secondary.copyWith(fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis)),
            Icon(icon, size: 18, color: AppColors.textMuted),
          ]),
          const SizedBox(height: 8),
          Text(value, style: AppText.h1.copyWith(fontSize: 30, letterSpacing: -0.5)),
          if (desc != null)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(desc!, style: AppText.caption.copyWith(color: color == AppColors.primary ? AppColors.textSecondary : color), maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
        ]),
      );
}

/// Grid 2 kolom yang aman untuk berbagai lebar layar (tanpa tinggi fixed).
class TwoCol extends StatelessWidget {
  final List<Widget> children;
  const TwoCol(this.children, {super.key});
  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i += 2) {
      rows.add(Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(child: children[i]),
            const SizedBox(width: 12),
            Expanded(child: i + 1 < children.length ? children[i + 1] : const SizedBox()),
          ]),
        ),
      ));
    }
    return Column(children: rows);
  }
}

class QuickAction {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  const QuickAction(this.label, this.icon, this.onTap);
}

class QuickActions extends StatelessWidget {
  final List<QuickAction> actions;
  const QuickActions(this.actions, {super.key});
  @override
  Widget build(BuildContext context) => Wrap(
        spacing: 10,
        runSpacing: 10,
        children: actions
            .map((a) => SizedBox(
                  width: (MediaQuery.of(context).size.width - AppSpace.pageH * 2 - 20) / 3,
                  child: AppCard(
                    onTap: a.onTap,
                    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
                    child: Column(children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(color: AppColors.softIndigo, borderRadius: BorderRadius.circular(14)),
                        child: Icon(a.icon, size: 20, color: AppColors.navy),
                      ),
                      const SizedBox(height: 8),
                      Text(a.label, style: AppText.captionMedium.copyWith(color: AppColors.navy), textAlign: TextAlign.center, maxLines: 2),
                    ]),
                  ),
                ))
            .toList(),
      );
}

/// Chip filter yang menampilkan nilai terpilih.
class FilterChipButton extends StatelessWidget {
  final String label;
  final String? value;
  final VoidCallback onTap;
  final VoidCallback? onClear;
  const FilterChipButton(this.label, this.value, this.onTap, {super.key, this.onClear});
  @override
  Widget build(BuildContext context) {
    final on = value != null;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Material(
        color: on ? AppColors.primaryLight : Colors.white,
        shape: StadiumBorder(side: BorderSide(color: on ? AppColors.primary : AppColors.border)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text(on ? value! : label, style: AppText.captionMedium.copyWith(color: on ? AppColors.primaryDark : AppColors.textSecondary)),
              const SizedBox(width: 4),
              if (on && onClear != null)
                GestureDetector(onTap: onClear, child: const Icon(Icons.close, size: 14, color: AppColors.primaryDark))
              else
                Icon(Icons.keyboard_arrow_down, size: 16, color: on ? AppColors.primaryDark : AppColors.textMuted),
            ]),
          ),
        ),
      ),
    );
  }
}

class SearchBarField extends StatefulWidget {
  final String hint;
  final ValueChanged<String> onChanged;
  const SearchBarField({super.key, required this.hint, required this.onChanged});
  @override
  State<SearchBarField> createState() => _SearchBarFieldState();
}

class _SearchBarFieldState extends State<SearchBarField> {
  final _c = TextEditingController();
  DateTime _last = DateTime.now();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _changed(String v) {
    final stamp = _last = DateTime.now();
    Future.delayed(const Duration(milliseconds: 400), () {
      if (stamp == _last && mounted) widget.onChanged(v.trim());
    });
    setState(() {});
  }

  @override
  Widget build(BuildContext context) => TextField(
        controller: _c,
        onChanged: _changed,
        style: AppText.body,
        decoration: InputDecoration(
          hintText: widget.hint,
          hintStyle: AppText.body.copyWith(color: AppColors.textMuted),
          prefixIcon: const Icon(Icons.search, color: AppColors.textMuted),
          suffixIcon: _c.text.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Hapus pencarian',
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: () {
                    _c.clear();
                    _changed('');
                  }),
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.input), borderSide: const BorderSide(color: AppColors.border)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.input), borderSide: const BorderSide(color: AppColors.border)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.input), borderSide: const BorderSide(color: AppColors.primary, width: 1.5)),
        ),
      );
}


// ======================= Komponen profesional =======================

class SettingsTile {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;
  final bool danger;
  const SettingsTile(this.icon, this.title, {this.subtitle, this.onTap, this.trailing, this.danger = false});
}

/// Grup daftar pengaturan: judul kecil + kartu berisi baris ikon/judul/chevron.
class SettingsGroup extends StatelessWidget {
  final String? title;
  final List<SettingsTile> items;
  const SettingsGroup({super.key, this.title, required this.items});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (title != null)
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 8),
              child: Text(title!.toUpperCase(), style: AppText.captionMedium.copyWith(letterSpacing: 0.6, color: AppColors.textMuted)),
            ),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(children: [
              for (var i = 0; i < items.length; i++) ...[
                _row(items[i]),
                if (i < items.length - 1) const Divider(height: 1, indent: 62, color: AppColors.border),
              ],
            ]),
          ),
        ]),
      );

  Widget _row(SettingsTile t) {
    final fg = t.danger ? AppColors.danger : AppColors.navy;
    return InkWell(
      onTap: t.onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(color: t.danger ? AppColors.dangerLight : AppColors.softIndigo, borderRadius: BorderRadius.circular(12)),
            child: Icon(t.icon, size: 20, color: fg),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t.title, style: AppText.bodyMedium.copyWith(color: t.danger ? AppColors.danger : AppColors.textPrimary)),
              if (t.subtitle != null) Text(t.subtitle!, style: AppText.caption),
            ]),
          ),
          t.trailing ?? (t.onTap != null && !t.danger ? const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted) : const SizedBox.shrink()),
        ]),
      ),
    );
  }
}

/// Kartu section untuk form: judul + isian di dalam satu kartu.
class FormSection extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<Widget> children;
  const FormSection({super.key, required this.title, this.subtitle, required this.children});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: AppCard(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: AppText.h3.copyWith(fontSize: 16)),
            if (subtitle != null) Padding(padding: const EdgeInsets.only(top: 2), child: Text(subtitle!, style: AppText.caption)),
            const SizedBox(height: 16),
            ...children,
          ]),
        ),
      );
}

/// Bar aksi menempel di bawah (tombol Simpan/Kirim selalu terlihat).
class StickyActionBar extends StatelessWidget {
  final List<Widget> children;
  const StickyActionBar({super.key, required this.children});

  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: AppColors.border))),
        padding: const EdgeInsets.fromLTRB(AppSpace.pageH, 12, AppSpace.pageH, 12),
        child: SafeArea(
          top: false,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) const SizedBox(height: 10),
              children[i],
            ],
          ]),
        ),
      );
}

/// Stepper horizontal untuk progres status (tugas, pengajuan).
class StatusStepper extends StatelessWidget {
  final List<String> steps;
  final int current;
  final bool failed;
  const StatusStepper({super.key, required this.steps, required this.current, this.failed = false});

  @override
  Widget build(BuildContext context) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (var i = 0; i < steps.length; i++) Expanded(child: _step(i)),
      ]);

  Widget _step(int i) {
    final done = i < current;
    final isCur = i == current;
    final bad = isCur && failed;
    final lineLeft = i == 0 ? Colors.transparent : (i <= current ? AppColors.navy : AppColors.border);
    final lineRight = i == steps.length - 1 ? Colors.transparent : (i < current ? AppColors.navy : AppColors.border);
    Widget dot;
    if (done) {
      dot = Container(width: 24, height: 24, decoration: const BoxDecoration(color: AppColors.navy, shape: BoxShape.circle), child: const Icon(Icons.check_rounded, size: 15, color: Colors.white));
    } else if (isCur) {
      final c = bad ? AppColors.danger : AppColors.primary;
      dot = Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: c, width: 2.5)),
        child: bad ? Icon(Icons.close_rounded, size: 14, color: c) : Center(child: Container(width: 8, height: 8, decoration: BoxDecoration(color: c, shape: BoxShape.circle))),
      );
    } else {
      dot = Container(width: 24, height: 24, decoration: const BoxDecoration(color: AppColors.neutralLight, shape: BoxShape.circle));
    }
    return Column(children: [
      Row(children: [
        Expanded(child: Container(height: 2, color: lineLeft)),
        dot,
        Expanded(child: Container(height: 2, color: lineRight)),
      ]),
      const SizedBox(height: 6),
      Text(steps[i], textAlign: TextAlign.center, style: AppText.caption.copyWith(color: isCur ? (bad ? AppColors.danger : AppColors.navy) : AppColors.textMuted, fontWeight: isCur ? FontWeight.w600 : FontWeight.w400, fontSize: 11)),
    ]);
  }
}

/// Chip info kecil (ikon + teks) untuk header detail.
class InfoChip extends StatelessWidget {
  final IconData icon;
  final String text;
  const InfoChip(this.icon, this.text, {super.key});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(color: AppColors.neutralLight, borderRadius: BorderRadius.circular(99)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 14, color: AppColors.textSecondary),
          const SizedBox(width: 6),
          Flexible(child: Text(text, style: AppText.captionMedium.copyWith(color: AppColors.navy), overflow: TextOverflow.ellipsis)),
        ]),
      );
}

/// Kartu statistik mini.
class MiniStat extends StatelessWidget {
  final IconData icon;
  final String label, value;
  const MiniStat(this.icon, this.label, this.value, {super.key});
  @override
  Widget build(BuildContext context) => AppCard(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, size: 20, color: AppColors.primary),
          const SizedBox(height: 10),
          Text(label, style: AppText.caption),
          const SizedBox(height: 2),
          Text(value.isEmpty ? '-' : value, style: AppText.bodySemi, maxLines: 2, overflow: TextOverflow.ellipsis),
        ]),
      );
}
