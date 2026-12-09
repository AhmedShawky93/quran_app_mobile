import 'package:shared_preferences/shared_preferences.dart';

import '../domain/prayer_calculator.dart';
import 'adhan_scheduler.dart';

/// How many days ahead notifications are queued. Seven days is 35 alarms,
/// well under Android's per-app alarm limit, and the list is rebuilt every
/// time the app starts or the device reboots.
const int kAdhanHorizonDays = 7;

/// Builds the next [kAdhanHorizonDays] days of prayers for [city] and hands
/// them to [scheduler]. Sunrise is not an adhan, so it is left out.
Future<void> rescheduleAdhan(
  AdhanScheduler scheduler,
  PrayerCity city, {
  bool askForExact = false,
}) async {
  final today = DateTime.now();
  final slots = <PrayerSlot>[];
  for (var offset = 0; offset < kAdhanHorizonDays; offset++) {
    final day = DateTime(today.year, today.month, today.day + offset);
    final times = PrayerCalculator.compute(
      date: day,
      latitude: city.latitude,
      longitude: city.longitude,
      tzOffsetHours: city.tzOffsetHours,
    );
    for (final entry in times.ordered) {
      if (entry.name == 'الشروق') continue;
      slots.add((name: entry.name, time: entry.time));
    }
  }
  await scheduler.schedule(prayers: slots, city: city.name, askForExact: askForExact);
}

/// Called once at app start: if the user turned the adhan on, refresh the
/// queued week so it never runs dry. Never throws.
Future<void> refreshAdhanOnStart() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    if (!(prefs.getBool('adhan_enabled') ?? false)) return;
    final name = prefs.getString('prayer_city');
    final city = kPrayerCities.firstWhere(
      (c) => c.name == name,
      orElse: () => kPrayerCities.first,
    );
    await rescheduleAdhan(createAdhanScheduler(), city);
  } catch (_) {}
}
