import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';

/// Grid bulanan sederhana dengan penanda jumlah jadwal per hari.
class MonthGrid extends StatelessWidget {
  final DateTime month, selected;
  final Map<String, int> counts; // yyyy-MM-dd -> jumlah
  final ValueChanged<DateTime> onSelect;
  const MonthGrid({super.key, required this.month, required this.selected, required this.counts, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final first = DateTime(month.year, month.month, 1);
    final days = DateUtils.getDaysInMonth(month.year, month.month);
    final offset = first.weekday - 1;
    final rows = ((offset + days) / 7).ceil();
    const heads = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
    return Column(children: [
      Row(children: heads.map((h) => Expanded(child: Center(child: Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(h, style: AppText.captionMedium))))).toList()),
      for (var r = 0; r < rows; r++)
        Row(children: [
          for (var c = 0; c < 7; c++) Expanded(child: _cell(r * 7 + c - offset + 1, days)),
        ]),
    ]);
  }

  Widget _cell(int day, int days) {
    if (day < 1 || day > days) return const SizedBox(height: 48);
    final d = DateTime(month.year, month.month, day);
    final sel = DateUtils.isSameDay(d, selected);
    final today = DateUtils.isSameDay(d, DateTime.now());
    final n = counts[Fmt.iso(d)] ?? 0;
    return GestureDetector(
      onTap: () => onSelect(d),
      behavior: HitTestBehavior.opaque,
      child: Container(
        height: 48,
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: sel ? AppColors.navy : (today ? AppColors.softIndigo : Colors.transparent),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text('$day', style: AppText.bodyMedium.copyWith(color: sel ? Colors.white : AppColors.textPrimary)),
          const SizedBox(height: 3),
          if (n > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(color: sel ? Colors.white24 : AppColors.primaryLight, borderRadius: BorderRadius.circular(8)),
              child: Text('$n', style: AppText.muted.copyWith(fontSize: 10, color: sel ? Colors.white : AppColors.primaryDark, fontWeight: FontWeight.w600)),
            )
          else
            const SizedBox(height: 14),
        ]),
      ),
    );
  }
}

/// Strip 7 hari untuk tampilan Week.
class WeekStrip extends StatelessWidget {
  final DateTime anchor;
  final Map<String, int> counts;
  final ValueChanged<DateTime> onSelect;
  const WeekStrip({super.key, required this.anchor, required this.counts, required this.onSelect});

  static DateTime monday(DateTime d) => DateUtils.dateOnly(d).subtract(Duration(days: d.weekday - 1));

  @override
  Widget build(BuildContext context) {
    final start = monday(anchor);
    return Row(
      children: List.generate(7, (i) {
        final d = start.add(Duration(days: i));
        final sel = DateUtils.isSameDay(d, anchor);
        final n = counts[Fmt.iso(d)] ?? 0;
        return Expanded(
          child: GestureDetector(
            onTap: () => onSelect(d),
            behavior: HitTestBehavior.opaque,
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 2),
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: sel ? AppColors.navy : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: sel ? AppColors.navy : AppColors.border),
              ),
              child: Column(children: [
                Text(Fmt.dayShort(d), style: AppText.caption.copyWith(color: sel ? Colors.white70 : AppColors.textSecondary)),
                const SizedBox(height: 4),
                Text('${d.day}', style: AppText.bodySemi.copyWith(color: sel ? Colors.white : AppColors.textPrimary)),
                const SizedBox(height: 6),
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: n == 0 ? Colors.transparent : (sel ? Colors.white : AppColors.primary),
                  ),
                ),
              ]),
            ),
          ),
        );
      }),
    );
  }
}
