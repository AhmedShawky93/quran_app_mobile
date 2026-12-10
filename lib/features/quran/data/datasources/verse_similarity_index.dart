import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// One verse that resembles the verse being read.
class SimilarVerse {
  final int surahId;
  final String surahNameAr;
  final int verseNumber;
  final String text;

  /// How many words in a row this verse shares with the verse being read.
  final int sharedRun;

  /// How many word pairs the two verses have in common overall.
  final int sharedPairs;

  const SimilarVerse({
    required this.surahId,
    required this.surahNameAr,
    required this.verseNumber,
    required this.text,
    required this.sharedRun,
    required this.sharedPairs,
  });

  String get key => '$surahId:$verseNumber';
}

class _IndexedVerse {
  final int surahId;
  final String surahNameAr;
  final int verseNumber;
  final String text;
  final List<String> words;

  _IndexedVerse({
    required this.surahId,
    required this.surahNameAr,
    required this.verseNumber,
    required this.text,
    required this.words,
  });
}

/// Finds verses that look like the one on screen, using the whole mushaf that
/// already ships with the app. No network, no extra data file: verses are
/// compared on their letters only (diacritics, hamza shapes and ta-marbuta
/// folded away), so a shared phrase of a few words in a row is what counts.
///
/// This is the mutashabihat aid: the repeated verses a memoriser mixes up
/// (فبأي آلاء ربكما تكذبان, ويل يومئذ للمكذبين) surface together.
class VerseSimilarityIndex {
  VerseSimilarityIndex({AssetBundle? bundle, Iterable<int>? surahIds})
      : _bundle = bundle ?? rootBundle,
        _surahIds = surahIds?.toList(growable: false);

  static final VerseSimilarityIndex instance = VerseSimilarityIndex();

  final AssetBundle _bundle;
  final List<int>? _surahIds;

  final List<_IndexedVerse> _verses = [];
  final Map<String, List<int>> _pairs = {};

  bool _loaded = false;
  bool _loading = false;
  String? _error;
  Future<void>? _pending;

  bool get isLoaded => _loaded;
  bool get isLoading => _loading;
  String? get error => _error;
  int get verseCount => _verses.length;

  Future<void> ensureLoaded() {
    // A seeded index already holds its verses; nothing to load.
    if (_loaded || _verses.isNotEmpty) return Future<void>.value();
    return _pending ??= _load();
  }

  Future<void> _load() async {
    _loading = true;
    try {
      final namesJson = await _bundle.loadString('assets/data/surahs.json');
      final names = <int, String>{};
      for (final item in jsonDecode(namesJson) as List<dynamic>) {
        if (item is Map) {
          final id = (item['id'] as num?)?.toInt();
          if (id != null) names[id] = item['nameAr']?.toString() ?? '';
        }
      }

      final ids = _surahIds ?? names.keys.toList();
      for (final id in ids) {
        String raw;
        try {
          raw = await _bundle.loadString('assets/data/surahs/$id.json');
        } catch (_) {
          continue;
        }
        final List<dynamic> list;
        try {
          list = jsonDecode(raw) as List<dynamic>;
        } catch (_) {
          continue;
        }
        for (final item in list) {
          if (item is! Map) continue;
          final number = (item['verseNumber'] as num?)?.toInt();
          final text = item['textUthmani']?.toString();
          if (number == null || number < 1 || text == null || text.isEmpty) continue;
          seed(
            surahId: id,
            surahNameAr: names[id] ?? '',
            verseNumber: number,
            text: text,
          );
        }
      }
      _loaded = true;
    } catch (e) {
      _error = 'تعذر تحميل فهرس المتشابهات';
      if (kDebugMode) debugPrint('VerseSimilarityIndex load failed: $e');
    } finally {
      _loading = false;
      _pending = null;
    }
  }

  /// Adds one verse to the index. Loading the assets uses this, and tests seed
  /// their own small mushaf with it.
  void seed({
    required int surahId,
    required String surahNameAr,
    required int verseNumber,
    required String text,
  }) {
    final words = tokenize(text);
    if (words.isEmpty) return;
    final index = _verses.length;
    _verses.add(_IndexedVerse(
      surahId: surahId,
      surahNameAr: surahNameAr,
      verseNumber: verseNumber,
      text: text,
      words: words,
    ));
    for (var i = 0; i + 1 < words.length; i++) {
      final pair = '${words[i]} ${words[i + 1]}';
      (_pairs[pair] ??= <int>[]).add(index);
    }
  }

  void debugReset() {
    _verses.clear();
    _pairs.clear();
    _loaded = false;
    _error = null;
    _pending = null;
  }

