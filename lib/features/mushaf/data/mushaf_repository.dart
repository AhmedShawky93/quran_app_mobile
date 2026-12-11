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
  ///
  /// This used to answer with the surah's first page, which put a reader who
  /// stopped at 2:255 back at the top of Al-Baqarah. The pages of a surah are
  /// contiguous, so the verse is found by looking at the pages themselves: a
  /// proportional guess first, then outward from there until the key shows up.
  Future<int> pageOfVerse(String verseKey) async {
    final idx = await index();
    final parts = verseKey.split(':');
    final surahId = int.parse(parts.first);
    final verseNumber = parts.length > 1 ? int.parse(parts.last) : 1;
    final info = idx.surahById(surahId);
    final first = info.startPage;
    final last = info.endPage;
    if (verseNumber <= 1 || last <= first) return first;

    // Verses are not the same length, but this lands within a page or two.
    final span = last - first + 1;
    final guess = first + ((verseNumber - 1) * span ~/ info.verses);
    final start = guess.clamp(first, last);

    for (var page = start; page <= last; page++) {
      if (await _pageHasVerse(page, verseKey)) return page;
    }
    for (var page = start - 1; page >= first; page--) {
      if (await _pageHasVerse(page, verseKey)) return page;
    }
    return first;
  }

  Future<bool> _pageHasVerse(int number, String verseKey) async {
    final parsed = await page(number);
    for (final row in parsed.rows) {
      for (final token in row.tokens) {
        if (token.verseKey == verseKey) return true;
      }
    }
    return false;
  }
}
