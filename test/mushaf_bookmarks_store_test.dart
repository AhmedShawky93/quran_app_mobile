import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:quran_app_mobile/features/mushaf/data/mushaf_bookmarks_store.dart';

void main() {
  late Directory dir;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('mushaf_bookmarks_test');
    Hive.init(dir.path);
  });

  tearDown(() async {
    await MushafBookmarksStore.instance.debugReset();
    await Hive.deleteFromDisk();
    await Hive.close();
    await dir.delete(recursive: true);
  });

  test('a bookmarked page and the last page survive a restart', () async {
    final store = MushafBookmarksStore.instance;
    await store.ensureLoaded();
    expect(store.persisted, isTrue);

    expect(await store.togglePage(50), isTrue);
    await store.saveLastPage(50);
    expect(store.isBookmarked(50), isTrue);

    // Same box, fresh in-memory state: this is what a restart looks like.
    await store.debugReset();
    expect(store.isBookmarked(50), isFalse);
    await store.ensureLoaded();

    expect(store.isBookmarked(50), isTrue);
    expect(store.pages, contains(50));
    expect(store.lastPage, 50);
  });

  test('toggling the same page twice removes it for good', () async {
    final store = MushafBookmarksStore.instance;
    await store.ensureLoaded();
    await store.togglePage(120);
    expect(await store.togglePage(120), isFalse);
    await store.debugReset();
    await store.ensureLoaded();
    expect(store.isBookmarked(120), isFalse);
    expect(store.pages, isEmpty);
  });
}
