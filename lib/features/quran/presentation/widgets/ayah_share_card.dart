import 'package:flutter/material.dart';

import '../../domain/entities/surah.dart';
import '../../domain/entities/verse.dart';

String _arabicDigits(Object value) {
  const digits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
  return value
      .toString()
      .split('')
      .map((c) => int.tryParse(c) == null ? c : digits[int.parse(c)])
      .join();
}

/// The card that gets captured and shared as an image.
///
/// It is deliberately self-contained: fixed dark paper, gold rules and the
/// bundled Amiri Quran face, so the picture looks the same whatever theme the
/// app is in. The shadow lives on the wrapper, not here, so the captured PNG
/// has crisp edges instead of a blurred margin cut off by the boundary.
class AyahShareCard extends StatelessWidget {
  final Verse verse;
  final Surah surah;

  const AyahShareCard({super.key, required this.verse, required this.surah});

  static const Color _paperTop = Color(0xFF09372B);
  static const Color _paperBottom = Color(0xFF052119);
  static const Color _gold = Color(0xFFC9A24D);
  static const Color _goldLight = Color(0xFFE0C070);
  static const Color _ink = Color(0xFFFBF8EE);

  /// Long ayahs get a smaller face so the card stays a comfortable shape.
  static double fontSizeFor(String text) {
    final length = text.length;
    if (length <= 120) return 24;
    if (length <= 250) return 20;
    if (length <= 400) return 17;
    return 15;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_paperTop, _paperBottom],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _gold, width: 2.2),
      ),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _gold.withValues(alpha: 0.5), width: 0.9),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _header(),
            const SizedBox(height: 16),
            Text(
              '﴿ ${verse.textUthmani} ﴾',
              textAlign: TextAlign.center,
              textDirection: TextDirection.rtl,
              style: TextStyle(
                color: _ink,
                fontFamily: 'Amiri Quran',
                fontSize: fontSizeFor(verse.textUthmani),
                height: 2.0,
              ),
            ),
            const SizedBox(height: 16),
            Container(height: 1, color: _gold.withValues(alpha: 0.35)),
            const SizedBox(height: 10),
            _footer(),
          ],
        ),
      ),
    );
  }

  /// A small gold diamond. Drawn rather than typed: the ornamental Arabic
  /// glyphs are missing from the bundled faces and render as empty boxes.
  Widget _ornament() {
    return Transform.rotate(
      angle: 0.7853981634,
      child: Container(
        width: 6,
        height: 6,
        decoration: BoxDecoration(
          color: _goldLight,
          borderRadius: BorderRadius.circular(1),
        ),
      ),
    );
  }

  Widget _header() {
    final rule = Container(height: 1, width: 28, color: _gold.withValues(alpha: 0.55));
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        rule,
        const SizedBox(width: 8),
        _ornament(),
        const SizedBox(width: 8),
        const Flexible(
          child: Text(
            'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _goldLight,
              fontFamily: 'Amiri Quran',
              fontSize: 15,
            ),
          ),
        ),
        const SizedBox(width: 8),
        _ornament(),
        const SizedBox(width: 8),
        rule,
      ],
    );
  }

  Widget _footer() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: _gold.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: _gold.withValues(alpha: 0.6)),
          ),
          child: Text(
            'سورة ${surah.nameAr} • الآية ${_arabicDigits(verse.verseNumber)}',
            style: const TextStyle(
              color: _goldLight,
              fontFamily: 'Amiri',
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const Text(
          'قرآن مجيد',
          style: TextStyle(
            color: Color(0xFF9EABA4),
            fontFamily: 'Amiri',
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}
