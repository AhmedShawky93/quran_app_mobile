import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../data/datasources/verse_similarity_index.dart';

String _arabicDigits(Object value) {
  const digits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
  return value
      .toString()
      .split('')
      .map((c) => int.tryParse(c) == null ? c : digits[int.parse(c)])
      .join();
}

/// Opens the mutashabihat sheet: the other places in the mushaf that say
/// something like this verse.
Future<void> showSimilarVerses(
  BuildContext context, {
  required String verseText,
  required String surahNameAr,
  required int verseNumber,
  int? surahId,
  void Function(SimilarVerse verse)? onPlay,
  VerseSimilarityIndex? index,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => SimilarVersesSheet(
      verseText: verseText,
      surahNameAr: surahNameAr,
      verseNumber: verseNumber,
      surahId: surahId,
      onPlay: onPlay,
      index: index,
    ),
  );
}

class SimilarVersesSheet extends StatefulWidget {
  final String verseText;
  final String surahNameAr;
  final int verseNumber;
  final int? surahId;
  final void Function(SimilarVerse verse)? onPlay;
  final VerseSimilarityIndex? index;

  const SimilarVersesSheet({
    super.key,
    required this.verseText,
    required this.surahNameAr,
    required this.verseNumber,
    this.surahId,
    this.onPlay,
    this.index,
  });

  @override
  State<SimilarVersesSheet> createState() => _SimilarVersesSheetState();
}

class _SimilarVersesSheetState extends State<SimilarVersesSheet> {
  late final VerseSimilarityIndex _index = widget.index ?? VerseSimilarityIndex.instance;
  List<SimilarVerse>? _results;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _search();
  }

  Future<void> _search() async {
    await _index.ensureLoaded();
    if (!mounted) return;
    final results = _index.similarTo(
      widget.verseText,
      surahId: widget.surahId,
      verseNumber: widget.verseNumber,
    );
    if (!mounted) return;
    setState(() {
      _results = results;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppTheme.darkSurface : AppTheme.lightSurface;
    final accent = isDark ? AppTheme.brightGold : AppTheme.forestGreen;
    final secondary = isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        margin: const EdgeInsets.all(10),
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: (isDark ? AppTheme.brightGold : AppTheme.deepGold).withValues(alpha: 0.5),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: secondary.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(Icons.compare_arrows_rounded, size: 18, color: accent),
                const SizedBox(width: 6),
                Text(
                  'متشابهات الآية',
                  style: TextStyle(
                    fontFamily: 'Amiri',
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: accent,
                  ),
                ),
                const Spacer(),
                Text(
                  '${_arabicDigits(widget.verseNumber)} • ${widget.surahNameAr}',
                  style: TextStyle(fontFamily: 'Amiri', fontSize: 13, color: secondary),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              widget.verseText,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Amiri Quran',
                fontSize: 15,
                height: 1.9,
                color: isDark ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Divider(color: secondary.withValues(alpha: 0.25), height: 1),
            const SizedBox(height: 6),
            _body(isDark: isDark, accent: accent, secondary: secondary),
            const SizedBox(height: 4),
          ],
        ),
      ),
    );
  }

  Widget _body({required bool isDark, required Color accent, required Color secondary}) {
    if (_loading) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 22),
        child: Column(
          children: [
            SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2.4, color: accent),
            ),
            const SizedBox(height: 12),
            Text(
              'جاري البحث في المصحف كله...',
              style: TextStyle(fontFamily: 'Amiri', fontSize: 13, color: secondary),
            ),
          ],
        ),
      );
    }

    if (_index.error != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 18),
        child: Text(
          _index.error!,
          style: TextStyle(fontFamily: 'Amiri', fontSize: 14, color: secondary),
        ),
      );
    }

    final results = _results ?? const <SimilarVerse>[];
    if (results.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 18),
        child: Text(
          'لم أجد آية أخرى تشبه هذه الآية.',
          style: TextStyle(fontFamily: 'Amiri', fontSize: 14, color: secondary),
        ),
      );
    }

    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 360),
      child: ListView.separated(
        shrinkWrap: true,
        padding: EdgeInsets.zero,
        itemCount: results.length,
        separatorBuilder: (_, __) => Divider(
          color: secondary.withValues(alpha: 0.18),
          height: 1,
        ),
        itemBuilder: (context, i) => _row(results[i], isDark: isDark, accent: accent, secondary: secondary),
      ),
    );
  }

  Widget _row(
    SimilarVerse verse, {
    required bool isDark,
    required Color accent,
    required Color secondary,
  }) {
    return InkWell(
      onTap: widget.onPlay == null
          ? null
          : () {
              widget.onPlay!(verse);
              Navigator.of(context).maybePop();
            },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '${verse.surahNameAr} ${_arabicDigits(verse.verseNumber)}',
                style: TextStyle(
                  fontFamily: 'Amiri',
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: accent,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                verse.text,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Amiri Quran',
                  fontSize: 14,
                  height: 1.9,
                  color: isDark ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary,
                ),
              ),
            ),
            if (widget.onPlay != null) ...[
              const SizedBox(width: 4),
              Icon(Icons.play_circle_outline_rounded, size: 20, color: accent),
            ],
          ],
        ),
      ),
    );
  }
}
