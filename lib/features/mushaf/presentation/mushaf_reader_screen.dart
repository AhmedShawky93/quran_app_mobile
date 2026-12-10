import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/di/service_locator.dart';
import '../../../core/theme/app_theme.dart';
import '../../quran/data/datasources/tadabbur_notes_store.dart';
import '../../quran/data/datasources/wird_plan.dart';
import '../../quran/domain/entities/surah.dart';
import '../../quran/domain/entities/verse.dart';
import '../../quran/domain/entities/recitation_range.dart';
import '../../quran/domain/repositories/quran_repository.dart';
import '../../quran/presentation/bloc/audio_player_cubit.dart';
import '../../quran/presentation/bloc/bookmark_cubit.dart';
import '../../quran/presentation/bloc/reading_progress_cubit.dart';
import '../../quran/presentation/bloc/surah_cubit.dart';
import '../../quran/presentation/bloc/surah_state.dart';
import '../../quran/presentation/bloc/tafsir_cubit.dart';
import '../../quran/presentation/widgets/ayah_share_launcher.dart';
import '../../quran/presentation/widgets/similar_verses_sheet.dart';
import '../../quran/presentation/widgets/word_by_word_sheet.dart';
import '../../quran/presentation/widgets/tafsir_display_widget.dart';
import '../data/mushaf_bookmarks_store.dart';
import '../../halaqa/presentation/halaqa_screen.dart';
import '../../kids/presentation/kids_reader_screen.dart';
import '../data/mushaf_repository.dart';
import '../domain/mushaf_models.dart';
import 'mushaf_page_widget.dart';
import 'mushaf_zoom.dart';

/// The 604-page mushaf reader. Swipe (or use the arrows) to turn pages; tap any
/// word to reach tafsir, recitation, bookmark, reading mark and share.
class MushafReaderScreen extends StatefulWidget {
  final int? initialPage;
  final int? initialSurahId;
  final bool isTab;
  final VoidCallback? onSwitchToVerses;

  /// Where a page comes from. Defaults to the bundled mushaf; tests pass their
  /// own to exercise the failure path.
  final Future<MushafPage> Function(int page)? loadPage;

  const MushafReaderScreen({
    super.key,
    this.initialPage,
    this.initialSurahId,
    this.isTab = false,
    this.onSwitchToVerses,
    this.loadPage,
  });

  @override
  State<MushafReaderScreen> createState() => _MushafReaderScreenState();
}

class _MushafReaderScreenState extends State<MushafReaderScreen> {
  final MushafRepository _repo = MushafRepository.instance;
  final Map<int, Future<MushafPage>> _pageFutures = {};

  final MushafBookmarksStore _bookmarks = MushafBookmarksStore.instance;
  final MushafZoomController _zoom = MushafZoomController();

  MushafIndex? _index;
  PageController? _controller;
  int _page = 1;
  String? _highlightVerseKey;
  bool _pageTurnLocked = false;
  bool _indexFailed = false;

  @override
  void initState() {
    super.initState();
    _bookmarks.addListener(_onBookmarksChanged);
    _bootstrap();
  }

  void _onBookmarksChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _bootstrap() async {
    if (mounted) setState(() => _indexFailed = false);
    await _bookmarks.ensureLoaded();
    MushafIndex index;
    try {
      index = await _repo.index();
    } catch (_) {
      if (!mounted) return;
      setState(() => _indexFailed = true);
      return;
    }
    var start = widget.initialPage ?? _bookmarks.lastPage ?? 1;
    if (widget.initialSurahId != null) {
      start = index.surahById(widget.initialSurahId!).startPage;
    }
    start = start.clamp(1, index.pages);
    if (!mounted) return;
    setState(() {
      _index = index;
      _page = start;
      _controller = PageController(initialPage: start - 1);
    });
  }

  /// Drops the cached failure and asks for the page again.
  void _retryPage(int number) {
    setState(() {
      _pageFutures.remove(number);
    });
  }

  @override
  void dispose() {
    _bookmarks.removeListener(_onBookmarksChanged);
    _zoom.dispose();
    _controller?.dispose();
    super.dispose();
  }

  Future<MushafPage> _pageData(int number) {
    final loader = widget.loadPage ?? _repo.page;
    return _pageFutures.putIfAbsent(number, () => loader(number));
  }

