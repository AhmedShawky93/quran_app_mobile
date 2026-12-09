import 'dart:convert';

import 'package:flutter/services.dart';

import '../domain/mushaf_models.dart';

/// Loads the bundled 604-page mushaf layout.
///
/// Pages are stored one file per page (`assets/data/mushaf/pages/<n>.json`)
/// so only the pages on screen are parsed. A tiny LRU keeps the last few
/// pages in memory while the reader swipes.
class MushafRepository {
  MushafRepository._();

  static final MushafRepository instance = MushafRepository._();

  static const int _cacheSize = 8;

  MushafIndex? _index;
  final Map<int, MushafPage> _cache = {};
  final List<int> _order = [];

  Future<MushafIndex> index() async {
    final cached = _index;
    if (cached != null) return cached;
    final raw = await rootBundle.loadString('assets/data/mushaf/index.json');
    final parsed = MushafIndex.fromJson(json.decode(raw) as Map<String, dynamic>);
    _index = parsed;
    return parsed;
  }

  Future<MushafPage> page(int number) async {
    final cached = _cache[number];
    if (cached != null) {
      _order.remove(number);
      _order.add(number);
      return cached;
    }
    final raw = await rootBundle.loadString('assets/data/mushaf/pages/$number.json');
    final parsed = MushafPage.fromJson(json.decode(raw) as Map<String, dynamic>);
    _cache[number] = parsed;
    _order.add(number);
    while (_order.length > _cacheSize) {
      _cache.remove(_order.removeAt(0));
    }
    return parsed;
  }

  /// Page that a verse key such as `2:255` sits on.
  Future<int> pageOfVerse(String verseKey) async {
    final idx = await index();
    final surahId = int.parse(verseKey.split(':').first);
    return idx.surahById(surahId).startPage;
  }
}
