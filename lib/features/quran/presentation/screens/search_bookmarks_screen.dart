import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/di/service_locator.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/surah.dart';
import '../bloc/bookmark_cubit.dart';
import '../bloc/bookmark_state.dart';
import '../bloc/reading_progress_cubit.dart';
import '../bloc/surah_cubit.dart';
import '../bloc/surah_state.dart';
import '../bloc/verse_cubit.dart';
import '../bloc/audio_player_cubit.dart';
import 'surah_reader_screen.dart';

class SearchBookmarksScreen extends StatefulWidget {
  const SearchBookmarksScreen({super.key});

  @override
  State<SearchBookmarksScreen> createState() => _SearchBookmarksScreenState();
}

class _SearchBookmarksScreenState extends State<SearchBookmarksScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  final List<Map<String, dynamic>> _sampleSearchResults = [
    {
      'surahId': 17,
      'surah': 'سورة الإسراء',
      'ayah': 9,
      'text': 'إِنَّ هَٰذَا ٱلْقُرْءَانَ يَهْدِى لِلَّتِى هِىَ أَقْوَمُ وَيُبَشِّرُ ٱلْمُؤْمِنِينَ',
      'tags': ['الهداية', 'القرآن', 'البشارة'],
    },
    {
      'surahId': 2,
      'surah': 'سورة البقرة',
      'ayah': 153,
      'text': 'يَٰٓأَيُّهَا ٱلَّذِينَ ءَامَنُوا۟ ٱسْتَعِينُوا۟ بِٱلصَّبْرِ وَٱلصَّلَوٰةِ ۚ إِنَّ ٱللَّهَ مَعَ ٱلصَّٰبِرِينَ',
      'tags': ['الصبر', 'الصلاة', 'معية الله'],
    },
    {
      'surahId': 18,
      'surah': 'سورة الكهف',
      'ayah': 10,
      'text': 'إِذْ أَوَى ٱلْفِتْيَةُ إِلَى ٱلْكَهْفِ فَقَالُوا۟ رَبَّنَآ ءَاتِنَا مِن لَّدُنكَ رَحْمَةً وَهَيِّئْ لَنَا مِنْ أَمْرِنَا رَشَدًا',
      'tags': ['الدعاء', 'الرحمة', 'الرشد'],
    },
    {
      'surahId': 2,
      'surah': 'سورة البقرة',
      'ayah': 286,
      'text': 'لَا يُكَلِّفُ ٱللَّهُ نَفْسًا إِلَّا وُسْعَهَا ۚ لَهَا مَا كَسَبَتْ وَعَلَيْهَا مَا ٱكْتَسَبَتْ',
      'tags': ['التيسير', 'الدعاء', 'الرحمة'],
    },
    {
      'surahId': 39,
      'surah': 'سورة الزمر',
      'ayah': 53,
      'text': 'قُلْ يَٰعِبَادِىَ ٱلَّذِينَ أَسْرَفُوا۟ عَلَىٰٓ أَنفُسِهِمْ لَا تَقْنَطُوا۟ مِن رَّحْمَةِ ٱللَّهِ',
      'tags': ['المغفرة', 'الرجاء', 'التوبة'],
    },
  ];

  final List<String> _folders = [
    'الورد اليومي',
    'آيات التدبر',
    'مراجعة الحفظ',
  ];

  int _selectedFolderIndex = 0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.trim();
      });
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> _filteredResults() {
    if (_searchQuery.isEmpty) return _sampleSearchResults;
    return _sampleSearchResults.where((item) {
      final text = item['text'].toString();
      final surah = item['surah'].toString();
      final tags = (item['tags'] as List<String>).join(' ');
      return text.contains(_searchQuery) || surah.contains(_searchQuery) || tags.contains(_searchQuery);
    }).toList();
  }

  (int surahId, int verseNumber) _getSurahAndAyah(int globalId) {
    final offsets = AudioPlayerCubit.surahVerseOffsets;
    for (int s = 1; s <= 114; s++) {
      final start = offsets[s];
      final nextStart = (s < 114) ? offsets[s + 1] : 6236;
      if (globalId > start && globalId <= nextStart) {
        return (s, globalId - start);
      }
    }
    return (1, 1);
  }

  String _getSurahName(int surahId) {
    final sState = context.read<SurahCubit>().state;
    if (sState is SurahLoaded) {
      final surah = sState.surahs.firstWhere(
        (s) => s.id == surahId,
        orElse: () => Surah(id: surahId, nameAr: 'سورة $surahId'),
      );
      return surah.nameAr;
    }
    return '$surahId';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            'المحفوظات والعلامات',
            style: TextStyle(
              color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
              fontWeight: FontWeight.bold,
              fontSize: 21,
            ),
          ),
          bottom: TabBar(
            controller: _tabController,
            indicatorColor: isDark ? AppTheme.brightGold : AppTheme.quranGold,
            indicatorWeight: 3,
            labelColor: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
            unselectedLabelColor: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary,
            labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            tabs: const [
              Tab(text: 'المحفوظات والعلامات'),
              Tab(text: 'البحث في القرآن'),
            ],
          ),
        ),
        body: TabBarView(
          controller: _tabController,
          children: [
            _buildBookmarksTab(context, isDark),
            _buildSearchTab(isDark),
          ],
        ),
      ),
    );
  }

  Widget _buildBookmarksTab(BuildContext context, bool isDark) {
    return BlocBuilder<BookmarkCubit, BookmarkState>(
      builder: (context, state) {
        final bookmarks = (state is BookmarksLoaded)
            ? state.bookmarks
            : context.read<BookmarkCubit>().currentBookmarks;

        return Column(
          children: [
            // Folders Selector
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: List.generate(_folders.length, (index) {
                    final isSelected = _selectedFolderIndex == index;
                    return Padding(
                      padding: const EdgeInsets.only(left: 8.0),
                      child: ChoiceChip(
                        label: Text(
                          _folders[index],
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: isSelected
                                ? Colors.white
                                : (isDark ? AppTheme.darkTextPrimary : AppTheme.forestGreen),
                          ),
                        ),
                        selected: isSelected,
                        selectedColor: AppTheme.forestGreen,
                        backgroundColor: isDark ? AppTheme.darkSurface : const Color(0xFFEBE3D0),
                        side: BorderSide(
                          color: isSelected ? AppTheme.quranGold : Colors.transparent,
                        ),
                        onSelected: (val) {
                          setState(() {
                            _selectedFolderIndex = index;
                          });
                        },
                      ),
                    );
                  }),
                ),
              ),
            ),

            const Divider(),

            // Bookmarks List
            Expanded(
              child: bookmarks.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.bookmark_border,
                              size: 54,
                              color: (isDark ? AppTheme.quranGold : AppTheme.deepGold).withOpacity(0.5),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              'لا توجد علامات مرجعية محفوظة بعد',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'أثناء قراءة أي سورة، اضغط على الآية ثم اختر "حفظ" لتظهر هنا فوراً',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      itemCount: bookmarks.length,
                      itemBuilder: (context, index) {
                        final b = bookmarks[index];
                        final (surahId, ayah) = _getSurahAndAyah(b.verseId);
                        final surahName = _getSurahName(surahId);

                        return InkWell(
                          onTap: () => _openSurahById(context, surahId, ayah),
                          borderRadius: BorderRadius.circular(18),
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: (isDark ? AppTheme.quranGold : AppTheme.lightCardBorder).withOpacity(0.6),
                                width: 1.1,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: (isDark ? AppTheme.darkSurfaceElevated : const Color(0xFFF1EAD8)),
                                    border: Border.all(
                                      color: isDark ? AppTheme.brightGold : AppTheme.quranGold,
                                    ),
                                  ),
                                  child: Icon(
                                    Icons.bookmark,
                                    color: isDark ? AppTheme.brightGold : AppTheme.quranGold,
                                    size: 22,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'سورة $surahName - الآية $ayah',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                          color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        'مجلد: ${_folders[_selectedFolderIndex]} • انقر للانتقال للآية',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  Icons.arrow_forward_ios,
                                  size: 14,
                                  color: isDark ? AppTheme.brightGold : AppTheme.quranGold,
                                ),
                                const SizedBox(width: 6),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 22),
                                  tooltip: 'إزالة العلامة',
                                  onPressed: () {
                                    context.read<BookmarkCubit>().removeBookmark('default_user', b.verseId);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('تمت إزالة العلامة المرجعية')),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSearchTab(bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        children: [
          // Search Box
          Container(
            decoration: BoxDecoration(
              color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: (isDark ? AppTheme.quranGold : AppTheme.lightCardBorder).withOpacity(0.5),
              ),
            ),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'البحث السريع في القرآن الكريم والموضوعات...',
                hintStyle: TextStyle(
                  color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary,
                  fontSize: 14,
                ),
                prefixIcon: Icon(
                  Icons.search,
                  color: isDark ? AppTheme.brightGold : AppTheme.quranGold,
                ),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 20),
                        onPressed: () => _searchController.clear(),
                      )
                    : Icon(
                        Icons.mic_none,
                        color: isDark ? AppTheme.brightGold : AppTheme.quranGold,
                      ),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),

          const SizedBox(height: 14),

          // Results List
          Expanded(
            child: ListView.builder(
              itemCount: _filteredResults().length,
              itemBuilder: (context, index) {
                final item = _filteredResults()[index];
                return InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () {
                    _openSurahById(context, item['surahId'] as int, item['ayah'] as int);
                  },
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: (isDark ? AppTheme.quranGold : AppTheme.lightCardBorder).withOpacity(0.5),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${item['surah']} - آية (${item['ayah']})',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
                                fontSize: 14,
                              ),
                            ),
                            Icon(
                              Icons.arrow_forward_ios,
                              size: 14,
                              color: isDark ? AppTheme.brightGold : AppTheme.quranGold,
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          '﴿ ${item['text']} ﴾',
                          textDirection: TextDirection.rtl,
                          style: TextStyle(
                            fontSize: 16,
                            height: 1.8,
                            fontWeight: FontWeight.w600,
                            color: isDark ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary,
                            fontFamilyFallback: AppTheme.arabicFontFallback,
                          ),
                        ),
                        const SizedBox(height: 12),
                        // Topic Tags
                        Wrap(
                          spacing: 8,
                          children: (item['tags'] as List<String>).map((tag) {
                            return Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                              decoration: BoxDecoration(
                                color: (isDark ? AppTheme.darkSurfaceElevated : const Color(0xFFF1EAD8)),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: (isDark ? AppTheme.quranGold : AppTheme.quranGold).withOpacity(0.3),
                                ),
                              ),
                              child: Text(
                                tag,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: isDark ? AppTheme.brightGold : AppTheme.quranGold,
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _openSurahById(BuildContext context, int surahId, int ayah) {
    final surahState = context.read<SurahCubit>().state;
    if (surahState is SurahLoaded) {
      final surah = surahState.surahs.firstWhere(
        (s) => s.id == surahId,
        orElse: () => surahState.surahs.first,
      );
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
              initialVerseId: ayah,
            ),
          ),
        ),
      );
    }
  }
}
