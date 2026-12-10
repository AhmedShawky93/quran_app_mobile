import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../data/datasources/word_audio_player.dart';
import '../../data/datasources/word_audio_source.dart';

String _arabicDigits(Object value) {
  const digits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
  return value
      .toString()
      .split('')
      .map((c) => int.tryParse(c) == null ? c : digits[int.parse(c)])
      .join();
}

/// Opens the word-by-word player for a verse: every word is a clip, and the
/// word being recited is lit up as it sounds.
Future<void> showWordByWord(
  BuildContext context, {
  required String verseText,
  required String surahNameAr,
  required int surahId,
  required int verseNumber,
  WordAudioController? controller,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => WordByWordSheet(
      verseText: verseText,
      surahNameAr: surahNameAr,
      surahId: surahId,
      verseNumber: verseNumber,
      controller: controller,
    ),
  );
}

class WordByWordSheet extends StatefulWidget {
  final String verseText;
  final String surahNameAr;
  final int surahId;
  final int verseNumber;
  final WordAudioController? controller;

  const WordByWordSheet({
    super.key,
    required this.verseText,
    required this.surahNameAr,
    required this.surahId,
    required this.verseNumber,
    this.controller,
  });

  @override
  State<WordByWordSheet> createState() => _WordByWordSheetState();
}

class _WordByWordSheetState extends State<WordByWordSheet> {
  late final WordAudioController _controller = widget.controller ?? wordAudioPlayer;
  late final List<VerseWord> _words = WordAudioSource.splitVerse(widget.verseText);
  late final List<String> _urls = WordAudioSource.urlsFor(
    surahId: widget.surahId,
    verseNumber: widget.verseNumber,
    wordCount: _words.length,
  );

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onPlayerChanged);
  }

  @override
  void dispose() {
    _controller.removeListener(_onPlayerChanged);
    _controller.stop();
    super.dispose();
  }

  void _onPlayerChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _toggle() async {
    if (_controller.isPlaying) {
      await _controller.toggle();
      return;
    }
    if (_controller.currentIndex >= 0) {
      await _controller.toggle();
      return;
    }
    await _controller.start(_urls);
  }

  Future<void> _playWord(VerseWord word) async {
    await _controller.start(_urls, startIndex: word.index - 1);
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
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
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
                Icon(Icons.graphic_eq_rounded, size: 18, color: accent),
                const SizedBox(width: 6),
                Text(
                  'كلمة بكلمة',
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
            const SizedBox(height: 4),
            Text(
              'اضغط على أي كلمة لتسمعها وحدها، أو شغّل الآية كلها كلمة كلمة.',
              style: TextStyle(fontFamily: 'Amiri', fontSize: 12, color: secondary),
            ),
            const SizedBox(height: 10),
            if (_words.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Text(
                  'تعذر تجزئة هذه الآية إلى كلمات.',
                  style: TextStyle(fontFamily: 'Amiri', fontSize: 14, color: secondary),
                ),
              )
            else
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 4,
                runSpacing: 4,
                children: [
                  for (final word in _words)
                    _wordChip(word, isDark: isDark, accent: accent, secondary: secondary),
                ],
              ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton.filled(
                  onPressed: _words.isEmpty ? null : _toggle,
                  style: IconButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor: isDark ? AppTheme.forestGreen : Colors.white,
                  ),
                  icon: Icon(
                    _controller.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  ),
                  tooltip: _controller.isPlaying ? 'إيقاف مؤقت' : 'تشغيل',
                ),
                const SizedBox(width: 14),
                IconButton(
                  onPressed: () => _controller.setRepeat(!_controller.repeat),
                  color: _controller.repeat ? accent : secondary,
                  icon: const Icon(Icons.repeat_rounded),
                  tooltip: _controller.repeat ? 'تكرار الآية: يعيد' : 'تكرار الآية: لا يعيد',
                ),
                const SizedBox(width: 14),
                Text(
                  _controller.currentIndex >= 0 && _words.isNotEmpty
                      ? 'الكلمة ${_arabicDigits(_words[_controller.currentIndex.clamp(0, _words.length - 1)].index)} من ${_arabicDigits(_words.length)}'
                      : '${_arabicDigits(_words.length)} كلمات',
                  style: TextStyle(fontFamily: 'Amiri', fontSize: 13, color: secondary),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _wordChip(
    VerseWord word, {
    required bool isDark,
    required Color accent,
    required Color secondary,
  }) {
    final active = _controller.currentIndex == word.index - 1;
    return InkWell(
      onTap: () => _playWord(word),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: active ? accent.withValues(alpha: 0.22) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          word.text,
          style: TextStyle(
            fontFamily: 'Amiri Quran',
            fontSize: 20,
            height: 1.9,
            color: active
                ? accent
                : (isDark ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary),
          ),
        ),
      ),
    );
  }
}
