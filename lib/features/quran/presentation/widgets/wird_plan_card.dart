import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../data/datasources/wird_plan.dart';

String _ar(Object value) {
  const digits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
  return value
      .toString()
      .split('')
      .map((c) => int.tryParse(c) == null ? c : digits[int.parse(c)])
      .join();
}

/// Today's wird at a glance: pages read against the daily target, what is
/// left, when the khatma finishes, and the streak. The numbers come from the
/// pages actually read, so the card needs no bookkeeping from the reader.
class WirdPlanCard extends StatefulWidget {
  const WirdPlanCard({super.key});

  @override
  State<WirdPlanCard> createState() => _WirdPlanCardState();
}

class _WirdPlanCardState extends State<WirdPlanCard> {
  WirdPlan? _plan;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final plan = await WirdPlanStorage.loadOrCreate();
    if (mounted) setState(() => _plan = plan);
  }

  Future<void> _startNewPlan() async {
    final plan = _plan;
    final chosen = await showDialog<int>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('خطة الختمة'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Align(
                alignment: Alignment.centerRight,
                child: Text('كم صفحة في اليوم؟'),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: [
                  for (final pages in [1, 2, 4, 10, 20])
                    ChoiceChip(
                      label: Text('${_ar(pages)} صفحة'),
                      selected: false,
                      onSelected: (_) => Navigator.pop(ctx, pages),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  'ختمة كاملة في ثلاثين يومًا = ${_ar((WirdPlan.mushafPages / 30).ceil())} صفحات يوميًا',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إلغاء'),
            ),
          ],
        ),
      ),
    );
    if (chosen == null) return;
    final started = await WirdPlanStorage.startPlan(
      pagesPerDay: chosen,
      startPage: plan?.startPage ?? 1,
    );
    if (mounted) setState(() => _plan = started);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final plan = _plan;
    final gold = isDark ? AppTheme.brightGold : AppTheme.deepGold;
    final ink = isDark ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary;
    final muted = isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary;

    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: gold.withValues(alpha: 0.35)),
      ),
      child: plan == null
          ? const SizedBox(height: 64, child: Center(child: CircularProgressIndicator()))
          : Directionality(
              textDirection: TextDirection.rtl,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.today_rounded, size: 18, color: gold),
                      const SizedBox(width: 6),
                      Text(
                        'ورد اليوم',
                        style: TextStyle(
                          fontFamily: 'Amiri',
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: ink,
                        ),
                      ),
                      const Spacer(),
                      if (plan.streakDays > 0)
                        Text(
                          '${_ar(plan.streakDays)} يوم متتابع',
                          style: TextStyle(fontSize: 11, color: muted),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    plan.metToday
                        ? 'أتممت ورد اليوم (${_ar(plan.pagesToday)} من ${_ar(plan.pagesPerDay)})'
                        : '${_ar(plan.pagesToday)} من ${_ar(plan.pagesPerDay)} صفحة، باقي ${_ar(plan.pagesLeftToday)}',
                    style: TextStyle(
                      fontFamily: 'Amiri',
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: plan.metToday ? AppTheme.deepEmerald : ink,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: plan.pagesPerDay == 0
                          ? 0
                          : (plan.pagesToday / plan.pagesPerDay).clamp(0.0, 1.0),
                      minHeight: 7,
                      backgroundColor: gold.withValues(alpha: 0.15),
                      valueColor: AlwaysStoppedAnimation<Color>(gold),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'الختمة ${_ar((plan.progress * 100).toInt())}٪ · باقي ${_ar(plan.remainingPages)} صفحة · تنتهي ${_ar(plan.finishDate(DateTime.now()).year)}/${_ar(plan.finishDate(DateTime.now()).month)}/${_ar(plan.finishDate(DateTime.now()).day)}',
                          style: TextStyle(fontSize: 11, color: muted),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: _startNewPlan,
                        icon: const Icon(Icons.tune_rounded, size: 16),
                        label: const Text('تعديل الخطة', style: TextStyle(fontSize: 12)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
    );
  }
}