  /// Verses that share a run of words with [text], best first.
  ///
  /// [surahId] and [verseNumber] identify the verse being read so it is left
  /// out of its own results.
  List<SimilarVerse> similarTo(
    String text, {
    int? surahId,
    int? verseNumber,
    int limit = 12,
  }) {
    final words = tokenize(text);
    if (words.length < 2 || _verses.isEmpty) return const [];

    final candidates = <int>{};
    for (var i = 0; i + 1 < words.length; i++) {
      final hits = _pairs['${words[i]} ${words[i + 1]}'];
      if (hits != null) candidates.addAll(hits);
    }
    if (candidates.isEmpty) return const [];

    final minRun = math.min(3, words.length);
    final strict = <SimilarVerse>[];
    final loose = <SimilarVerse>[];
    for (final index in candidates) {
      final other = _verses[index];
      if (surahId != null &&
          verseNumber != null &&
          other.surahId == surahId &&
          other.verseNumber == verseNumber) {
        continue;
      }
      final shortest = math.min(words.length, other.words.length);
      if (shortest == 0) continue;
      final run = longestSharedRun(words, other.words);
      final pairs = _sharedPairs(words, other.words);
      final item = SimilarVerse(
        surahId: other.surahId,
        surahNameAr: other.surahNameAr,
        verseNumber: other.verseNumber,
        text: other.text,
        sharedRun: run,
        sharedPairs: pairs,
      );
      if (run >= minRun && run / shortest >= 0.6) {
        strict.add(item);
      } else if (run >= 2 && pairs >= 2) {
        // Long verses rarely share a long run with anything; keep the closest
        // neighbours so the reader still sees them.
        loose.add(item);
      }
    }
    final picked = strict.isNotEmpty ? strict : loose;
    if (picked.isEmpty) return const [];

    picked.sort((a, b) {
      final byRun = b.sharedRun.compareTo(a.sharedRun);
      if (byRun != 0) return byRun;
      final byPairs = b.sharedPairs.compareTo(a.sharedPairs);
      if (byPairs != 0) return byPairs;
      final bySurah = a.surahId.compareTo(b.surahId);
      if (bySurah != 0) return bySurah;
      return a.verseNumber.compareTo(b.verseNumber);
    });

    return picked.length > limit ? picked.sublist(0, limit) : picked;
  }

  int _sharedPairs(List<String> a, List<String> b) {
    if (a.length < 2 || b.length < 2) return 0;
    final mine = <String>{};
    for (var i = 0; i + 1 < a.length; i++) {
      mine.add('${a[i]} ${a[i + 1]}');
    }
    var count = 0;
    final seen = <String>{};
    for (var i = 0; i + 1 < b.length; i++) {
      final pair = '${b[i]} ${b[i + 1]}';
      if (mine.contains(pair) && seen.add(pair)) count++;
    }
    return count;
  }

  /// Length of the longest run of identical words the two lists share.
  static int longestSharedRun(List<String> a, List<String> b) {
    if (a.isEmpty || b.isEmpty) return 0;
    var best = 0;
    var previous = List<int>.filled(b.length + 1, 0);
    var current = List<int>.filled(b.length + 1, 0);
    for (var i = 1; i <= a.length; i++) {
      for (var j = 1; j <= b.length; j++) {
        if (a[i - 1] == b[j - 1]) {
          current[j] = previous[j - 1] + 1;
          if (current[j] > best) best = current[j];
        } else {
          current[j] = 0;
        }
      }
      final swap = previous;
      previous = current;
      current = swap;
    }
    return best;
  }

  static List<String> tokenize(String text) {
    final normalized = normalize(text);
    if (normalized.isEmpty) return const [];
    return normalized.split(' ').where((w) => w.isNotEmpty).toList(growable: false);
  }

  /// Letters only, in the shapes two copies of the same phrase agree on:
  /// no marks, no tatweel, alef/ya/ta-marbuta folded to one form each.
  static String normalize(String text) {
    final buffer = StringBuffer();
    for (final rune in text.runes) {
      if (_isMark(rune)) continue;
      if (rune == 0x20 || rune == 0x09 || rune == 0x0A || rune == 0x0D) {
        buffer.write(' ');
        continue;
      }
      final folded = _fold(rune);
      if (folded != null) buffer.write(folded);
    }
    return buffer.toString().trim().replaceAll(RegExp(r' +'), ' ');
  }

  static bool _isMark(int rune) {
    return (rune >= 0x0610 && rune <= 0x061A) ||
        (rune >= 0x064B && rune <= 0x065F) ||
        rune == 0x0670 ||
        (rune >= 0x06D6 && rune <= 0x06ED) ||
        (rune >= 0x08D3 && rune <= 0x08FF) ||
        rune == 0x0640;
  }

  static String? _fold(int rune) {
    switch (rune) {
      case 0x0622: // آ
      case 0x0623: // أ
      case 0x0625: // إ
      case 0x0671: // ٱ
        return 'ا';
      case 0x0649: // ى
      case 0x0626: // ئ
        return 'ي';
      case 0x0624: // ؤ
        return 'و';
      case 0x0629: // ة
        return 'ه';
      case 0x0621: // ء
        return null;
    }
    if (rune >= 0x0627 && rune <= 0x064A) return String.fromCharCode(rune);
    return null;
  }
}
