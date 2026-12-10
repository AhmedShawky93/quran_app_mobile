import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';

/// Page bookmarks and the last page read, kept in Hive so they survive a
/// restart.
///
/// The store is deliberately forgiving: if the box cannot be opened (a plain
/// web build has no Hive path, and a corrupted box should never stop the
/// reader from opening), bookmarks live in memory for the session and
/// [persisted] reports false so the UI can say so.
class MushafBookmarksStore extends ChangeNotifier {
  MushafBookmarksStore._();

  static final MushafBookmarksStore instance = MushafBookmarksStore._();

  static const String boxName = 'mushafBookmarksBox';
  static const String _lastPageKey = 'lastPage';
  static const String _pagePrefix = 'page_';

  Box<dynamic>? _box;
  bool _loaded = false;

  final Map<int, DateTime> _pages = {};
  int? _lastPage;

  /// True once the box is open and writes will survive a restart.
  bool get persisted => _box != null;

  bool get isLoaded => _loaded;

  /// Saved pages, newest first.
  List<int> get pages {
    final list = _pages.keys.toList()
      ..sort((a, b) => _pages[b]!.compareTo(_pages[a]!));
    return list;
  }

  bool isBookmarked(int page) => _pages.containsKey(page);

  DateTime? savedAt(int page) => _pages[page];

  int? get lastPage => _lastPage;

  Future<void> ensureLoaded() async {
    if (_loaded) return;
    _loaded = true;
    if (kIsWeb) {
      // The web preview entrypoint never initialises Hive, so there is nowhere
      // to persist to; bookmarks stay in memory for the session.
      notifyListeners();
      return;
    }

    Box<dynamic>? opened;
    // Hive reports a failed open twice, and the second report is an unhandled
    // error that would otherwise reach the app's error handler, so the open
    // runs in its own guarded zone.
    await runZonedGuarded<Future<void>>(
      () async {
        try {
          opened = await Hive.openBox<dynamic>(boxName);
        } catch (error) {
          debugPrint('MushafBookmarksStore: no persistence ($error)');
        }
      },
      (error, stack) => debugPrint('MushafBookmarksStore: no persistence ($error)'),
    );

    _box = opened;
    if (_box != null) _readFromBox(_box!);
    notifyListeners();
  }

  void _readFromBox(Box<dynamic> box) {
    for (final key in box.keys) {
      final name = key.toString();
      if (!name.startsWith(_pagePrefix)) continue;
      final page = int.tryParse(name.substring(_pagePrefix.length));
      if (page == null) continue;
      final raw = box.get(key);
      final saved = raw is String ? DateTime.tryParse(raw) : null;
      _pages[page] = saved ?? DateTime.fromMillisecondsSinceEpoch(0);
    }
    final rawLast = box.get(_lastPageKey);
    if (rawLast is int) _lastPage = rawLast;
  }

  /// Adds or removes the page bookmark. Returns true when it is now saved.
  Future<bool> togglePage(int page) async {
    await ensureLoaded();
    if (_pages.remove(page) != null) {
      await _box?.delete('$_pagePrefix$page');
      notifyListeners();
      return false;
    }
    final now = DateTime.now();
    _pages[page] = now;
    await _box?.put('$_pagePrefix$page', now.toIso8601String());
    notifyListeners();
    return true;
  }

  Future<void> removePage(int page) async {
    await ensureLoaded();
    if (_pages.remove(page) == null) return;
    await _box?.delete('$_pagePrefix$page');
    notifyListeners();
  }

  /// Drops the open box and the in-memory copy, so a test can prove that a
  /// fresh start reads the bookmarks back from storage.
  @visibleForTesting
  Future<void> debugReset() async {
    await _box?.close();
    _box = null;
    _loaded = false;
    _pages.clear();
    _lastPage = null;
  }

  Future<void> saveLastPage(int page) async {
    await ensureLoaded();
    if (_lastPage == page) return;
    _lastPage = page;
    await _box?.put(_lastPageKey, page);
    notifyListeners();
  }
}
