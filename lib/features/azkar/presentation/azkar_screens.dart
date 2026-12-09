import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../mushaf/domain/mushaf_models.dart' show toArabicDigits;
import '../data/azkar_repository.dart';

/// Azkar index: morning, evening, after prayer, before sleep.
class AzkarScreen extends StatelessWidget {
  const AzkarScreen({super.key});

  IconData _icon(String name) {
    switch (name) {
      case 'moon':
        return Icons.nights_stay_rounded;
      case 'prayer':
        return Icons.mosque_rounded;
      case 'night':
        return Icons.bedtime_rounded;
      default:
        return Icons.wb_sunny_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('الأذكار', style: TextStyle(fontFamily: 'Amiri', fontWeight: FontWeight.bold)),
        ),
        body: FutureBuilder<List<ZikrCategory>>(
          future: AzkarRepository.instance.categories(),
          builder: (context, snapshot) {
            final categories = snapshot.data;
            if (categories == null) {
              return const Center(child: CircularProgressIndicator());
            }
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: categories.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, i) {
                final category = categories[i];
                return Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    leading: CircleAvatar(
                      radius: 24,
                      backgroundColor: (isDark ? AppTheme.darkSurfaceElevated : const Color(0xFFF1EAD8)),
                      child: Icon(
                        _icon(category.icon),
                        color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
                      ),
                    ),
                    title: Text(
                      category.title,
                      style: const TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: Text('${category.subtitle} • ${category.items.length} ذكر'),
                    trailing: const Icon(Icons.chevron_left_rounded),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => AzkarCategoryScreen(category: category)),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

/// One category: tap a card to count the dhikr down to zero.
class AzkarCategoryScreen extends StatefulWidget {
  final ZikrCategory category;

  const AzkarCategoryScreen({super.key, required this.category});

  @override
  State<AzkarCategoryScreen> createState() => _AzkarCategoryScreenState();
}

class _AzkarCategoryScreenState extends State<AzkarCategoryScreen> {
  late final List<int> _remaining =
      widget.category.items.map((item) => item.count).toList();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final items = widget.category.items;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.category.title,
            style: const TextStyle(fontFamily: 'Amiri', fontWeight: FontWeight.bold),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh_rounded),
              tooltip: 'إعادة العد',
              onPressed: () => setState(() {
                for (var i = 0; i < _remaining.length; i++) {
                  _remaining[i] = items[i].count;
                }
              }),
            ),
          ],
        ),
        body: ListView.separated(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
          itemCount: items.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, i) {
            final item = items[i];
            final done = _remaining[i] <= 0;
            return InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: done
                  ? null
                  : () => setState(() {
                        if (_remaining[i] > 0) _remaining[i]--;
                      }),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: done
                      ? (isDark ? const Color(0xFF12261F) : const Color(0xFFEAF1EC))
                      : (isDark ? AppTheme.darkSurface : AppTheme.lightSurface),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: done
                        ? (isDark ? AppTheme.darkCardBorder : const Color(0xFFCBDCD2))
                        : (isDark ? AppTheme.quranGold : AppTheme.lightCardBorder),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (item.note != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                          item.note!,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: isDark ? AppTheme.brightGold : AppTheme.deepGold,
                          ),
                        ),
                      ),
                    Text(
                      item.text,
                      style: TextStyle(
                        fontFamily: 'Amiri Quran',
                        fontSize: 20,
                        height: 1.9,
                        color: isDark ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                          decoration: BoxDecoration(
                            color: (isDark ? AppTheme.brightGold : AppTheme.deepGold).withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            done ? 'تم' : 'باقي ${toArabicDigits(_remaining[i])} من ${toArabicDigits(item.count)}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Icon(
                          done ? Icons.check_circle_rounded : Icons.touch_app_rounded,
                          size: 18,
                          color: done
                              ? (isDark ? AppTheme.brightGold : AppTheme.forestGreen)
                              : (isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
