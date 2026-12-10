import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app_mobile/features/mushaf/data/mushaf_bookmarks_store.dart';

void main() {
  test('without Hive the store keeps bookmarks in memory and never throws', () async {
    final store = MushafBookmarksStore.instance;
    addTearDown(store.debugReset);

    await store.ensureLoaded();
    expect(store.persisted, isFalse);

    expect(await store.togglePage(7), isTrue);
    expect(store.isBookmarked(7), isTrue);
    expect(store.pages, contains(7));
  });
}
