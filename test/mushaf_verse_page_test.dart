import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app_mobile/features/mushaf/data/mushaf_repository.dart';
import 'package:quran_app_mobile/features/mushaf/domain/mushaf_models.dart';

/// True when [page] carries [verseKey] somewhere in its text rows.
bool _pageHas(MushafPage page, String verseKey) {
  for (final row in page.rows) {
    for (final token in row.tokens) {
      if (token.verseKey == verseKey) return true;
    }
  }
  return false;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final repo = MushafRepository.instance;

  test('a verse in the middle of a surah opens the page it is on', () async {
    final index = await repo.index();
    final start = index.surahById(2).startPage;

    for (final key in ['2:255', '2:1', '2:286', '3:7']) {
      final page = await repo.pageOfVerse(key);
      final parsed = await repo.page(page);
      expect(_pageHas(parsed, key), isTrue, reason: '$key should be on page $page');
    }

    // Ayat al-Kursi is nowhere near the first page of Al-Baqarah.
    expect(await repo.pageOfVerse('2:255'), greaterThan(start + 10));
  });

  test('the first verse of a surah opens its first page', () async {
    final index = await repo.index();
    for (final surahId in [1, 2, 18, 36, 114]) {
      expect(await repo.pageOfVerse('$surahId:1'), index.surahById(surahId).startPage);
    }
  });

  test('a verse number past the end of the surah still opens the surah', () async {
    final index = await repo.index();
    expect(await repo.pageOfVerse('36:9999'), index.surahById(36).startPage);
  });
}