  void _goToPage(int page) {
    final index = _index;
    if (index == null) return;
    final target = page.clamp(1, index.pages);
    _zoom.reset();
    _controller?.animateToPage(
      target - 1,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
    setState(() => _page = target);
    _bookmarks.saveLastPage(target);
    WirdPlanStorage.recordPage(target);
  }

  void _onPageChanged(int page) {
    _zoom.reset();
    setState(() {
      _page = page;
      _highlightVerseKey = null;
    });
    _bookmarks.saveLastPage(page);
    WirdPlanStorage.recordPage(page);
  }

  Future<void> _togglePageBookmark() async {
    final page = _page;
    final saved = await _bookmarks.togglePage(page);
    if (!mounted) return;
    final label = toArabicDigits(page);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 2),
        content: Text(
          saved
              ? (_bookmarks.persisted
                  ? 'تم حفظ الصفحة $label في العلامات'
                  : 'تم حفظ الصفحة $label لهذه الجلسة فقط')
              : 'تمت إزالة علامة الصفحة $label',
        ),
      ),
    );
  }

  void _openBookmarksSheet() {
    final index = _index;
    if (index == null) return;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: Container(
            margin: const EdgeInsets.all(10),
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: (isDark ? AppTheme.brightGold : AppTheme.deepGold).withValues(alpha: 0.5),
              ),
            ),
            child: AnimatedBuilder(
              animation: _bookmarks,
              builder: (context, _) {
                final pages = _bookmarks.pages;
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text(
                        'الصفحات المحفوظة',
                        style: TextStyle(
                          fontFamily: 'Amiri',
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
                        ),
                      ),
                    ),
                    if (pages.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 8),
                        child: Text(
                          'لا توجد صفحات محفوظة بعد. اضغط أيقونة العلامة لحفظ الصفحة التي تقرأها.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary,
                          ),
                        ),
                      )
                    else
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 380),
                        // The sheet paints its own background; ListTile needs a
                        // transparent Material of its own for its ink.
                        child: Material(
                          type: MaterialType.transparency,
                          child: ListView.separated(
                          shrinkWrap: true,
                          itemCount: pages.length,
                          separatorBuilder: (_, __) => Divider(
                            height: 1,
                            color: (isDark ? AppTheme.brightGold : AppTheme.deepGold)
                                .withValues(alpha: 0.18),
                          ),
                          itemBuilder: (context, i) {
                            final page = pages[i];
                            final surah = index.surahAtPage(page);
                            final saved = _bookmarks.savedAt(page);
                            return ListTile(
                              dense: true,
                              leading: Icon(
                                Icons.bookmark_rounded,
                                size: 20,
                                color: isDark ? AppTheme.brightGold : AppTheme.deepGold,
                              ),
                              title: Text(
                                'صفحة ${toArabicDigits(page)} · سورة ${surah.name}',
                                style: const TextStyle(fontFamily: 'Amiri', fontSize: 14),
                              ),
                              subtitle: saved == null
                                  ? null
                                  : Text(
                                      '${toArabicDigits(saved.year)}/${toArabicDigits(saved.month)}/${toArabicDigits(saved.day)}',
                                      style: const TextStyle(fontSize: 11),
                                    ),
                              trailing: IconButton(
                                icon: const Icon(Icons.delete_outline_rounded, size: 20),
                                tooltip: 'إزالة',
                                onPressed: () => _bookmarks.removePage(page),
                              ),
                              onTap: () {
                                Navigator.pop(sheetContext);
                                _goToPage(page);
                              },
                            );
                          },
                          ),
                        ),
                      ),
                    if (!_bookmarks.persisted)
                      const Padding(
                        padding: EdgeInsets.only(top: 6),
                        child: Text(
                          'الحفظ غير متاح في هذا العرض التجريبي',
                          style: TextStyle(fontSize: 11),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }

  Surah _surahFor(int surahId) {
    final state = context.read<SurahCubit>().state;
    if (state is SurahLoaded) {
      for (final s in state.surahs) {
        if (s.id == surahId) return s;
      }
    }
    final index = _index;
    final name = index == null ? '' : index.surahById(surahId).name;
    return Surah(id: surahId, nameAr: name, nameEn: '', revelationType: '', totalVerses: 0);
  }

  Future<void> _onVerseTap(String verseKey) async {
    final parts = verseKey.split(':');
    if (parts.length != 2) return;
    final surahId = int.parse(parts[0]);
    final verseNumber = int.parse(parts[1]);
    setState(() => _highlightVerseKey = verseKey);

    final surah = _surahFor(surahId);
    Verse? verse;
    try {
      final verses = await sl<QuranRepository>().getSurahVerses(surahId);
      for (final v in verses) {
        if (v.verseNumber == verseNumber) {
          verse = v;
          break;
        }
      }
      if (verse == null && verses.isNotEmpty) verse = verses.first;
    } catch (_) {
      verse = null;
    }
    if (!mounted) return;
    context
        .read<ReadingProgressCubit>()
        .saveReadingProgress('default_user', surahId, verse?.id ?? verseNumber);
    if (verse == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر تحميل الآية $verseNumber من سورة ${surah.nameAr}')),
      );
      return;
    }
    _showVerseActions(verse, surah);
  }

  /// A page that will not load says so, with a way out, instead of spinning
  /// forever.
  Widget _problem({
    required String message,
    required String hint,
    required VoidCallback onRetry,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppTheme.brightGold : AppTheme.forestGreen;
    final secondary = isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.menu_book_outlined, size: 46, color: accent),
            const SizedBox(height: 14),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Amiri',
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: accent,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              hint,
              textAlign: TextAlign.center,
              style: TextStyle(fontFamily: 'Amiri', fontSize: 14, color: secondary),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => onRetry(),
              style: FilledButton.styleFrom(backgroundColor: accent),
              child: const Text('إعادة المحاولة', style: TextStyle(fontFamily: 'Amiri')),
            ),
          ],
        ),
      ),
    );
  }

  void _showVerseActions(Verse verse, Surah surah) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: Container(
            margin: const EdgeInsets.all(10),
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: (isDark ? AppTheme.brightGold : AppTheme.deepGold).withValues(alpha: 0.5),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                  child: Text(
                    'سورة ${surah.nameAr} - الآية ${toArabicDigits(verse.verseNumber)}',
                    style: TextStyle(
                      fontFamily: 'Amiri',
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
                    ),
                  ),
                ),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 2,
                  runSpacing: 2,
                  children: [
                    _sheetAction(
                      icon: Icons.headphones_rounded,
                      label: 'استماع',
                      onTap: () {
                        Navigator.pop(sheetContext);
                        context.read<AudioPlayerCubit>().playVerse(
                              surahId: surah.id,
                              verseNumber: verse!.verseNumber,
                              surahName: 'سورة ${surah.nameAr}',
                              verseText: verse.textUthmani,
                            );
                      },
                    ),
                    _sheetAction(
                      icon: Icons.menu_book_rounded,
                      label: 'تفسير',
                      onTap: () {
                        Navigator.pop(sheetContext);
                        _openTafsir(verse!, surah);
                      },
                    ),
                    _sheetAction(
                      icon: Icons.flag_rounded,
                      label: 'فاصل القراءة',
                      onTap: () {
                        Navigator.pop(sheetContext);
                        context
                            .read<ReadingProgressCubit>()
                            .saveReadingProgress('default_user', surah.id, verse!.verseNumber);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'تم تثبيت فاصل القراءة عند الآية (${verse.verseNumber}) من سورة ${surah.nameAr}',
                            ),
                          ),
                        );
                      },
                    ),
                    _sheetAction(
                      icon: Icons.bookmark_border_rounded,
                      label: 'حفظ',
                      onTap: () {
                        Navigator.pop(sheetContext);
                        context.read<BookmarkCubit>().addBookmark('default_user', verse!.id);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('تم حفظ الآية في العلامات المرجعية')),
                        );
                      },
                    ),
                    _sheetAction(
                      icon: Icons.edit_note_rounded,
                      label: 'تدبر',
                      onTap: () {
                        Navigator.pop(sheetContext);
                        _openTadabburDialog(verse!, surah);
                      },
                    ),
                    _sheetAction(
                      icon: Icons.graphic_eq_rounded,
                      label: 'كلمة بكلمة',
                      onTap: () {
                        Navigator.pop(sheetContext);
                        _openWordByWord(verse, surah);
                      },
                    ),
                    _sheetAction(
                      icon: Icons.compare_arrows_rounded,
                      label: 'متشابهات',
                      onTap: () {
                        Navigator.pop(sheetContext);
                        _openSimilarVerses(verse, surah);
                      },
                    ),
                    _sheetAction(
                      icon: Icons.repeat_rounded,
                      label: 'تكرار',
                      onTap: () {
                        Navigator.pop(sheetContext);
                        _openRepeatDialog(verse!, surah);
                      },
                    ),
                    _sheetAction(
                      icon: Icons.share_rounded,
                      label: 'مشاركة',
                      onTap: () {
                        Navigator.pop(sheetContext);
                        showAyahShare(context, verse!, surah);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 6),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _openWordByWord(Verse verse, Surah surah) async {
    final audio = context.read<AudioPlayerCubit>();
    if (audio.state.isPlaying) await audio.togglePlayPause();
    if (!mounted) return;
    await showWordByWord(
      context,
      verseText: verse.textUthmani,
      surahNameAr: surah.nameAr,
      surahId: surah.id,
      verseNumber: verse.verseNumber,
    );
  }

  Future<void> _openSimilarVerses(Verse verse, Surah surah) {
    return showSimilarVerses(
      context,
      verseText: verse.textUthmani,
      surahNameAr: surah.nameAr,
      verseNumber: verse.verseNumber,
      surahId: surah.id,
      onPlay: (similar) {
        context.read<AudioPlayerCubit>().playVerse(
              surahId: similar.surahId,
              verseNumber: similar.verseNumber,
              surahName: 'سورة ${similar.surahNameAr}',
              verseText: similar.text,
            );
      },
    );
  }

  Future<void> _openTadabburDialog(Verse verse, Surah surah) async {
    final store = TadabburNotesStore.instance;
    await store.ensureLoaded();
    if (!mounted) return;

    final existing = store.noteFor(surah.id, verse.verseNumber);
    final controller = TextEditingController(text: existing?.text ?? '');
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final action = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Text(
              'تدبر الآية ${toArabicDigits(verse.verseNumber)} من سورة ${surah.nameAr}',
              style: const TextStyle(fontFamily: 'Amiri', fontWeight: FontWeight.bold, fontSize: 16),
            ),
            content: SizedBox(
              width: 340,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    verse.textUthmani,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      fontFamily: 'Amiri Quran',
                      fontSize: 15,
                      height: 1.9,
                      color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: controller,
                    maxLines: 5,
                    minLines: 3,
                    textDirection: TextDirection.rtl,
                    decoration: const InputDecoration(
                      hintText: 'اكتب ما استوقفك في هذه الآية',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              if (existing != null)
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, 'delete'),
                  child: const Text('حذف'),
                ),
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('إلغاء'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, 'save'),
                style: FilledButton.styleFrom(
                  backgroundColor: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
                  foregroundColor: isDark ? AppTheme.forestGreen : Colors.white,
                ),
                child: const Text('حفظ'),
              ),
            ],
          ),
        );
      },
    );

    if (action == 'save') {
      await store.save(surah.id, verse.verseNumber, controller.text);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(duration: Duration(seconds: 2), content: Text('تم حفظ التدبر')),
      );
    } else if (action == 'delete') {
      await store.remove(surah.id, verse.verseNumber);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(duration: Duration(seconds: 2), content: Text('تم حذف التدبر')),
      );
    }
  }

  /// Last verse of [surahId] that appears on the page on screen, which is the
  /// natural end for a stretch started from this page.
  Future<int> _pageEndVerse(int surahId, int fromVerse) async {
    try {
      final page = await _repo.page(_page);
      var last = fromVerse;
      for (final row in page.rows) {
        if (row.type != MushafRowType.text) continue;
        for (final token in row.tokens) {
          final parts = token.verseKey.split(':');
          if (parts.length != 2) continue;
          if (int.tryParse(parts[0]) != surahId) continue;
          final number = int.tryParse(parts[1]);
          if (number != null && number > last) last = number;
        }
      }
      return last;
    } catch (_) {
      return fromVerse;
    }
  }

  Future<void> _openRepeatDialog(Verse verse, Surah surah) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final endVerse = await _pageEndVerse(surah.id, verse.verseNumber);
    final toController = TextEditingController(text: '$endVerse');
    var repeatEach = 3;
    var repeatRange = 1;

    if (!mounted) return;
    final started = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: StatefulBuilder(
            builder: (context, setDialogState) {
              return AlertDialog(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                title: Text(
                  'تكرار التلاوة من الآية ${toArabicDigits(verse.verseNumber)}',
                  style: const TextStyle(fontFamily: 'Amiri', fontWeight: FontWeight.bold, fontSize: 17),
                ),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text('إلى الآية', style: TextStyle(fontSize: 13)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: toController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const Text('تكرار كل آية', style: TextStyle(fontSize: 13)),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      children: [
                        for (final times in [1, 2, 3, 5])
                          ChoiceChip(
                            label: Text(toArabicDigits(times)),
                            selected: repeatEach == times,
                            onSelected: (_) => setDialogState(() => repeatEach = times),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const Text('تكرار المقطع كاملًا', style: TextStyle(fontSize: 13)),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      children: [
                        for (final times in [1, 2, 3])
                          ChoiceChip(
                            label: Text(toArabicDigits(times)),
                            selected: repeatRange == times,
                            onSelected: (_) => setDialogState(() => repeatRange = times),
                          ),
                      ],
                    ),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext, false),
                    child: const Text('إلغاء'),
                  ),
                  FilledButton.icon(
                    onPressed: () => Navigator.pop(dialogContext, true),
                    icon: const Icon(Icons.play_arrow_rounded, size: 18),
                    label: const Text('ابدأ'),
                    style: FilledButton.styleFrom(
                      backgroundColor: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
                      foregroundColor: isDark ? AppTheme.forestGreen : Colors.white,
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );

    if (started != true || !mounted) return;
    final to = int.tryParse(toController.text.trim()) ?? verse.verseNumber;
    await context.read<AudioPlayerCubit>().startRange(
          RecitationRange(
            surahId: surah.id,
            fromVerse: verse.verseNumber,
            toVerse: to,
            repeatEach: repeatEach,
            repeatRange: repeatRange,
          ),
        );
  }

  Widget _sheetAction({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 22, color: isDark ? AppTheme.brightGold : AppTheme.deepEmerald),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: isDark ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openTafsir(Verse verse, Surah surah) {
    showModalBottomSheet<void>(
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

  void _openJumpDialog() {
    final index = _index;
    if (index == null) return;
    final controller = TextEditingController(text: '$_page');
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            title: const Text('الانتقال إلى'),
            content: SizedBox(
              width: 320,
              height: 400,
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: controller,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'رقم الصفحة (1 - 604)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: () {
                          final page = int.tryParse(controller.text.trim());
                          Navigator.pop(dialogContext);
                          if (page != null) _goToPage(page);
                        },
                        child: const Text('انتقال'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Align(
                    alignment: Alignment.centerRight,
                    child: Text('أو اختر سورة', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(height: 6),
                  Expanded(
                    child: ListView.builder(
                      itemCount: index.surahs.length,
                      itemBuilder: (context, i) {
                        final s = index.surahs[i];
                        return ListTile(
                          dense: true,
                          title: Text('${s.id}. سورة ${s.name}'),
                          subtitle: Text('صفحة ${s.startPage}'),
                          onTap: () {
                            Navigator.pop(dialogContext);
                            _goToPage(s.startPage);
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final index = _index;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: isDark ? AppTheme.darkBackground : const Color(0xFFEDE4CE),
        appBar: AppBar(
          automaticallyImplyLeading: !widget.isTab,
          title: Text(
            index == null ? 'المصحف الشريف' : 'سورة ${index.surahAtPage(_page).name}',
            style: const TextStyle(fontFamily: 'Amiri', fontWeight: FontWeight.bold),
          ),
          actions: [
            AnimatedBuilder(
              animation: _zoom,
              builder: (context, _) => IconButton(
                icon: Icon(_zoom.zoomed ? Icons.zoom_out_map_rounded : Icons.zoom_in_rounded),
                tooltip: _zoom.zoomed ? 'إرجاع الحجم الطبيعي' : 'تكبير الصفحة',
                onPressed: index == null
                    ? null
                    : () => _zoom.zoomed ? _zoom.reset() : _zoom.zoomIn(),
              ),
            ),
            IconButton(
              icon: Icon(
                _bookmarks.isBookmarked(_page)
                    ? Icons.bookmark_rounded
                    : Icons.bookmark_border_rounded,
              ),
              tooltip: _bookmarks.isBookmarked(_page) ? 'إزالة علامة الصفحة' : 'حفظ هذه الصفحة',
              onPressed: index == null ? null : _togglePageBookmark,
            ),
            IconButton(
              icon: const Icon(Icons.collections_bookmark_outlined),
              tooltip: 'الصفحات المحفوظة',
              onPressed: index == null ? null : _openBookmarksSheet,
            ),
            IconButton(
              icon: const Icon(Icons.groups_rounded),
              tooltip: 'حلقة',
              onPressed: () {
                final surah = index?.surahAtPage(_page);
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => HalaqaScreen(
                      initialSurahId: surah?.id ?? 1,
                      initialSurahName: surah?.name ?? 'الفاتحة',
                    ),
                  ),
                );
              },
            ),
            IconButton(
              icon: const Icon(Icons.child_care_rounded),
              tooltip: 'وضع الأطفال',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const KidsReaderScreen()),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.search_rounded),
              tooltip: 'الانتقال لصفحة أو سورة',
              onPressed: index == null ? null : _openJumpDialog,
            ),
            if (widget.onSwitchToVerses != null)
              IconButton(
                icon: const Icon(Icons.article_outlined),
                tooltip: 'عرض الآيات آية آية',
                onPressed: widget.onSwitchToVerses,
              ),
          ],
        ),
        body: _indexFailed
            ? _problem(
                message: 'تعذر فتح المصحف',
                hint: 'ملفات المصحف موجودة داخل التطبيق، فإن تكرر هذا فأعد تشغيله.',
                onRetry: _bootstrap,
              )
            : index == null || _controller == null
            ? const Center(child: CircularProgressIndicator())
            : PageView.builder(
                controller: _controller,
                reverse: true,
                physics: _pageTurnLocked
                    ? const NeverScrollableScrollPhysics()
                    : const PageScrollPhysics(),
                itemCount: index.pages,
                onPageChanged: (i) => _onPageChanged(i + 1),
                itemBuilder: (context, i) {
                  final number = i + 1;
                  return FutureBuilder<MushafPage>(
                    future: _pageData(number),
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return _problem(
                          message: 'تعذر تحميل الصفحة ${toArabicDigits(number)}',
                          hint: 'الصفحة لم تُقرأ من ملفات التطبيق.',
                          onRetry: () => _retryPage(number),
                        );
                      }
                      final page = snapshot.data;
                      if (page == null) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      return MushafZoom(
                        controller: _zoom,
                        onZoomChanged: (locked) {
                          if (locked != _pageTurnLocked) {
                            setState(() => _pageTurnLocked = locked);
                          }
                        },
                        child: MushafPageWidget(
                          page: page,
                          index: index,
                          highlightVerseKey: _highlightVerseKey,
                          dark: isDark,
                          onVerseTap: _onVerseTap,
                        ),
                      );
                    },
                  );
                },
              ),
        bottomNavigationBar: index == null
            ? null
            : Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
                  border: Border(
                    top: BorderSide(
                      color: (isDark ? AppTheme.quranGold : AppTheme.lightCardBorder)
                          .withValues(alpha: 0.5),
                    ),
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.chevron_right_rounded),
                        tooltip: 'الصفحة السابقة',
                        onPressed: _page > 1 ? () => _goToPage(_page - 1) : null,
                      ),
                      AnimatedBuilder(
                        animation: _zoom,
                        builder: (context, _) => Text(
                          _zoom.zoomed
                              ? 'صفحة ${toArabicDigits(_page)} من ${toArabicDigits(index.pages)} · ${toArabicDigits(_zoom.scale.toStringAsFixed(1))}×'
                              : 'صفحة ${toArabicDigits(_page)} من ${toArabicDigits(index.pages)}',
                          style: TextStyle(
                            fontFamily: 'Amiri',
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.chevron_left_rounded),
                        tooltip: 'الصفحة التالية',
                        onPressed: _page < index.pages ? () => _goToPage(_page + 1) : null,
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}
