import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/di/service_locator.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/theme_cubit.dart';
import '../../../../core/widgets/load_problem_view.dart';
import '../../domain/entities/surah.dart';
import '../../domain/entities/verse.dart';
import '../bloc/surah_cubit.dart';
import '../bloc/surah_state.dart';
import '../bloc/verse_cubit.dart';
import '../bloc/verse_state.dart';
import '../bloc/tafsir_cubit.dart';
import '../bloc/bookmark_cubit.dart';
import '../bloc/bookmark_state.dart';
import '../bloc/reading_progress_cubit.dart';
import '../bloc/reading_progress_state.dart';
import '../bloc/audio_player_cubit.dart';
import '../bloc/audio_player_state.dart';
import '../../../mushaf/presentation/mushaf_reader_screen.dart';
import '../widgets/tafsir_display_widget.dart';
import '../widgets/ayah_share_launcher.dart';
import '../widgets/similar_verses_sheet.dart';
import '../widgets/word_by_word_sheet.dart';

class SurahReaderScreen extends StatefulWidget {
  final Surah surah;
  final int? initialVerseId;
  final bool isTab;
  final ValueChanged<Surah>? onSurahChanged;
  final VoidCallback? onSwitchToMushaf;

  const SurahReaderScreen({
    super.key,
    required this.surah,
    this.initialVerseId,
    this.isTab = false,
    this.onSurahChanged,
    this.onSwitchToMushaf,
  });

  @override
  State<SurahReaderScreen> createState() => _SurahReaderScreenState();
}

class _SurahReaderScreenState extends State<SurahReaderScreen> {
  final ScrollController _scrollController = ScrollController();
  int? _activeVerseId;
  double _fontSize = 24.0;
  bool _tajweedEnabled = true;

  /// Rows in the verse list currently on screen, basmalah header included, and
  /// whether it has one. Used to turn a scroll offset into a verse.
  int _listRowCount = 0;
  bool _listHasBasmalah = false;

  /// Waits for the reader to stop scrolling before the place is remembered.
  Timer? _progressSaveTimer;
  int? _lastSavedVerseNumber;

