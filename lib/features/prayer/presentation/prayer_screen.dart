import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/theme/app_theme.dart';
import '../../mushaf/domain/mushaf_models.dart' show toArabicDigits;
import '../data/adhan_scheduler.dart';
import '../domain/prayer_calculator.dart';

/// Prayer times for the chosen city plus the qibla direction. Everything is
/// computed on the device, so the screen works with no network.
class PrayerScreen extends StatefulWidget {
  const PrayerScreen({super.key});

  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> {
  static const _prefsKey = 'prayer_city';
  static const _adhanKey = 'adhan_enabled';

  final AdhanScheduler _adhan = createAdhanScheduler();
  bool _adhanOn = false;

  PrayerCity _city = kPrayerCities.first;
  PrayerTimes _times = PrayerCalculator.compute(
    date: DateTime.now(),
    latitude: kPrayerCities.first.latitude,
    longitude: kPrayerCities.first.longitude,
    tzOffsetHours: kPrayerCities.first.tzOffsetHours,
  );
  Timer? _ticker;
  Duration _remaining = Duration.zero;
  String _nextName = '';

  @override
  void initState() {
    super.initState();
    _loadCity();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _loadCity() async {
    final prefs = await SharedPreferences.getInstance();
    final name = prefs.getString(_prefsKey);
    final adhanOn = prefs.getBool(_adhanKey) ?? false;
    if (!mounted) return;
    setState(() => _adhanOn = adhanOn);
    if (name != null) {
      for (final city in kPrayerCities) {
        if (city.name == name) {
          setState(() {
            _city = city;
            _recompute();
          });
          return;
        }
      }
    }
    setState(_recompute);
  }

  void _recompute() {
    _times = PrayerCalculator.compute(
      date: DateTime.now(),
      latitude: _city.latitude,
      longitude: _city.longitude,
      tzOffsetHours: _city.tzOffsetHours,
    );
    _tick();
    if (_adhanOn) _scheduleAdhan();
  }

  Future<void> _scheduleAdhan() async {
    await _adhan.schedule(
      prayers: [
        for (final entry in _times.ordered)
          if (entry.name != 'الشروق') (name: entry.name, time: entry.time),
      ],
      city: _city.name,
    );
  }

  Future<void> _toggleAdhan(bool value) async {
    if (value) {
      final agreed = await _explainAdhan();
      if (!agreed) return;
    }
    setState(() => _adhanOn = value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_adhanKey, value);
    if (value) {
      await _adhan.ensurePermission();
      await _scheduleAdhan();
    } else {
      await _adhan.cancel();
    }
  }

  /// Says what the switch will ask for before the system dialog appears.
  Future<bool> _explainAdhan() async {
    final agreed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('تنبيه الأذان', style: TextStyle(fontFamily: 'Amiri')),
          content: const Text(
            'سيطلب الهاتف السماح بالإشعارات، ثم السماح بالمنبهات الدقيقة حتى يصل التنبيه في وقته. '
            'التنبيه يعمل بصوت المنبه، أي يصل حتى لو كان الهاتف صامتًا.',
            style: TextStyle(fontFamily: 'Amiri', fontSize: 15, height: 1.6),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('لاحقًا'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('متابعة'),
            ),
          ],
        ),
      ),
    );
    return agreed ?? false;
  }

  Future<void> _testAdhan() async {
    await _adhan.ensurePermission();
    await _adhan.showTest();
  }

  void _tick() {
    final now = DateTime.now();
    final next = _times.nextAfter(now);
    final left = next.time.difference(now);
    if (!mounted) return;
    setState(() {
      _nextName = next.name;
      _remaining = left.isNegative ? Duration.zero : left;
    });
  }

  Future<void> _pickCity() async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final selected = await showModalBottomSheet<PrayerCity>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: Container(
          height: MediaQuery.of(sheetContext).size.height * 0.7,
          decoration: BoxDecoration(
            color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: ListView(
            children: [
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text('اختر المدينة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
              for (final city in kPrayerCities)
                ListTile(
                  title: Text(city.name, style: const TextStyle(fontFamily: 'Amiri', fontSize: 17)),
                  trailing: city.name == _city.name ? const Icon(Icons.check_rounded) : null,
                  onTap: () => Navigator.pop(sheetContext, city),
                ),
            ],
          ),
        ),
      ),
    );
    if (selected == null) return;
    setState(() {
      _city = selected;
      _recompute();
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, selected.name);
  }

  String _clock(DateTime time) {
    final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
    final minute = time.minute.toString().padLeft(2, '0');
    final suffix = time.hour < 12 ? 'ص' : 'م';
    // The clock is wrapped in an explicit left-to-right isolate so bidi cannot
    // reorder the digit runs inside the surrounding Arabic sentence.
    return '\u2066${toArabicDigits(hour)}:${toArabicDigits(minute)}\u2069 $suffix';
  }

  String _num(int value) => '\u2066${toArabicDigits(value)}\u2069';

  String _countdown() {
    final h = _remaining.inHours;
    final m = _remaining.inMinutes % 60;
    final s = _remaining.inSeconds % 60;
    if (h > 0) return 'بعد ${_num(h)} س ${_num(m)} د';
    if (m > 0) return 'بعد ${_num(m)} د ${_num(s)} ث';
    return 'بعد ${_num(s)} ث';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppTheme.brightGold : AppTheme.forestGreen;
    final bearing = PrayerCalculator.qiblaBearing(_city.latitude, _city.longitude);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('مواقيت الصلاة', style: TextStyle(fontFamily: 'Amiri', fontWeight: FontWeight.bold)),
          actions: [
            TextButton.icon(
              onPressed: _pickCity,
              icon: const Icon(Icons.location_city_rounded, size: 18),
              label: Text(_city.name, style: const TextStyle(fontFamily: 'Amiri')),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isDark
                      ? [const Color(0xFF0D382D), const Color(0xFF07261E)]
                      : [const Color(0xFF0D4A3A), const Color(0xFF135A47)],
                ),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                children: [
                  Text(
                    'الصلاة القادمة',
                    style: TextStyle(color: AppTheme.brightGold.withValues(alpha: 0.9), fontSize: 13),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _nextName,
                    style: const TextStyle(
                      fontFamily: 'Amiri',
                      fontSize: 34,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _countdown(),
                    style: const TextStyle(color: Color(0xFFF1E7CE), fontSize: 15),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Column(
                children: [
                  for (final entry in _times.ordered)
                    ListTile(
                      dense: true,
                      title: Text(
                        entry.name,
                        style: TextStyle(
                          fontFamily: 'Amiri',
                          fontSize: 18,
                          fontWeight: entry.name == _nextName ? FontWeight.bold : FontWeight.normal,
                          color: entry.name == _nextName ? accent : null,
                        ),
                      ),
                      trailing: Text(
                        _clock(entry.time),
                        style: TextStyle(
                          fontFamily: 'Amiri',
                          fontSize: 17,
                          fontWeight: entry.name == _nextName ? FontWeight.bold : FontWeight.normal,
                          color: entry.name == _nextName ? accent : null,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Column(
                children: [
                  SwitchListTile(
                    value: _adhanOn,
                    onChanged: _adhan.isSupported ? _toggleAdhan : null,
                    secondary: const Icon(Icons.notifications_active_outlined),
                    title: const Text(
                      'تنبيه الأذان',
                      style: TextStyle(fontFamily: 'Amiri', fontSize: 17),
                    ),
                    subtitle: Text(
                      _adhan.isSupported
                          ? 'إشعار عند دخول وقت كل صلاة'
                          : 'متاح في تطبيق الهاتف فقط',
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                  if (_adhanOn)
                    ListTile(
                      dense: true,
                      leading: const Icon(Icons.play_circle_outline),
                      title: const Text(
                        'تجربة التنبيه الآن',
                        style: TextStyle(fontFamily: 'Amiri', fontSize: 15),
                      ),
                      onTap: _testAdhan,
                    ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'اتجاه القبلة',
              style: TextStyle(fontFamily: 'Amiri', fontSize: 19, fontWeight: FontWeight.bold, color: accent),
            ),
            const SizedBox(height: 10),
            Center(
              child: SizedBox(
                width: 220,
                height: 220,
                child: CustomPaint(
                  painter: _CompassPainter(
                    bearing: bearing,
                    isDark: isDark,
                    accent: accent,
                  ),
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.mosque_rounded, size: 34, color: accent),
                        const SizedBox(height: 4),
                        Text(
                          '${toArabicDigits(bearing.round())}°',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: accent),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'من الشمال',
                          style: TextStyle(
                            fontSize: 11,
                            color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'الاتجاه محسوب من إحداثيات ${_city.name}. البوصلة الحيّة (مؤشر يتجه مع حركة الهاتف) محتاجة قراءة حساس الهاتف، ودي الخطوة الجاية.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                height: 1.7,
                color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CompassPainter extends CustomPainter {
  final double bearing;
  final bool isDark;
  final Color accent;

  _CompassPainter({required this.bearing, required this.isDark, required this.accent});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 6;

    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = accent.withValues(alpha: 0.5);
    canvas.drawCircle(center, radius, ring);

    final tick = Paint()
      ..strokeWidth = 1.4
      ..color = accent.withValues(alpha: 0.55);
    for (var i = 0; i < 36; i++) {
      final angle = i * 10 * math.pi / 180;
      final outer = center + Offset(math.sin(angle), -math.cos(angle)) * radius;
      final inner = center +
          Offset(math.sin(angle), -math.cos(angle)) * (radius - (i % 9 == 0 ? 14 : 7));
      canvas.drawLine(inner, outer, tick);
    }

    // Kaaba direction needle.
    final needleAngle = bearing * math.pi / 180;
    final tip = center + Offset(math.sin(needleAngle), -math.cos(needleAngle)) * (radius - 26);
    final needle = Paint()
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFFC9A24D);
    canvas.drawLine(center, tip, needle);
    canvas.drawCircle(tip, 7, Paint()..color = const Color(0xFFC9A24D));

    // North marker.
    final north = center + Offset(0, -(radius - 12));
    final northPaint = Paint()..color = accent;
    canvas.drawCircle(north, 3.5, northPaint);

    final label = TextPainter(
      text: TextSpan(
        text: 'ش',
        style: TextStyle(
          fontSize: 12,
          color: accent,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.rtl,
    )..layout();
    label.paint(canvas, center + Offset(-label.width / 2, -(radius - 4)));
  }

  @override
  bool shouldRepaint(covariant _CompassPainter oldDelegate) =>
      oldDelegate.bearing != bearing || oldDelegate.accent != accent;
}
