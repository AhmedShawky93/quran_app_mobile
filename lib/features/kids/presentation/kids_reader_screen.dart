import 'package:flutter/material.dart';

import '../../../core/di/service_locator.dart';
import '../../../core/theme/app_theme.dart';
import '../../quran/data/datasources/kids_progress_store.dart';
import '../../quran/data/datasources/word_audio_player.dart';
import '../../quran/data/datasources/word_audio_source.dart';
import '../../quran/domain/entities/verse.dart';
import '../../quran/domain/repositories/quran_repository.dart';

String _arabicDigits(Object value) {
  const digits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
  return value
      .toString()
      .split('')
      .map((c) => int.tryParse(c) == null ? c : digits[int.parse(c)])
      .join();
}

class KidsSurah {
  final int id;
  final String name;

  const KidsSurah(this.id, this.name);
}

/// Short surahs, in the order they are usually learnt.
const List<KidsSurah> kidsSurahs = [
  KidsSurah(1, 'الفاتحة'),
  KidsSurah(112, 'الإخلاص'),
  KidsSurah(113, 'الفلق'),
  KidsSurah(114, 'الناس'),
  KidsSurah(108, 'الكوثر'),
  KidsSurah(103, 'العصر'),
  KidsSurah(105, 'الفيل'),
  KidsSurah(106, 'قريش'),
  KidsSurah(107, 'الماعون'),
  KidsSurah(110, 'النصر'),
  KidsSurah(109, 'الكافرون'),
  KidsSurah(111, 'المسد'),
];

/// A quiet, large-type reader for a child: one verse at a time, a big listen
/// button that recites the verse word by word, and a star for each listen.
class KidsReaderScreen extends StatefulWidget {
  final int initialSurahId;
  final WordAudioController? controller;
  final KidsProgressStore? store;
  final Future<List<Verse>> Function(int surahId)? loadVerses;

  const KidsReaderScreen({
    super.key,
    this.initialSurahId = 1,
    this.controller,
    this.store,
    this.loadVerses,
  });

  @override
  State<KidsReaderScreen> createState() => _KidsReaderScreenState();
}

class _KidsReaderScreenState extends State<KidsReaderScreen> {
  late final WordAudioController _player = widget.controller ?? wordAudioPlayer;
  late final KidsProgressStore _store = widget.store ?? KidsProgressStore.instance;

