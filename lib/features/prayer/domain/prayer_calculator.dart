import 'dart:math' as math;

/// Offline prayer-time and qibla maths (no network, no location plugin).
///
/// Angles follow the Egyptian General Authority of Survey (Fajr 19.5°,
/// Isha 17.5°), which is what Egyptian prayer tables use. Asr uses the
/// majority (Shafi'i) shadow factor of 1.
class PrayerTimes {
  final DateTime fajr;
  final DateTime sunrise;
  final DateTime dhuhr;
  final DateTime asr;
  final DateTime maghrib;
  final DateTime isha;

  const PrayerTimes({
    required this.fajr,
    required this.sunrise,
    required this.dhuhr,
    required this.asr,
    required this.maghrib,
    required this.isha,
  });

  List<({String name, DateTime time})> get ordered => [
        (name: 'الفجر', time: fajr),
        (name: 'الشروق', time: sunrise),
        (name: 'الظهر', time: dhuhr),
        (name: 'العصر', time: asr),
        (name: 'المغرب', time: maghrib),
        (name: 'العشاء', time: isha),
      ];

  ({String name, DateTime time}) nextAfter(DateTime now) {
    for (final entry in ordered) {
      if (entry.time.isAfter(now)) return entry;
    }
    return (name: 'الفجر', time: fajr.add(const Duration(days: 1)));
  }
}

class PrayerCalculator {
  static double _fixAngle(double a) {
    a = a - 360.0 * (a / 360.0).floorToDouble();
    return a < 0 ? a + 360.0 : a;
  }

  static double _fixHour(double a) {
    a = a - 24.0 * (a / 24.0).floorToDouble();
    return a < 0 ? a + 24.0 : a;
  }

  static double _rad(double deg) => deg * math.pi / 180.0;
  static double _deg(double rad) => rad * 180.0 / math.pi;

  static double _julianDay(DateTime date) {
    var year = date.year;
    var month = date.month;
    final day = date.day;
    if (month <= 2) {
      year -= 1;
      month += 12;
    }
    final a = (year / 100).floorToDouble();
    final b = 2 - a + (a / 4).floorToDouble();
    return (365.25 * (year + 4716)).floorToDouble() +
        (30.6001 * (month + 1)).floorToDouble() +
        day +
        b -
        1524.5;
  }

  /// [tzOffsetHours] is the local UTC offset in hours (Egypt: 2).
  static PrayerTimes compute({
    required DateTime date,
    required double latitude,
    required double longitude,
    required double tzOffsetHours,
    double fajrAngle = 19.5,
    double ishaAngle = 17.5,
  }) {
    final jd = _julianDay(DateTime(date.year, date.month, date.day));
    final d = jd - 2451545.0;

    final g = _fixAngle(357.529 + 0.98560028 * d);
    final q = _fixAngle(280.459 + 0.98564736 * d);
    final l = _fixAngle(q + 1.915 * math.sin(_rad(g)) + 0.020 * math.sin(_rad(2 * g)));
    final e = 23.439 - 0.00000036 * d;

    final ra = _fixHour(_deg(math.atan2(math.cos(_rad(e)) * math.sin(_rad(l)), math.cos(_rad(l)))) / 15.0);
    final eqt = q / 15.0 - ra;
    final decl = _deg(math.asin(math.sin(_rad(e)) * math.sin(_rad(l))));

    final dhuhr = _fixHour(12.0 + tzOffsetHours - longitude / 15.0 - eqt);

    double hourAngle(double angle) {
      final cosH = (-math.sin(_rad(angle)) - math.sin(_rad(decl)) * math.sin(_rad(latitude))) /
          (math.cos(_rad(decl)) * math.cos(_rad(latitude)));
      if (cosH.isNaN || cosH > 1 || cosH < -1) return double.nan;
      return _deg(math.acos(cosH)) / 15.0;
    }

    double asrHourAngle(double shadow) {
      final angle = _deg(math.atan(1.0 / (shadow + math.tan(_rad((latitude - decl).abs())))));
      // The Asr altitude is the shadow angle itself; hourAngle() takes the
      // sun's angle below the horizon, so pass it negated.
      return hourAngle(-angle);
    }

    final fajrH = hourAngle(fajrAngle);
    final riseH = hourAngle(0.833);
    final asrH = asrHourAngle(1.0);
    final ishaH = hourAngle(ishaAngle);

    DateTime at(double hours) {
      if (hours.isNaN) {
        // High-latitude fallback: approximate from dhuhr.
        hours = dhuhr;
      }
      final base = DateTime(date.year, date.month, date.day);
      return base.add(Duration(minutes: (hours * 60).round()));
    }

    return PrayerTimes(
      fajr: at(dhuhr - fajrH),
      sunrise: at(dhuhr - riseH),
      dhuhr: at(dhuhr),
      asr: at(dhuhr + asrH),
      maghrib: at(dhuhr + riseH),
      isha: at(dhuhr + ishaH),
    );
  }

  /// Bearing to the Kaaba in degrees from true north.
  static double qiblaBearing(double latitude, double longitude) {
    const kaabaLat = 21.4224779;
    const kaabaLng = 39.8251832;
    final dLng = _rad(kaabaLng - longitude);
    final lat1 = _rad(latitude);
    final lat2 = _rad(kaabaLat);
    final y = math.sin(dLng);
    final x = math.cos(lat1) * math.tan(lat2) - math.sin(lat1) * math.cos(dLng);
    final bearing = _deg(math.atan2(y, x));
    return (bearing + 360.0) % 360.0;
  }
}

class PrayerCity {
  final String name;
  final double latitude;
  final double longitude;
  final double tzOffsetHours;

  const PrayerCity(this.name, this.latitude, this.longitude, this.tzOffsetHours);
}

const List<PrayerCity> kPrayerCities = [
  PrayerCity('القاهرة', 30.0444, 31.2357, 2),
  PrayerCity('الجيزة', 30.0131, 31.2089, 2),
  PrayerCity('الإسكندرية', 31.2001, 29.9187, 2),
  PrayerCity('المنصورة', 31.0409, 31.3785, 2),
  PrayerCity('طنطا', 30.7865, 31.0004, 2),
  PrayerCity('أسيوط', 27.1809, 31.1837, 2),
  PrayerCity('أسوان', 24.0889, 32.8998, 2),
  PrayerCity('بورسعيد', 31.2653, 32.3019, 2),
  PrayerCity('مكة المكرمة', 21.4225, 39.8262, 3),
  PrayerCity('المدينة المنورة', 24.4686, 39.6142, 3),
  PrayerCity('الرياض', 24.7136, 46.6753, 3),
  PrayerCity('دبي', 25.2048, 55.2708, 4),
  PrayerCity('الدوحة', 25.2854, 51.5310, 3),
  PrayerCity('الكويت', 29.3759, 47.9774, 3),
  PrayerCity('عمّان', 31.9539, 35.9106, 3),
  PrayerCity('بيروت', 33.8938, 35.5018, 2),
  PrayerCity('بغداد', 33.3152, 44.3661, 3),
  PrayerCity('الخرطوم', 15.5007, 32.5599, 2),
  PrayerCity('تونس', 36.8065, 10.1815, 1),
  PrayerCity('الجزائر', 36.7538, 3.0588, 1),
  PrayerCity('الرباط', 34.0209, -6.8416, 1),
  PrayerCity('إستانبول', 41.0082, 28.9784, 3),
  PrayerCity('لندن', 51.5074, -0.1278, 0),
  PrayerCity('نيويورك', 40.7128, -74.0060, -5),
  PrayerCity('تورونتو', 43.6532, -79.3832, -5),
];
