import 'dart:convert';

import 'package:flutter/services.dart';

class ZikrItem {
  final String text;
  final int count;
  final String? note;

  const ZikrItem({required this.text, required this.count, this.note});
}

class ZikrCategory {
  final String id;
  final String title;
  final String subtitle;
  final String icon;
  final List<ZikrItem> items;

  const ZikrCategory({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.items,
  });
}

/// Offline azkar (Hisn al-Muslim selections). Texts live in
/// assets/data/azkar.json so they can be corrected without touching code.
class AzkarRepository {
  AzkarRepository._();

  static final AzkarRepository instance = AzkarRepository._();

  List<ZikrCategory>? _cache;

  Future<List<ZikrCategory>> categories() async {
    final cached = _cache;
    if (cached != null) return cached;
    final raw = await rootBundle.loadString('assets/data/azkar.json');
    final data = jsonDecode(raw) as Map<String, dynamic>;
    final parsed = (data['categories'] as List).map((raw) {
      final map = raw as Map<String, dynamic>;
      return ZikrCategory(
        id: map['id'] as String,
        title: map['title'] as String,
        subtitle: map['subtitle'] as String? ?? '',
        icon: map['icon'] as String? ?? 'sun',
        items: (map['items'] as List).map((i) {
          final item = i as Map<String, dynamic>;
          return ZikrItem(
            text: item['text'] as String,
            count: (item['count'] as num?)?.toInt() ?? 1,
            note: item['note'] as String?,
          );
        }).toList(),
      );
    }).toList();
    _cache = parsed;
    return parsed;
  }
}