  late int _surahId = widget.initialSurahId;
  List<Verse> _verses = const [];
  int _index = 0;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _player.addListener(_onPlayerChanged);
    _store.addListener(_onPlayerChanged);
    _load();
  }

  @override
  void dispose() {
    _player.removeListener(_onPlayerChanged);
    _store.removeListener(_onPlayerChanged);
    _player.stop();
    super.dispose();
  }

  void _onPlayerChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await _store.ensureLoaded();
      final loader = widget.loadVerses ?? (id) => sl<QuranRepository>().getSurahVerses(id);
      final verses = await loader(_surahId);
      if (!mounted) return;
      setState(() {
        _verses = verses.where((v) => v.verseNumber > 0).toList();
        _index = 0;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'تعذر تحميل السورة';
        _loading = false;
      });
    }
  }

  Future<void> _selectSurah(int surahId) async {
    if (surahId == _surahId) return;
    await _player.stop();
    setState(() => _surahId = surahId);
    await _load();
  }

  Verse? get _verse => _index >= 0 && _index < _verses.length ? _verses[_index] : null;

  Future<void> _listen() async {
    final verse = _verse;
    if (verse == null) return;
    final words = WordAudioSource.splitVerse(verse.textUthmani);
    if (words.isEmpty) return;
    await _store.recordListen(_surahId, verse.verseNumber);
    await _player.start(
      WordAudioSource.urlsFor(
        surahId: _surahId,
        verseNumber: verse.verseNumber,
        wordCount: words.length,
      ),
    );
  }

  void _step(int delta) {
    final next = _index + delta;
    if (next < 0 || next >= _verses.length) return;
    _player.stop();
    setState(() => _index = next);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppTheme.darkSurface : AppTheme.lightSurface;
    final accent = isDark ? AppTheme.brightGold : AppTheme.forestGreen;
    final secondary = isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary;
    final verse = _verse;
    final stars = verse == null ? 0 : _store.starsFor(_surahId, verse.verseNumber);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: isDark ? AppTheme.darkBackground : AppTheme.lightBackground,
        appBar: AppBar(
          title: const Text(
            'وضع الأطفال',
            style: TextStyle(fontFamily: 'Amiri', fontWeight: FontWeight.bold),
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(left: 14),
              child: Center(
                child: Row(
                  children: [
                    const Icon(Icons.star_rounded, color: AppTheme.quranGold, size: 20),
                    const SizedBox(width: 4),
                    Text(
                      _arabicDigits(_store.totalStars),
                      style: const TextStyle(
                        fontFamily: 'Amiri',
                        fontWeight: FontWeight.bold,
                        color: AppTheme.quranGold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              SizedBox(
                height: 46,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  itemCount: kidsSurahs.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 6),
                  itemBuilder: (context, i) {
                    final surah = kidsSurahs[i];
                    final selected = surah.id == _surahId;
                    return ChoiceChip(
                      label: Text(
                        surah.name,
                        style: TextStyle(
                          fontFamily: 'Amiri',
                          color: selected ? (isDark ? AppTheme.forestGreen : Colors.white) : accent,
                        ),
                      ),
                      selected: selected,
                      selectedColor: accent,
                      backgroundColor: surface,
                      onSelected: (_) => _selectSurah(surah.id),
                    );
                  },
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Center(
                    child: _loading
                        ? CircularProgressIndicator(color: accent)
                        : _error != null
                            ? Text(
                                _error!,
                                style: TextStyle(fontFamily: 'Amiri', fontSize: 18, color: secondary),
                              )
                            : verse == null
                                ? Text(
                                    'لا توجد آيات في هذه السورة',
                                    style: TextStyle(fontFamily: 'Amiri', fontSize: 18, color: secondary),
                                  )
                                : Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: double.infinity,
                                        padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 18),
                                        decoration: BoxDecoration(
                                          color: surface,
                                          borderRadius: BorderRadius.circular(26),
                                          border: Border.all(
                                            color: (isDark ? AppTheme.brightGold : AppTheme.deepGold)
                                                .withValues(alpha: 0.45),
                                          ),
                                        ),
                                        child: Text(
                                          verse.textUthmani,
                                          textAlign: TextAlign.center,
                                          textDirection: TextDirection.rtl,
                                          style: TextStyle(
                                            fontFamily: 'Amiri Quran',
                                            fontSize: 30,
                                            height: 2.0,
                                            color: isDark
                                                ? AppTheme.darkTextPrimary
                                                : AppTheme.lightTextPrimary,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 18),
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          for (var i = 0; i < KidsProgressStore.maxStars; i++)
                                            Icon(
                                              i < stars ? Icons.star_rounded : Icons.star_border_rounded,
                                              size: 30,
                                              color: i < stars ? AppTheme.quranGold : secondary,
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 6, 18, 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    IconButton.filledTonal(
                      onPressed: _index > 0 ? () => _step(-1) : null,
                      icon: const Icon(Icons.chevron_right_rounded),
                      tooltip: 'الآية السابقة',
                    ),
                    SizedBox(
                      width: 92,
                      height: 92,
                      child: FloatingActionButton(
                        onPressed: verse == null ? null : _listen,
                        backgroundColor: accent,
                        child: Icon(
                          _player.isPlaying ? Icons.graphic_eq_rounded : Icons.play_arrow_rounded,
                          size: 40,
                          color: isDark ? AppTheme.forestGreen : Colors.white,
                        ),
                      ),
                    ),
                    IconButton.filledTonal(
                      onPressed: _index + 1 < _verses.length ? () => _step(1) : null,
                      icon: const Icon(Icons.chevron_left_rounded),
                      tooltip: 'الآية التالية',
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  verse == null
                      ? ''
                      : 'الآية ${_arabicDigits(verse.verseNumber)} من ${_arabicDigits(_verses.length)}',
                  style: TextStyle(fontFamily: 'Amiri', fontSize: 15, color: secondary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
