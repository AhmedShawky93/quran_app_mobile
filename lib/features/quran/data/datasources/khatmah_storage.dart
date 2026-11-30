import 'package:shared_preferences/shared_preferences.dart';

class KhatmahData {
  final int completedPagesToday;
  final int targetPagesToday;
  final int currentJuz;
  final int totalJuz;
  final int streakDays;
  final bool reminderEnabled;

  const KhatmahData({
    this.completedPagesToday = 0,
    this.targetPagesToday = 10,
    this.currentJuz = 0,
    this.totalJuz = 30,
    this.streakDays = 0,
    this.reminderEnabled = true,
  });

  double get progress => totalJuz > 0 ? (currentJuz / totalJuz).clamp(0.0, 1.0) : 0.0;
  int get progressPercent => (progress * 100).toInt();

  KhatmahData copyWith({
    int? completedPagesToday,
    int? targetPagesToday,
    int? currentJuz,
    int? totalJuz,
    int? streakDays,
    bool? reminderEnabled,
  }) {
    return KhatmahData(
      completedPagesToday: completedPagesToday ?? this.completedPagesToday,
      targetPagesToday: targetPagesToday ?? this.targetPagesToday,
      currentJuz: currentJuz ?? this.currentJuz,
      totalJuz: totalJuz ?? this.totalJuz,
      streakDays: streakDays ?? this.streakDays,
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
    );
  }
}

class KhatmahStorage {
  static const String _keyPagesToday = 'khatmah_completed_pages_today';
  static const String _keyTargetPages = 'khatmah_target_pages_today';
  static const String _keyCurrentJuz = 'khatmah_current_juz';
  static const String _keyStreakDays = 'khatmah_streak_days';
  static const String _keyReminder = 'khatmah_reminder_enabled';

  static Future<KhatmahData> load() async {
    final prefs = await SharedPreferences.getInstance();
    return KhatmahData(
      completedPagesToday: prefs.getInt(_keyPagesToday) ?? 0,
      targetPagesToday: prefs.getInt(_keyTargetPages) ?? 10,
      currentJuz: prefs.getInt(_keyCurrentJuz) ?? 0,
      totalJuz: 30,
      streakDays: prefs.getInt(_keyStreakDays) ?? 0,
      reminderEnabled: prefs.getBool(_keyReminder) ?? true,
    );
  }

  static Future<void> save(KhatmahData data) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyPagesToday, data.completedPagesToday);
    await prefs.setInt(_keyTargetPages, data.targetPagesToday);
    await prefs.setInt(_keyCurrentJuz, data.currentJuz);
    await prefs.setInt(_keyStreakDays, data.streakDays);
    await prefs.setBool(_keyReminder, data.reminderEnabled);
  }

  static Future<void> resetAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyPagesToday, 0);
    await prefs.setInt(_keyCurrentJuz, 0);
    await prefs.setInt(_keyStreakDays, 0);
  }
}
