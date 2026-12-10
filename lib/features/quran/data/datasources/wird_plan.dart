import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// A day-only date, so streak and rollover comparisons ignore the clock time.
DateTime dateOnly(DateTime value) => DateTime(value.year, value.month, value.day);

/// A wird / khatma plan: how many pages a day, where the reader started, and
/// how far they have actually got.
///
/// The plan follows real reading: the mushaf reports the page it lands on and
/// [WirdPlanStorage.recordPage] moves the plan forward. Nothing is typed in by
/// hand except the daily target, and the day rolls over on its own.
class WirdPlan {
  static const int mushafPages = 604;

  final int pagesPerDay;
  final int startPage;
  final int furthestPage;
  final int dayStartPage;
  final int streakDays;
  final DateTime startedOn;
  final DateTime lastReadDay;

  const WirdPlan({
    required this.pagesPerDay,
    required this.startPage,
    required this.furthestPage,
    required this.dayStartPage,
    required this.streakDays,
    required this.startedOn,
    required this.lastReadDay,
  });

  factory WirdPlan.initial({int pagesPerDay = 4, int startPage = 1, DateTime? now}) {
    final today = dateOnly(now ?? DateTime.now());
    return WirdPlan(
      pagesPerDay: pagesPerDay,
      startPage: startPage.clamp(1, mushafPages),
      furthestPage: startPage.clamp(1, mushafPages) - 1,
      dayStartPage: startPage.clamp(1, mushafPages) - 1,
      streakDays: 0,
      startedOn: today,
      lastReadDay: today,
    );
  }

  int get totalPages => mushafPages - startPage + 1;

  int get pagesRead => (furthestPage - startPage + 1).clamp(0, totalPages).toInt();

  int get pagesToday => (furthestPage - dayStartPage).clamp(0, totalPages).toInt();

  int get remainingPages => (totalPages - pagesRead).clamp(0, totalPages).toInt();

  int get pagesLeftToday => (pagesPerDay - pagesToday).clamp(0, pagesPerDay).toInt();

  bool get metToday => pagesToday >= pagesPerDay;

  int get daysToFinish =>
      pagesPerDay <= 0 ? 0 : (remainingPages / pagesPerDay).ceil();

  /// Midnight on the day the khatma would finish at the current pace. Built
  /// from calendar fields rather than a Duration so a daylight-saving change
  /// cannot shift it off midnight.
  DateTime finishDate(DateTime now) =>
      DateTime(now.year, now.month, now.day + daysToFinish);

  double get progress => totalPages == 0 ? 0 : pagesRead / totalPages;

  WirdPlan copyWith({
    int? pagesPerDay,
    int? startPage,
    int? furthestPage,
    int? dayStartPage,
    int? streakDays,
    DateTime? startedOn,
    DateTime? lastReadDay,
  }) {
    return WirdPlan(
      pagesPerDay: pagesPerDay ?? this.pagesPerDay,
      startPage: startPage ?? this.startPage,
      furthestPage: furthestPage ?? this.furthestPage,
      dayStartPage: dayStartPage ?? this.dayStartPage,
      streakDays: streakDays ?? this.streakDays,
      startedOn: startedOn ?? this.startedOn,
      lastReadDay: lastReadDay ?? this.lastReadDay,
    );
  }

  Map<String, dynamic> toJson() => {
        'pagesPerDay': pagesPerDay,
        'startPage': startPage,
        'furthestPage': furthestPage,
        'dayStartPage': dayStartPage,
        'streakDays': streakDays,
        'startedOn': startedOn.toIso8601String(),
        'lastReadDay': lastReadDay.toIso8601String(),
      };

  factory WirdPlan.fromJson(Map<String, dynamic> json) {
    return WirdPlan(
      pagesPerDay: (json['pagesPerDay'] as num?)?.toInt() ?? 4,
      startPage: (json['startPage'] as num?)?.toInt() ?? 1,
      furthestPage: (json['furthestPage'] as num?)?.toInt() ?? 0,
      dayStartPage: (json['dayStartPage'] as num?)?.toInt() ?? 0,
      streakDays: (json['streakDays'] as num?)?.toInt() ?? 0,
      startedOn: DateTime.tryParse(json['startedOn'] as String? ?? '') ??
          dateOnly(DateTime.now()),
      lastReadDay: DateTime.tryParse(json['lastReadDay'] as String? ?? '') ??
          dateOnly(DateTime.now()),
    );
  }
}

/// Reads and writes the plan in shared preferences. Every method is safe to
/// call when nothing is stored yet.
class WirdPlanStorage {
  static const String key = 'wird_plan_v1';

  static Future<WirdPlan> loadOrCreate({DateTime? now}) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) return WirdPlan.initial(now: now);
    try {
      return WirdPlan.fromJson(json.decode(raw) as Map<String, dynamic>);
    } catch (_) {
      return WirdPlan.initial(now: now);
    }
  }

  static Future<void> save(WirdPlan plan) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, json.encode(plan.toJson()));
  }

  /// Starts a fresh plan from [startPage].
  static Future<WirdPlan> startPlan({
    required int pagesPerDay,
    required int startPage,
    DateTime? now,
  }) async {
    final plan = WirdPlan.initial(
      pagesPerDay: pagesPerDay.clamp(1, WirdPlan.mushafPages),
      startPage: startPage,
      now: now,
    );
    await save(plan);
    return plan;
  }

  /// Moves the plan to [page]. Rolls the day over first when the stored plan
  /// was last touched on an earlier day, which is where the streak is decided.
  static Future<WirdPlan> recordPage(int page, {DateTime? now}) async {
    final today = dateOnly(now ?? DateTime.now());
    var plan = await loadOrCreate(now: today);

    if (plan.lastReadDay != today) {
      final metTarget = plan.metToday;
      plan = plan.copyWith(
        dayStartPage: plan.furthestPage,
        streakDays: metTarget ? plan.streakDays + 1 : 0,
        lastReadDay: today,
      );
    }

    if (page > plan.furthestPage) {
      plan = plan.copyWith(furthestPage: page.clamp(1, WirdPlan.mushafPages));
    }
    await save(plan);
    return plan;
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(key);
  }
}
