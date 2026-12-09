/// Models for the 604-page Madani mushaf layout.
///
/// Each page carries exactly 15 rows. A row is one of:
///  * text  - a line of Uthmani words with inline ayah-end markers
///  * surah - the surah name band
///  * basmala
///  * blank  - a padding line (short surahs / page transitions)
class MushafToken {
  final String text;
  final String verseKey;
  final bool isAyahEnd;

  const MushafToken({required this.text, required this.verseKey, this.isAyahEnd = false});
}

enum MushafRowType { text, surah, basmala, blank }

class MushafRow {
  final MushafRowType type;
  final int? surahId;
  final List<MushafToken> tokens;

  const MushafRow({required this.type, this.surahId, this.tokens = const []});
}

class MushafPage {
  final int page;
  final int juz;
  final int? marginSurahId;
  final List<MushafRow> rows;

  const MushafPage({
    required this.page,
    required this.juz,
    required this.rows,
    this.marginSurahId,
  });

  factory MushafPage.fromJson(Map<String, dynamic> json) {
    final rows = <MushafRow>[];
    for (final raw in (json['r'] as List)) {
      final row = raw as Map<String, dynamic>;
      switch (row['t'] as String) {
        case 'h':
          rows.add(MushafRow(type: MushafRowType.surah, surahId: (row['s'] as num).toInt()));
          break;
        case 'b':
          rows.add(MushafRow(type: MushafRowType.basmala, surahId: (row['s'] as num).toInt()));
          break;
        case 'e':
          rows.add(const MushafRow(type: MushafRowType.blank));
          break;
        default:
          final tokens = <MushafToken>[];
          String current = '';
          for (final t in (row['k'] as List)) {
            final parts = t as List;
            if (parts[0] == 'e') {
              current = parts[1] as String;
              tokens.add(MushafToken(text: '', verseKey: current, isAyahEnd: true));
            } else {
              if (parts.length > 2) current = parts[2] as String;
              tokens.add(MushafToken(text: parts[1] as String, verseKey: current));
            }
          }
          rows.add(MushafRow(type: MushafRowType.text, tokens: tokens));
      }
    }
    return MushafPage(
      page: (json['p'] as num).toInt(),
      juz: (json['j'] as num?)?.toInt() ?? 1,
      marginSurahId: (json['h'] as num?)?.toInt(),
      rows: rows,
    );
  }
}

class MushafSurahInfo {
  final int id;
  final String name;
  final int startPage;
  final int endPage;
  final int verses;
  final bool bismillah;

  const MushafSurahInfo({
    required this.id,
    required this.name,
    required this.startPage,
    required this.endPage,
    required this.verses,
    required this.bismillah,
  });
}

class MushafIndex {
  final int pages;
  final int lines;
  final List<MushafSurahInfo> surahs;
  final Map<int, int> juzStartPages;

  const MushafIndex({
    required this.pages,
    required this.lines,
    required this.surahs,
    required this.juzStartPages,
  });

  factory MushafIndex.fromJson(Map<String, dynamic> json) {
    return MushafIndex(
      pages: (json['pages'] as num).toInt(),
      lines: (json['lines'] as num).toInt(),
      surahs: (json['surahs'] as List)
          .map((e) => e as Map<String, dynamic>)
          .map((e) => MushafSurahInfo(
                id: (e['id'] as num).toInt(),
                name: e['name'] as String,
                startPage: (e['startPage'] as num).toInt(),
                endPage: (e['endPage'] as num).toInt(),
                verses: (e['verses'] as num).toInt(),
                bismillah: e['bismillah'] == true,
              ))
          .toList(),
      juzStartPages: (json['juzStartPages'] as Map<String, dynamic>)
          .map((k, v) => MapEntry(int.parse(k), (v as num).toInt())),
    );
  }

  MushafSurahInfo surahById(int id) => surahs.firstWhere(
        (s) => s.id == id,
        orElse: () => surahs.first,
      );

  MushafSurahInfo surahAtPage(int page) {
    var found = surahs.first;
    for (final s in surahs) {
      if (s.startPage <= page) {
        found = s;
      } else {
        break;
      }
    }
    return found;
  }

  int juzAtPage(int page) {
    var juz = 1;
    juzStartPages.forEach((j, p) {
      if (p <= page && j > juz) juz = j;
    });
    return juz;
  }
}

const List<String> kArabicOrdinals = [
  'الأول', 'الثاني', 'الثالث', 'الرابع', 'الخامس', 'السادس', 'السابع', 'الثامن', 'التاسع', 'العاشر',
  'الحادي عشر', 'الثاني عشر', 'الثالث عشر', 'الرابع عشر', 'الخامس عشر', 'السادس عشر',
  'السابع عشر', 'الثامن عشر', 'التاسع عشر', 'العشرون', 'الحادي والعشرون', 'الثاني والعشرون',
  'الثالث والعشرون', 'الرابع والعشرون', 'الخامس والعشرون', 'السادس والعشرون',
  'السابع والعشرون', 'الثامن والعشرون', 'التاسع والعشرون', 'الثلاثون',
];

String arabicOrdinal(int n) =>
    (n >= 1 && n <= kArabicOrdinals.length) ? kArabicOrdinals[n - 1] : '$n';

/// Converts 1..n to Arabic-Indic digits (٠١٢٣٤٥٦٧٨٩).
String toArabicDigits(Object value) {
  const western = '0123456789';
  const eastern = '٠١٢٣٤٥٦٧٨٩';
  final s = value.toString();
  final buf = StringBuffer();
  for (final ch in s.split('')) {
    final i = western.indexOf(ch);
    buf.write(i == -1 ? ch : eastern[i]);
  }
  return buf.toString();
}
