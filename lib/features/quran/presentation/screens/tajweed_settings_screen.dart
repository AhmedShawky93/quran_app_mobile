import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/theme_cubit.dart';

class TajweedSettingsScreen extends StatefulWidget {
  const TajweedSettingsScreen({super.key});

  @override
  State<TajweedSettingsScreen> createState() => _TajweedSettingsScreenState();
}

class _TajweedSettingsScreenState extends State<TajweedSettingsScreen> {
  bool _tajweedEnabled = true;
  double _fontSize = 24.0;
  String _selectedFont = 'Amiri Quran';

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            'التجويد الملون والإعدادات',
            style: TextStyle(
              color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
              fontWeight: FontWeight.bold,
              fontSize: 21,
            ),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          children: [
            // Tajweed Preview Card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: (isDark ? AppTheme.quranGold : AppTheme.lightCardBorder).withOpacity(0.6),
                ),
              ),
              child: Column(
                children: [
                  Text(
                    'معاينة التجويد الملون',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
                    ),
                  ),
                  const SizedBox(height: 12),
                  RichText(
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.rtl,
                    text: TextSpan(
                      style: TextStyle(
                        fontSize: _fontSize,
                        height: 2.1,
                        color: isDark ? AppTheme.darkTextPrimary : AppTheme.forestGreen,
                        fontFamily: _selectedFont,
                        fontFamilyFallback: AppTheme.arabicFontFallback,
                      ),
                      children: [
                        const TextSpan(text: 'بِسْمِ اللَّهِ '),
                        TextSpan(
                          text: 'الرَّحْمَٰنِ ',
                          style: TextStyle(color: _tajweedEnabled ? AppTheme.tajweedGhunnah : null),
                        ),
                        TextSpan(
                          text: 'الرَّحِيمِ ',
                          style: TextStyle(color: _tajweedEnabled ? AppTheme.tajweedMad : null),
                        ),
                        TextSpan(
                          text: 'قُلْ هُوَ اللَّهُ أَحَدٌ ',
                          style: TextStyle(color: _tajweedEnabled ? AppTheme.tajweedQalqalah : null),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Tajweed Color Legend Dots
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildLegendDot('مَدّ (أحمر)', AppTheme.tajweedMad),
                      const SizedBox(width: 14),
                      _buildLegendDot('غُنّة (سماوي)', AppTheme.tajweedGhunnah),
                      const SizedBox(width: 14),
                      _buildLegendDot('قَلْقَلة (أخضر)', AppTheme.tajweedQalqalah),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            // Setting 1: Toggle Tajweed
            SwitchListTile(
              title: const Text('تفعيل التجويد الملون', style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: const Text('تلوين الحروف تلقائياً حسب أحكام التلاوة والتجويد'),
              value: _tajweedEnabled,
              activeColor: AppTheme.brightGold,
              onChanged: (val) {
                setState(() {
                  _tajweedEnabled = val;
                });
              },
            ),

            const Divider(),

            // Setting 2: Font Size Slider
            ListTile(
              title: const Text('حجم خط المصحف', style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Slider(
                value: _fontSize,
                min: 18,
                max: 36,
                divisions: 9,
                activeColor: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
                label: '${_fontSize.toInt()}',
                onChanged: (val) {
                  setState(() {
                    _fontSize = val;
                  });
                },
              ),
              trailing: Text(
                '${_fontSize.toInt()}pt',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),

            const Divider(),

            // Setting 3: Theme Mode
            ListTile(
              title: const Text('مظهر التطبيق', style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(isDark ? 'الوضع الليلي الفاخر' : 'الوضع النهاري الورقي'),
              trailing: IconButton(
                icon: Icon(
                  isDark ? Icons.dark_mode : Icons.light_mode,
                  color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
                ),
                onPressed: () {
                  context.read<ThemeCubit>().toggleTheme();
                },
              ),
            ),

            const Divider(),

            // Setting 4: App Info & Sadqah Jariyah
            const ListTile(
              leading: Icon(Icons.favorite, color: Colors.redAccent),
              title: Text('صدقة جارية', style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('تطبيق مجاني 100% لوجه الله تعالى بدون أي إعلانات أو خوادم مدفوعة'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLegendDot(String title, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        ),
        const SizedBox(width: 5),
        Text(
          title,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}