  @override
  void initState() {
    super.initState();
    _activeVerseId = widget.initialVerseId;
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final verseState = context.read<VerseCubit>().state;
      if (verseState is! VerseLoaded || verseState.verses.isEmpty || verseState.verses.first.surahId != widget.surah.id) {
        context.read<VerseCubit>().fetchVerses(widget.surah.id);
      }
    });
  }

  @override
  void didUpdateWidget(SurahReaderScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.surah.id != widget.surah.id) {
      _activeVerseId = widget.initialVerseId;
      context.read<VerseCubit>().fetchVerses(widget.surah.id);
    }
  }

  /// The height of one row of the verse list, measured from what is on screen
  /// rather than guessed: verse cards differ in height, so the old fixed
  /// number put long jumps well off target.
  double _rowExtent() {
    if (!_scrollController.hasClients || _listRowCount <= 0) return 120.0;
    final position = _scrollController.position;
    final extent = (position.maxScrollExtent + position.viewportDimension) / _listRowCount;
    return (extent.isFinite && extent > 1) ? extent : 120.0;
  }

  /// The row the reader is looking at.
  int _rowAtOffset(double offset) {
    if (_listRowCount <= 0) return 0;
    return (offset / _rowExtent()).floor().clamp(0, _listRowCount - 1);
  }

  void _jumpToRow(int listIndex) {
    if (!_scrollController.hasClients) return;
    final target = (listIndex * _rowExtent()).clamp(0.0, _scrollController.position.maxScrollExtent);
    _scrollController.animateTo(
      target,
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeInOut,
    );
  }

  void _scrollToInitialVerse(List<Verse> verses) {
    if (_activeVerseId == null) return;
    final index = verses.indexWhere((v) => v.id == _activeVerseId || v.verseNumber == _activeVerseId);
    if (index > 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _jumpToRow(_listHasBasmalah ? index + 1 : index);
        }
      });
    }
  }

  void _scrollToVerseNumber(int verseNumber, List<Verse> verses, bool showBasmalah) {
    final index = verses.indexWhere((v) => v.verseNumber == verseNumber);
    if (index >= 0 && _scrollController.hasClients) {
      _jumpToRow(showBasmalah ? index + 1 : index);
    }
  }

  /// The verse the reader has in hand: the one they tapped, or failing that
  /// the verse they were opened at.
  int? _currentVerseNumber() {
    final wanted = _activeVerseId;
    if (wanted == null) return null;
    final verseState = context.read<VerseCubit>().state;
    if (verseState is! VerseLoaded) return wanted;
    for (final verse in verseState.verses) {
      if (verse.id == wanted || verse.verseNumber == wanted) return verse.verseNumber;
    }
    return wanted;
  }

  /// Scrolling counts as reading: once the reader settles, the verse in front
  /// of them is remembered, so متابعة resumes there even if nothing was tapped.
  void _onScroll() {
    _progressSaveTimer?.cancel();
    _progressSaveTimer = Timer(const Duration(milliseconds: 700), _rememberVisibleVerse);
  }

  void _rememberVisibleVerse() {
    if (!mounted || !_scrollController.hasClients) return;
    final verseState = context.read<VerseCubit>().state;
    if (verseState is! VerseLoaded || verseState.verses.isEmpty) return;
    var row = _rowAtOffset(_scrollController.position.pixels);
    if (_listHasBasmalah) row -= 1;
    if (row < 0 || row >= verseState.verses.length) return;
    final verse = verseState.verses[row];
    if (_lastSavedVerseNumber == verse.verseNumber) return;
    _lastSavedVerseNumber = verse.verseNumber;
    _saveProgress(verse.verseNumber);
  }

  void _saveProgress(int verseId) {
    context.read<ReadingProgressCubit>().saveReadingProgress(
          'default_user',
          widget.surah.id,
          verseId,
        );
  }

  @override
  void dispose() {
    _progressSaveTimer?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  bool _isCombiningMark(int code) {
    return (code >= 0x0610 && code <= 0x061A) ||
           (code >= 0x064B && code <= 0x065F) ||
           (code == 0x0670) ||
           (code >= 0x06D6 && code <= 0x06DC) ||
           (code >= 0x06DF && code <= 0x06E8) ||
           (code >= 0x06EA && code <= 0x06ED);
  }

  List<String> _extractClusters(String word) {
    final clusters = <String>[];
    final runes = word.runes.toList();
    int i = 0;
    while (i < runes.length) {
      final buffer = StringBuffer(String.fromCharCode(runes[i]));
      i++;
      while (i < runes.length && _isCombiningMark(runes[i])) {
        buffer.writeCharCode(runes[i]);
        i++;
      }
      clusters.add(buffer.toString());
    }
    return clusters;
  }

  Color? _getClusterTajweedColor(String cluster, bool isEndOfWord) {
    if (cluster.isEmpty) return null;
    final firstChar = cluster.characters.first;

    // 1. Madd: wavy mark, maddah mark, or Alef with Maddah
    if (cluster.contains('\u0653') || cluster.contains('~') || cluster.contains('آ')) {
      return AppTheme.tajweedMad;
    }

    // 2. Ghunnah: Noon or Meem with Shaddah (ّ)
    if ((firstChar == 'ن' || firstChar == 'م') && cluster.contains('\u0651')) {
      return AppTheme.tajweedGhunnah;
    }

    // 3. Qalqalah: قطبجد with Sukun or at end of word (Waqf)
    if (const ['ق', 'ط', 'ب', 'ج', 'د'].contains(firstChar)) {
      if (cluster.contains('\u0652') || cluster.contains('\u06E1') || isEndOfWord) {
        return AppTheme.tajweedQalqalah;
      }
    }

    return null;
  }

  TextSpan _buildTajweedText(String text, TextStyle baseStyle) {
    if (!_tajweedEnabled) {
      return TextSpan(text: text, style: baseStyle);
    }

    final spans = <TextSpan>[];
    final normalBuffer = StringBuffer();

    final words = text.split(' ');
    for (int w = 0; w < words.length; w++) {
      final word = words[w];
      final clusters = _extractClusters(word);

      for (int c = 0; c < clusters.length; c++) {
        final cluster = clusters[c];
        final isEndOfWord = (c == clusters.length - 1);
        final color = _getClusterTajweedColor(cluster, isEndOfWord);

        if (color != null) {
          if (normalBuffer.isNotEmpty) {
            spans.add(TextSpan(text: normalBuffer.toString(), style: baseStyle));
            normalBuffer.clear();
          }
          spans.add(
            TextSpan(
              text: cluster,
              style: baseStyle.copyWith(
                color: color,
                fontWeight: FontWeight.bold,
              ),
            ),
          );
        } else {
          normalBuffer.write(cluster);
        }
      }

      if (w < words.length - 1) {
        normalBuffer.write(' ');
      }
    }

    if (normalBuffer.isNotEmpty) {
      spans.add(TextSpan(text: normalBuffer.toString(), style: baseStyle));
    }

    return TextSpan(children: spans);
  }


  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final showBasmalah = widget.surah.id != 1 && widget.surah.id != 9;
    _listHasBasmalah = showBasmalah;
    final readingState = context.watch<ReadingProgressCubit>().state;
    final savedProgress = (readingState is ReadingProgressLoaded) ? readingState.readingProgress : null;
    final hasStopInThisSurah = savedProgress != null && savedProgress.lastSurahId == widget.surah.id;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: isDark ? AppTheme.darkBackground : AppTheme.lightBackground,
        appBar: AppBar(
          leading: widget.isTab
              ? IconButton(
                  icon: const Icon(Icons.list_alt),
                  tooltip: 'قائمة السور',
                  onPressed: () => _openSurahPicker(context),
                )
              : null,
          title: InkWell(
            onTap: () => _openSurahPicker(context),
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      'سورة ${widget.surah.nameAr}',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.arrow_drop_down,
                    color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            if (hasStopInThisSurah)
              IconButton(
                icon: const Icon(Icons.flag_rounded),
                tooltip: 'الانتقال لفاصل القراءة (الآية ${savedProgress.lastVerseId})',
                color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
                onPressed: () {
                  final vState = context.read<VerseCubit>().state;
                  if (vState is VerseLoaded) {
                    _scrollToVerseNumber(savedProgress.lastVerseId, vState.verses, showBasmalah);
                    setState(() {
                      _activeVerseId = savedProgress.lastVerseId;
                    });
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('تم الانتقال إلى فاصل القراءة (الآية ${savedProgress.lastVerseId}) 🔖'),
                        duration: const Duration(seconds: 1),
                      ),
                    );
                  }
                },
              ),
            IconButton(
              icon: const Icon(Icons.auto_stories_rounded),
              tooltip: 'عرض المصحف (صفحات)',
              onPressed: widget.onSwitchToMushaf ??
                  () {
                    final verseNumber = _currentVerseNumber();
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => MushafReaderScreen(
                          initialSurahId: widget.surah.id,
                          // Opens on the page of the verse being read, not the
                          // first page of the surah.
                          initialVerseKey:
                              verseNumber == null ? null : '${widget.surah.id}:$verseNumber',
                        ),
                      ),
                    );
                  },
            ),
            IconButton(
              icon: const Icon(Icons.format_size),
              tooltip: 'الخط والتجويد',
              onPressed: () => _openDisplaySettings(context),
            ),
            IconButton(
              icon: Icon(isDark ? Icons.light_mode : Icons.dark_mode),
              tooltip: isDark ? 'الوضع النهاري' : 'الوضع الليلي',
              onPressed: () => context.read<ThemeCubit>().toggleTheme(),
            ),
          ],
        ),
        body: Column(
          children: [
            // Top Margin Info (الجزء ورقم الصفحة والسورة)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              color: isDark ? AppTheme.darkSurface : const Color(0xFFF2EBDC),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      _getJuzName(widget.surah.id),
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'سورة ${widget.surah.nameAr} - ${widget.surah.revelationType}',
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Verses List in Islamic Margin Container
            Expanded(
              child: BlocConsumer<VerseCubit, VerseState>(
                listener: (context, state) {
                  if (state is VerseLoaded) {
                    _scrollToInitialVerse(state.verses);
                  }
                },
                builder: (context, state) {
                  if (state is VerseLoading || state is VerseInitial) {
                    return const Center(child: CircularProgressIndicator());
                  } else if (state is VerseError) {
                    // The exception text is not shown: it tells a reader
                    // nothing they can act on, and the retry is what helps.
                    return LoadProblemView(
                      title: 'تعذر فتح سورة ${widget.surah.nameAr}',
                      hint: 'آيات السورة محفوظة داخل التطبيق، فإن تكرر هذا فأعد تشغيله.',
                      onRetry: () => context.read<VerseCubit>().fetchVerses(widget.surah.id),
                    );
                  } else if (state is VerseLoaded) {
                    final verses = state.verses;
                    _listRowCount = showBasmalah ? verses.length + 1 : verses.length;

                    return Container(
                      margin: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: (isDark ? AppTheme.brightGold : AppTheme.deepGold).withOpacity(0.6),
                          width: 2.0,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.04),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: BlocConsumer<AudioPlayerCubit, AudioPlayerState>(
                        listenWhen: (prev, curr) =>
                            (curr.isPlaying && (curr.verseNumber != prev.verseNumber || curr.surahId != prev.surahId)) ||
                            (curr.playbackError != null && curr.playbackError != prev.playbackError),
                        listener: (context, audioState) {
                          if (audioState.playbackError != null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  audioState.playbackError!,
                                  style: const TextStyle(fontFamily: 'Amiri'),
                                ),
                                action: SnackBarAction(
                                  label: 'إعادة المحاولة',
                                  onPressed: context.read<AudioPlayerCubit>().retryPlayback,
                                ),
                              ),
                            );
                            return;
                          }
                          if (audioState.isPlaying && audioState.surahId == widget.surah.id) {
                            _scrollToVerseNumber(audioState.verseNumber, verses, showBasmalah);
                          } else if (audioState.isPlaying && audioState.surahId != widget.surah.id) {
                            if (widget.onSurahChanged != null) {
                              final sState = context.read<SurahCubit>().state;
                              if (sState is SurahLoaded) {
                                final nextSurah = sState.surahs.firstWhere(
                                  (s) => s.id == audioState.surahId,
                                  orElse: () => widget.surah,
                                );
                                if (nextSurah.id != widget.surah.id) {
                                  widget.onSurahChanged!(nextSurah);
                                }
                              }
                            }
                          }
                        },
                        builder: (context, audioState) {
                          return ListView.builder(
                            controller: _scrollController,
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
                            itemCount: showBasmalah ? verses.length + 1 : verses.length,
                            itemBuilder: (context, index) {
                              // Decorative Basmalah header
                              if (showBasmalah && index == 0) {
                                return Container(
                                  margin: const EdgeInsets.only(bottom: 20, top: 4),
                                  padding: const EdgeInsets.symmetric(vertical: 16),
                                  decoration: BoxDecoration(
                                    color: (isDark ? AppTheme.darkSurfaceElevated : const Color(0xFFF7F2E2)),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: (isDark ? AppTheme.brightGold : AppTheme.deepGold).withOpacity(0.4),
                                    ),
                                  ),
                                  child: Text(
                                    'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
                                      fontSize: 22,
                                      fontWeight: FontWeight.bold,
                                      fontFamilyFallback: AppTheme.arabicFontFallback,
                                    ),
                                  ),
                                );
                              }

                              final verse = showBasmalah ? verses[index - 1] : verses[index];
                              final isSelected = _activeVerseId == verse.id || _activeVerseId == verse.verseNumber;
                              final isReciting = audioState.isPlaying &&
                                  audioState.surahId == widget.surah.id &&
                                  audioState.verseNumber == verse.verseNumber;
                              final isPausedHere = !audioState.isPlaying &&
                                  audioState.surahId == widget.surah.id &&
                                  audioState.verseNumber == verse.verseNumber;
                              final isHighlighted = isSelected || isReciting;
                              final isThisVerseReadingStop = savedProgress != null &&
                                  savedProgress.lastSurahId == widget.surah.id &&
                                  savedProgress.lastVerseId == verse.verseNumber;

                              final baseTextStyle = TextStyle(
                                color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
                                fontSize: _fontSize,
                                height: 2.2,
                                fontWeight: FontWeight.w600,
                                fontFamilyFallback: AppTheme.arabicFontFallback,
                              );

                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  // Floating Verse Action Bar when active
                                  if (isSelected)
                                    Container(
                                      margin: const EdgeInsets.only(bottom: 8),
                                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: (isDark ? AppTheme.darkSurfaceElevated : const Color(0xFFEFE8D6)),
                                        borderRadius: BorderRadius.circular(22),
                                        border: Border.all(
                                          color: (isDark ? AppTheme.brightGold : AppTheme.deepGold),
                                          width: 1.2,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withOpacity(0.12),
                                            blurRadius: 8,
                                            offset: const Offset(0, 2),
                                          ),
                                        ],
                                      ),
                                      child: SingleChildScrollView(
                                        scrollDirection: Axis.horizontal,
                                        physics: const BouncingScrollPhysics(),
                                        child: Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                          children: [
                                            // 1. استماع / إيقاف / استئناف
                                            _buildFloatingAction(
                                              icon: isReciting
                                                  ? Icons.pause_circle_filled
                                                  : (isPausedHere ? Icons.play_circle_filled : Icons.headphones),
                                              label: isReciting
                                                  ? 'إيقاف'
                                                  : (isPausedHere ? 'استئناف' : 'استماع'),
                                              isDark: isDark,
                                              onTap: () {
                                                final cubit = context.read<AudioPlayerCubit>();
                                                if (isReciting || isPausedHere) {
                                                  cubit.togglePlayPause();
                                                  ScaffoldMessenger.of(context).showSnackBar(
                                                    SnackBar(
                                                      content: Text(isReciting ? 'تم إيقاف التلاوة مؤقتاً' : 'تم استئناف التلاوة'),
                                                      duration: const Duration(seconds: 1),
                                                    ),
                                                  );
                                                } else {
                                                  cubit.playVerse(
                                                    surahId: widget.surah.id,
                                                    verseNumber: verse.verseNumber,
                                                    surahName: 'سورة ${widget.surah.nameAr}',
                                                    verseText: verse.textUthmani,
                                                  );
                                                  ScaffoldMessenger.of(context).showSnackBar(
                                                    SnackBar(
                                                      content: Text('جاري تشغيل تلاوة الآية (${verse.verseNumber}) بصوت ${cubit.state.currentReciter.name}...'),
                                                      duration: const Duration(seconds: 2),
                                                    ),
                                                  );
                                                }
                                              },
                                            ),
                                            // 2. تفسير
                                            _buildFloatingAction(
                                              icon: Icons.menu_book,
                                              label: 'تفسير',
                                              isDark: isDark,
                                              onTap: () {
                                                _openTafsirSheet(context, verse, widget.surah);
                                              },
                                            ),
                                            // 3. فاصل القراءة (موضع وقوفي)
                                            _buildFloatingAction(
                                              icon: isThisVerseReadingStop ? Icons.flag_rounded : Icons.flag_outlined,
                                              label: isThisVerseReadingStop ? 'موضع وقوفك' : 'فاصل القراءة',
                                              isDark: isDark,
                                              onTap: () {
                                                context.read<ReadingProgressCubit>().saveReadingProgress(
                                                      'default_user',
                                                      widget.surah.id,
                                                      verse.verseNumber,
                                                    );
                                                ScaffoldMessenger.of(context).showSnackBar(
                                                  SnackBar(
                                                    content: Text('تم تثبيت فاصل القراءة عند الآية (${verse.verseNumber}) من سورة ${widget.surah.nameAr} 🔖'),
                                                    duration: const Duration(seconds: 2),
                                                  ),
                                                );
                                              },
                                            ),
                                            // 4. حفظ
                                            BlocBuilder<BookmarkCubit, BookmarkState>(
                                              builder: (context, bState) {
                                                final isBookmarked = bState is BookmarksLoaded &&
                                                    bState.bookmarks.any((b) => b.verseId == verse.id);
                                                return _buildFloatingAction(
                                                  icon: isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                                                  label: isBookmarked ? 'محفوظ' : 'حفظ',
                                                  isDark: isDark,
                                                  onTap: () async {
                                                    final bCubit = context.read<BookmarkCubit>();
                                                    if (isBookmarked) {
                                                      await bCubit.removeBookmark('default_user', verse.id);
                                                      if (context.mounted) {
                                                        ScaffoldMessenger.of(context).showSnackBar(
                                                          const SnackBar(content: Text('تمت إزالة الآية من العلامات المرجعية')),
                                                        );
                                                      }
                                                    } else {
                                                      await bCubit.addBookmark('default_user', verse.id);
                                                      if (context.mounted) {
                                                        ScaffoldMessenger.of(context).showSnackBar(
                                                          const SnackBar(content: Text('تم حفظ الآية في العلامات المرجعية')),
                                                        );
                                                      }
                                                    }
                                                  },
                                                );
                                              },
                                            ),
                                            // 5. كلمة بكلمة
                                            _buildFloatingAction(
                                              icon: Icons.graphic_eq_rounded,
                                              label: 'كلمة بكلمة',
                                              isDark: isDark,
                                              onTap: () async {
                                                final audioCubit = context.read<AudioPlayerCubit>();
                                                if (audioCubit.state.isPlaying) {
                                                  await audioCubit.togglePlayPause();
                                                }
                                                if (!context.mounted) return;
                                                showWordByWord(
                                                  context,
                                                  verseText: verse.textUthmani,
                                                  surahNameAr: widget.surah.nameAr,
                                                  surahId: widget.surah.id,
                                                  verseNumber: verse.verseNumber,
                                                );
                                              },
                                            ),
                                            // 6. متشابهات
                                            _buildFloatingAction(
                                              icon: Icons.compare_arrows_rounded,
                                              label: 'متشابهات',
                                              isDark: isDark,
                                              onTap: () {
                                                showSimilarVerses(
                                                  context,
                                                  verseText: verse.textUthmani,
                                                  surahNameAr: widget.surah.nameAr,
                                                  verseNumber: verse.verseNumber,
                                                  surahId: widget.surah.id,
                                                  onPlay: (similar) {
                                                    context.read<AudioPlayerCubit>().playVerse(
                                                          surahId: similar.surahId,
                                                          verseNumber: similar.verseNumber,
                                                          surahName: 'سورة ${similar.surahNameAr}',
                                                          verseText: similar.text,
                                                        );
                                                  },
                                                );
                                              },
                                            ),
                                            // 7. مشاركة
                                            _buildFloatingAction(
                                              icon: Icons.share,
                                              label: 'مشاركة',
                                              isDark: isDark,
                                              onTap: () {
                                                showAyahShare(context, verse, widget.surah);
                                              },
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),

                                  // Verse Card
                                  GestureDetector(
                                    onTap: () {
                                      setState(() {
                                        _activeVerseId = (_activeVerseId == verse.id) ? null : verse.id;
                                      });
                                      if (_activeVerseId != null) {
                                        // The reading stop is stored as the
                                        // verse number everywhere else (the flag
                                        // action, the index, the jump), so the
                                        // tap path stores it the same way
                                        // instead of the global ayah id.
                                        _saveProgress(verse.verseNumber);
                                      }
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                      margin: const EdgeInsets.only(bottom: 8),
                                      decoration: BoxDecoration(
                                        color: isHighlighted
                                            ? (isDark
                                                ? AppTheme.darkSurfaceElevated
                                                : const Color(0xFFF3E7CC))
                                            : Colors.transparent,
                                        borderRadius: BorderRadius.circular(16),
                                        border: isHighlighted
                                            ? Border.all(
                                                color: (isDark ? AppTheme.brightGold : AppTheme.deepGold),
                                                width: isReciting ? 1.8 : 1.4,
                                              )
                                            : (isThisVerseReadingStop
                                                ? Border.all(
                                                    color: (isDark ? AppTheme.brightGold : AppTheme.deepGold).withOpacity(0.7),
                                                    width: 1.2,
                                                  )
                                                : null),
                                      ),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.stretch,
                                        children: [
                                          if (isThisVerseReadingStop)
                                            Padding(
                                              padding: const EdgeInsets.only(bottom: 8),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Flexible(
                                                    child: Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                                    decoration: BoxDecoration(
                                                      color: (isDark ? AppTheme.brightGold : AppTheme.deepGold).withOpacity(0.18),
                                                      borderRadius: BorderRadius.circular(8),
                                                      border: Border.all(
                                                        color: (isDark ? AppTheme.brightGold : AppTheme.deepGold).withOpacity(0.7),
                                                        width: 1,
                                                      ),
                                                    ),
                                                    child: Row(
                                                      mainAxisSize: MainAxisSize.min,
                                                      children: [
                                                        Icon(
                                                          Icons.flag_rounded,
                                                          size: 13,
                                                          color: isDark ? AppTheme.brightGold : AppTheme.deepGold,
                                                        ),
                                                        const SizedBox(width: 4),
                                                        Flexible(
                                                          child: Text(
                                                            'فاصل القراءة (موضع وقوفك الحالي)',
                                                            overflow: TextOverflow.ellipsis,
                                                            style: TextStyle(
                                                              fontSize: 11,
                                                              fontWeight: FontWeight.bold,
                                                              color: isDark ? AppTheme.brightGold : AppTheme.deepGold,
                                                            ),
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          RichText(
                                            textAlign: TextAlign.justify,
                                            textDirection: TextDirection.rtl,
                                            text: TextSpan(
                                              children: [
                                                _buildTajweedText(verse.textUthmani, baseTextStyle),
                                                WidgetSpan(
                                                  alignment: PlaceholderAlignment.middle,
                                                  child: Container(
                                                    margin: const EdgeInsets.only(right: 6, left: 6),
                                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                                    decoration: BoxDecoration(
                                                      shape: BoxShape.circle,
                                                      border: Border.all(
                                                        color: isReciting
                                                            ? (isDark ? AppTheme.brightGold : AppTheme.forestGreen)
                                                            : (isDark ? AppTheme.brightGold : AppTheme.deepGold),
                                                        width: isReciting ? 1.6 : 1.2,
                                                      ),
                                                      color: isReciting
                                                          ? (isDark ? AppTheme.forestGreen.withOpacity(0.5) : const Color(0xFFE2D5B5))
                                                          : (isDark ? AppTheme.darkSurfaceElevated : const Color(0xFFF5EEDB)),
                                                    ),
                                                    child: Row(
                                                      mainAxisSize: MainAxisSize.min,
                                                      children: [
                                                        if (isReciting)
                                                          Padding(
                                                            padding: const EdgeInsets.only(left: 3),
                                                            child: Icon(
                                                              Icons.volume_up,
                                                              size: 13,
                                                              color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
                                                            ),
                                                          ),
                                                        Text(
                                                          '${verse.verseNumber}',
                                                          style: TextStyle(
                                                            fontSize: 12,
                                                            fontWeight: FontWeight.bold,
                                                            color: isDark ? AppTheme.brightGold : AppTheme.deepGold,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            },
                          );
                        },
                      ),
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
            ),

            // Bottom Tajweed & Action Toolbar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
                border: Border(
                  top: BorderSide(
                    color: (isDark ? AppTheme.quranGold : AppTheme.lightCardBorder).withOpacity(0.4),
                  ),
                ),
              ),
              child: SafeArea(
                top: false,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Tajweed legend dots. They shrink instead of pushing the
                    // buttons off a narrow screen.
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: Row(
                          children: [
                            _buildDot('مد', AppTheme.tajweedMad),
                            const SizedBox(width: 8),
                            _buildDot('غنة', AppTheme.tajweedGhunnah),
                            const SizedBox(width: 8),
                            _buildDot('قلقلة', AppTheme.tajweedQalqalah),
                          ],
                        ),
                      ),
                    ),

                    // Quick Action Icons (Aa, Tajweed, Day/Night)
                    Row(
                      children: [
                        // Font Size (Aa)
                        IconButton(
                          icon: const Text('Aa', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          tooltip: 'تغيير حجم الخط',
                          onPressed: () {
                            setState(() {
                              _fontSize = (_fontSize >= 32.0) ? 20.0 : _fontSize + 4.0;
                            });
                          },
                        ),
                        // Tajweed Toggle (AT)
                        IconButton(
                          icon: Text(
                            'تجويد',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: _tajweedEnabled
                                  ? (isDark ? AppTheme.brightGold : AppTheme.forestGreen)
                                  : Colors.grey,
                            ),
                          ),
                          tooltip: 'تشغيل/إيقاف التجويد',
                          onPressed: () {
                            setState(() {
                              _tajweedEnabled = !_tajweedEnabled;
                            });
                          },
                        ),
                        // Day / Night Switch
                        IconButton(
                          icon: Icon(
                            isDark ? Icons.light_mode : Icons.dark_mode,
                            size: 20,
                            color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
                          ),
                          tooltip: 'التبديل بين النهاري والليلي',
                          onPressed: () {
                            context.read<ThemeCubit>().toggleTheme();
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFloatingAction({
    required IconData icon,
    required String label,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Row(
          children: [
            Icon(
              icon,
              size: 16,
              color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDot(String label, Color color) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        ),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
      ],
    );
  }

  String _getJuzName(int surahId) {
    if (surahId == 1) return 'الجزء الأول';
    if (surahId == 2) return 'الجزء الأول والثاني والثالث';
    if (surahId == 3) return 'الجزء الثالث والرابع';
    if (surahId == 4) return 'الجزء الرابع والخامس';
    if (surahId == 5) return 'الجزء السادس';
    if (surahId == 6) return 'الجزء السابع';
    if (surahId == 7) return 'الجزء الثامن والتاسع';
    if (surahId == 8 || surahId == 9) return 'الجزء العاشر';
    if (surahId == 10 || surahId == 11) return 'الجزء الحادي عشر';
    if (surahId == 12) return 'الجزء الثاني عشر والثالث عشر';
    if (surahId == 13 || surahId == 14) return 'الجزء الثالث عشر';
    if (surahId == 15 || surahId == 16) return 'الجزء الرابع عشر';
    if (surahId == 17 || surahId == 18) return 'الجزء الخامس عشر';
    if (surahId == 19 || surahId == 20) return 'الجزء السادس عشر';
    if (surahId == 21 || surahId == 22) return 'الجزء السابع عشر';
    if (surahId == 23 || surahId == 24) return 'الجزء الثامن عشر';
    if (surahId == 25 || surahId == 26 || surahId == 27) return 'الجزء التاسع عشر';
    if (surahId == 28 || surahId == 29) return 'الجزء العشرون';
    if (surahId >= 30 && surahId <= 32) return 'الجزء الحادي والعشرون';
    if (surahId >= 33 && surahId <= 35) return 'الجزء الثاني والعشرون';
    if (surahId >= 36 && surahId <= 38) return 'الجزء الثالث والعشرون';
    if (surahId >= 39 && surahId <= 41) return 'الجزء الرابع والعشرون';
    if (surahId >= 42 && surahId <= 45) return 'الجزء الخامس والعشرون';
    if (surahId >= 46 && surahId <= 50) return 'الجزء السادس والعشرون';
    if (surahId >= 51 && surahId <= 57) return 'الجزء السابع والعشرون';
    if (surahId >= 58 && surahId <= 66) return 'الجزء الثامن والعشرون';
    if (surahId >= 67 && surahId <= 77) return 'الجزء التاسع والعشرون (تبارك)';
    return 'الجزء الثلاثون (عمّ)';
  }

  void _openSurahPicker(BuildContext context) {
    final surahState = context.read<SurahCubit>().state;
    if (surahState is! SurahLoaded) return;
    final allSurahs = surahState.surahs;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        String filter = '';
        return StatefulBuilder(
          builder: (context, setModalState) {
            final filtered = filter.isEmpty
                ? allSurahs
                : allSurahs.where((s) => s.nameAr.contains(filter) || s.id.toString() == filter).toList();

            return Container(
              height: MediaQuery.of(context).size.height * 0.75,
              decoration: BoxDecoration(
                color: isDark ? AppTheme.darkBackground : AppTheme.lightBackground,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 10, bottom: 6),
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.withOpacity(0.4),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'اختيار سورة للقراءة',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    child: TextField(
                      onChanged: (val) => setModalState(() => filter = val.trim()),
                      decoration: InputDecoration(
                        hintText: 'ابحث باسم السورة أو رقمها...',
                        prefixIcon: const Icon(Icons.search),
                        filled: true,
                        fillColor: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: ListView.builder(
                      itemCount: filtered.length,
                      itemBuilder: (context, idx) {
                        final s = filtered[idx];
                        final isCurrent = s.id == widget.surah.id;
                        return ListTile(
                          selected: isCurrent,
                          selectedTileColor: (isDark ? AppTheme.brightGold : AppTheme.deepGold).withOpacity(0.12),
                          leading: CircleAvatar(
                            backgroundColor: isCurrent
                                ? (isDark ? AppTheme.brightGold : AppTheme.deepGold)
                                : (isDark ? AppTheme.darkSurfaceElevated : const Color(0xFFF0E8D7)),
                            foregroundColor: isCurrent
                                ? Colors.black
                                : (isDark ? AppTheme.brightGold : AppTheme.forestGreen),
                            child: Text('${s.id}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                          ),
                          title: Text(
                            'سورة ${s.nameAr}',
                            style: TextStyle(
                              fontWeight: isCurrent ? FontWeight.bold : FontWeight.w600,
                              color: isDark ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary,
                            ),
                          ),
                          subtitle: Text(
                            '${s.revelationType} • ${s.totalVerses} آية',
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary,
                            ),
                          ),
                          onTap: () {
                            Navigator.pop(ctx);
                            if (widget.onSurahChanged != null) {
                              widget.onSurahChanged!(s);
                            } else {
                              Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => MultiBlocProvider(
                                    providers: [
                                      BlocProvider(create: (_) => sl<VerseCubit>()..fetchVerses(s.id)),
                                      BlocProvider.value(value: sl<BookmarkCubit>()),
                                      BlocProvider.value(value: sl<ReadingProgressCubit>()),
                                    ],
                                    child: SurahReaderScreen(surah: s),
                                  ),
                                ),
                              );
                            }
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _openDisplaySettings(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: BoxDecoration(
                color: isDark ? AppTheme.darkBackground : AppTheme.lightBackground,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.withOpacity(0.4),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Text(
                    'خيارات القراءة والتجويد',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Font Size Slider
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('حجم الخط:', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                      Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.remove_circle_outline),
                            onPressed: () {
                              if (_fontSize > 18) {
                                setState(() => _fontSize -= 2);
                                setSheetState(() {});
                              }
                            },
                          ),
                          Text('${_fontSize.toInt()}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          IconButton(
                            icon: const Icon(Icons.add_circle_outline),
                            onPressed: () {
                              if (_fontSize < 38) {
                                setState(() => _fontSize += 2);
                                setSheetState(() {});
                              }
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                  const Divider(),
                  // Tajweed Toggle
                  SwitchListTile(
                    title: const Text('المصحف المعلم (التجويد الملون)', style: TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: const Text('تلوين الحروف وفق أحكام المد والغنة والقلقلة'),
                    value: _tajweedEnabled,
                    activeColor: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
                    onChanged: (val) {
                      setState(() => _tajweedEnabled = val);
                      setSheetState(() {});
                    },
                  ),
                  const SizedBox(height: 10),
                  // Color guide
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildTajweedLegendDot('مَدّ (أحمر)', AppTheme.tajweedMad),
                      const SizedBox(width: 14),
                      _buildTajweedLegendDot('غُنّة (سماوي)', AppTheme.tajweedGhunnah),
                      const SizedBox(width: 14),
                      _buildTajweedLegendDot('قَلْقَلة (أخضر)', AppTheme.tajweedQalqalah),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildTajweedLegendDot(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        ),
        const SizedBox(width: 5),
        Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
      ],
    );
  }

  void _openTafsirSheet(BuildContext context, Verse verse, Surah surah) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (bottomSheetContext) => BlocProvider<TafsirCubit>(
        create: (context) => sl<TafsirCubit>()..fetchTafsirSources(
          autoLoadVerseId: verse.id,
          surahId: surah.id,
          verseNumber: verse.verseNumber,
        ),
        child: TafsirDisplayWidget(verse: verse, surah: surah),
      ),
    );
  }
}
