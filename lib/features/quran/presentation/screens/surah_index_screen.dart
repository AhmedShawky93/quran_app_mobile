import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/di/service_locator.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/theme_cubit.dart';
import '../../../azkar/presentation/azkar_screens.dart';
import '../../../prayer/presentation/prayer_screen.dart';
import '../../domain/entities/surah.dart';
import '../bloc/surah_cubit.dart';
import '../bloc/surah_state.dart';
import '../bloc/verse_cubit.dart';
import '../bloc/bookmark_cubit.dart';
import '../bloc/reading_progress_cubit.dart';
import '../bloc/reading_progress_state.dart';
import '../bloc/audio_player_cubit.dart';
import 'surah_reader_screen.dart';
import '../../data/datasources/khatmah_storage.dart';
import 'khatmah_tracker_screen.dart';

class SurahIndexScreen extends StatefulWidget {
  const SurahIndexScreen({super.key});

  @override
  State<SurahIndexScreen> createState() => _SurahIndexScreenState();
}

class _SurahIndexScreenState extends State<SurahIndexScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  KhatmahData _khatmahData = const KhatmahData();

  @override
  void initState() {
    super.initState();
    _loadKhatmah();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.trim();
      });
    });
  }

  Future<void> _loadKhatmah() async {
    final data = await KhatmahStorage.load();
    if (mounted) {
      setState(() {
        _khatmahData = data;
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Surah> _filterSurahs(List<Surah> surahs) {
    if (_searchQuery.isEmpty) return surahs;
    return surahs.where((s) {
      final nameAr = s.nameAr.replaceAll(RegExp(r'[\u064B-\u065F\u0670]'), '');
      final query = _searchQuery.replaceAll(RegExp(r'[\u064B-\u065F\u0670]'), '');
      return nameAr.contains(query) ||
          s.nameEn.toLowerCase().contains(query.toLowerCase()) ||
          s.id.toString() == query;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: Icon(
              Icons.notifications_none_outlined,
              color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
            ),
            tooltip: 'تنبيهات الورد',
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('منبه الورد اليومي نشط (08:00 م)')),
              );
            },
          ),
          title: Text(
            'المصحف الشريف',
            style: TextStyle(
              color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
              fontWeight: FontWeight.bold,
              fontSize: 22,
            ),
          ),
          actions: [
            IconButton(
              icon: Icon(
                Icons.mosque_rounded,
                color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
              ),
              tooltip: 'مواقيت الصلاة والقبلة',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const PrayerScreen()),
              ),
            ),
            IconButton(
              icon: Icon(
                Icons.auto_stories_rounded,
                color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
              ),
              tooltip: 'الأذكار',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AzkarScreen()),
              ),
            ),
            IconButton(
              icon: Icon(
                isDark ? Icons.light_mode : Icons.dark_mode,
                color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
              ),
              tooltip: isDark ? 'الوضع النهاري' : 'الوضع الليلي',
              onPressed: () {
                context.read<ThemeCubit>().toggleTheme();
              },
            ),
          ],
        ),
        body: BlocBuilder<ReadingProgressCubit, ReadingProgressState>(
          builder: (context, readingState) {
            return BlocBuilder<SurahCubit, SurahState>(
              builder: (context, surahState) {
                if (surahState is SurahLoading || surahState is SurahInitial) {
                  return const Center(child: CircularProgressIndicator());
                } else if (surahState is SurahError) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.error_outline, size: 48, color: Colors.orangeAccent),
                        const SizedBox(height: 12),
                        Text(surahState.message),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: () => context.read<SurahCubit>().fetchSurahs(),
                          child: const Text('إعادة المحاولة'),
                        ),
                      ],
                    ),
                  );
                } else if (surahState is SurahLoaded) {
                  final allSurahs = surahState.surahs;
                  final filtered = _filterSurahs(allSurahs);

                  // Reading progress data
                  bool hasSavedProgress = false;
                  int lastSurahId = 1;
                  int lastVerseId = 1;
                  if (readingState is ReadingProgressLoaded && readingState.readingProgress != null) {
                    hasSavedProgress = true;
                    lastSurahId = readingState.readingProgress!.lastSurahId;
                    lastVerseId = readingState.readingProgress!.lastVerseId;
                  }
                  Surah lastSurah = allSurahs.first;
                  for (final s in allSurahs) {
                    if (s.id == lastSurahId) {
                      lastSurah = s;
                      break;
                    }
                  }

                  return CustomScrollView(
                    slivers: [
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Quick Search Bar
                              Container(
                                decoration: BoxDecoration(
                                  color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: (isDark ? AppTheme.quranGold : AppTheme.lightCardBorder).withOpacity(0.6),
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.04),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: TextField(
                                  controller: _searchController,
                                  decoration: InputDecoration(
                                    hintText: 'البحث في القرآن الكريم بالاسم أو الرقم...',
                                    hintStyle: TextStyle(
                                      color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary,
                                      fontSize: 14,
                                    ),
                                    prefixIcon: Icon(
                                      Icons.search,
                                      color: isDark ? AppTheme.brightGold : AppTheme.deepGold,
                                    ),
                                    suffixIcon: _searchQuery.isNotEmpty
                                        ? IconButton(
                                            icon: const Icon(Icons.clear, size: 20),
                                            onPressed: () => _searchController.clear(),
                                          )
                                        : null,
                                    border: InputBorder.none,
                                    contentPadding: const EdgeInsets.symmetric(vertical: 14),
                                  ),
                                ),
                              ),

                              const SizedBox(height: 14),

                              // Daily Khatmah Progress Banner (Dynamic from KhatmahStorage)
                              InkWell(
                                borderRadius: BorderRadius.circular(20),
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => const KhatmahTrackerScreen()),
                                  ).then((_) => _loadKhatmah());
                                },
                                child: Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: isDark
                                          ? [AppTheme.darkSurfaceElevated, AppTheme.darkSurface]
                                          : [const Color(0xFFF0E7D3), const Color(0xFFFAF5E8)],
                                      begin: Alignment.topRight,
                                      end: Alignment.bottomLeft,
                                    ),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: (isDark ? AppTheme.brightGold : AppTheme.deepGold).withOpacity(0.5),
                                      width: 1.2,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      // Circular Progress Ring
                                      SizedBox(
                                        width: 62,
                                        height: 62,
                                        child: Stack(
                                          alignment: Alignment.center,
                                          children: [
                                            CircularProgressIndicator(
                                              value: _khatmahData.progress,
                                              strokeWidth: 6,
                                              backgroundColor: (isDark ? Colors.white12 : Colors.black12),
                                              valueColor: AlwaysStoppedAnimation<Color>(
                                                isDark ? AppTheme.brightGold : AppTheme.deepGold,
                                              ),
                                            ),
                                            Text(
                                              '${_khatmahData.progressPercent}%',
                                              style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 15,
                                                color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'نسبة التقدم في الختمة والورد',
                                              style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 15,
                                                color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              _khatmahData.currentJuz == 0
                                                  ? 'وردك اليومي جاهز • اضغط للمتابعة والتحكم'
                                                  : 'أنجزت ${_khatmahData.currentJuz} من 30 جزءاً • باقي ${30 - _khatmahData.currentJuz} جزء',
                                              style: TextStyle(
                                                fontSize: 13,
                                                color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Icon(
                                        Icons.arrow_forward_ios,
                                        size: 14,
                                        color: isDark ? AppTheme.brightGold : AppTheme.deepGold,
                                      ),
                                    ],
                                  ),
                                ),
                              ),

                              const SizedBox(height: 12),

                              // Reading Stop Mark Card (فاصل القراءة)
                              InkWell(
                                borderRadius: BorderRadius.circular(16),
                                onTap: () => _navigateToSurahReader(context, lastSurah, lastVerseId),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                  decoration: BoxDecoration(
                                    color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: (isDark ? AppTheme.brightGold : AppTheme.deepGold).withOpacity(0.5),
                                      width: 1.2,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.flag_rounded,
                                            color: isDark ? AppTheme.brightGold : AppTheme.deepGold,
                                            size: 22,
                                          ),
                                          const SizedBox(width: 10),
                                          Text(
                                            hasSavedProgress
                                                ? 'فاصل القراءة: سورة ${lastSurah.nameAr} - آية $lastVerseId'
                                                : 'ابدأ القراءة: سورة ${lastSurah.nameAr} - آية 1',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 14,
                                              color: isDark ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary,
                                            ),
                                          ),
                                        ],
                                      ),
                                      Row(
                                        children: [
                                          Text(
                                            hasSavedProgress ? 'متابعة' : 'ابدأ الآن',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                              color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          Icon(
                                            Icons.arrow_forward_ios,
                                            size: 13,
                                            color: isDark ? AppTheme.brightGold : AppTheme.deepGold,
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),

                              const SizedBox(height: 18),

                              // Section Header
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'فهرس السور',
                                    style: TextStyle(
                                      fontSize: 19,
                                      fontWeight: FontWeight.bold,
                                      color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
                                    ),
                                  ),
                                  Text(
                                    '${filtered.length} سورة',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                            ],
                          ),
                        ),
                      ),

                      // Surah List Items
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                        sliver: SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              final surah = filtered[index];
                              return _buildSurahCard(context, surah, isDark);
                            },
                            childCount: filtered.length,
                          ),
                        ),
                      ),

                      const SliverToBoxAdapter(
                        child: SizedBox(height: 90),
                      ),
                    ],
                  );
                }
                return const SizedBox.shrink();
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildSurahCard(BuildContext context, Surah surah, bool isDark) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: (isDark ? AppTheme.quranGold : AppTheme.lightCardBorder).withOpacity(0.65),
          width: 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => _navigateToSurahReader(context, surah, 1),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                // Ornate Star / Number Badge
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isDark ? AppTheme.brightGold : AppTheme.deepGold,
                      width: 1.5,
                    ),
                    color: (isDark ? AppTheme.darkSurfaceElevated : const Color(0xFFF7F2E2)),
                  ),
                  child: Text(
                    surah.id.toString(),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: isDark ? AppTheme.brightGold : AppTheme.deepGold,
                    ),
                  ),
                ),

                const SizedBox(width: 14),

                // Surah Name & Verse Count
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        surah.nameAr,
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: isDark ? AppTheme.darkTextPrimary : AppTheme.forestGreen,
                          fontFamilyFallback: AppTheme.arabicFontFallback,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${surah.totalVerses} آيات • ${surah.nameEn}',
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary,
                        ),
                      ),
                    ],
                  ),
                ),

                // Revelation Type Pill (مكية / مدنية)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: (isDark ? AppTheme.forestGreen : const Color(0xFFE9F1EC)),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: (isDark ? AppTheme.brightGold : AppTheme.forestGreen).withOpacity(0.35),
                    ),
                  ),
                  child: Text(
                    surah.revelationType,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
                    ),
                  ),
                ),

                const SizedBox(width: 8),

                // Quick Audio Play Button
                IconButton(
                  icon: Icon(
                    Icons.headphones,
                    color: isDark ? AppTheme.brightGold : AppTheme.deepGold,
                    size: 22,
                  ),
                  tooltip: 'استماع للسورة',
                  onPressed: () {
                    context.read<AudioPlayerCubit>().playVerse(
                          surahId: surah.id,
                          verseNumber: 1,
                          surahName: 'سورة ${surah.nameAr}',
                          verseText: 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
                        );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _navigateToSurahReader(BuildContext context, Surah surah, int initialVerse) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MultiBlocProvider(
          providers: [
            BlocProvider(create: (_) => sl<VerseCubit>()..fetchVerses(surah.id)),
            BlocProvider.value(value: sl<BookmarkCubit>()),
            BlocProvider.value(value: sl<ReadingProgressCubit>()),
          ],
          child: SurahReaderScreen(
            surah: surah,
            initialVerseId: initialVerse,
          ),
        ),
      ),
    ).then((_) => _loadKhatmah());
  }
}
