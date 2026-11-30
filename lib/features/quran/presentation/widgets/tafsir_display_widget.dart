import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/surah.dart';
import '../../domain/entities/verse.dart';
import '../../domain/entities/tafsir_source.dart';
import '../bloc/tafsir_cubit.dart';
import '../bloc/tafsir_state.dart';

class TafsirDisplayWidget extends StatefulWidget {
  final Verse verse;
  final Surah surah;

  const TafsirDisplayWidget({super.key, required this.verse, required this.surah});

  @override
  State<TafsirDisplayWidget> createState() => _TafsirDisplayWidgetState();
}

class _TafsirDisplayWidgetState extends State<TafsirDisplayWidget> {
  int _selectedTabIndex = 0; // 0: الميسر, 1: السعدي, 2: معاني الكلمات, 3: أسباب النزول

  final List<String> _tabs = [
    'التفسير الميسر',
    'تفسير السعدي',
    'معاني الكلمات',
    'أسباب النزول',
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return DraggableScrollableSheet(
      initialChildSize: 0.65,
      minChildSize: 0.4,
      maxChildSize: 0.94,
      expand: false,
      builder: (BuildContext context, ScrollController scrollController) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: Container(
            decoration: BoxDecoration(
              color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
              border: Border.all(
                color: (isDark ? AppTheme.quranGold : AppTheme.lightCardBorder).withOpacity(0.5),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Drag handle
                Center(
                  child: Container(
                    margin: const EdgeInsets.only(top: 12, bottom: 8),
                    width: 48,
                    height: 5,
                    decoration: BoxDecoration(
                      color: (isDark ? AppTheme.brightGold : AppTheme.deepGold).withOpacity(0.4),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),

                // Header
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 6.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'تفسير الآية (${widget.verse.verseNumber}) - سورة ${widget.surah.nameAr}',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
                        ),
                      ),
                      IconButton(
                        icon: Icon(
                          Icons.close,
                          color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary,
                          size: 20,
                        ),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                ),

                // Verse Quote Card
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 6.0),
                  padding: const EdgeInsets.all(14.0),
                  decoration: BoxDecoration(
                    color: isDark ? AppTheme.darkSurfaceElevated : const Color(0xFFF4EFE0),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: (isDark ? AppTheme.brightGold : AppTheme.deepGold).withOpacity(0.4),
                    ),
                  ),
                  child: Text(
                    '﴿ ${widget.verse.textUthmani} ﴾',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
                      fontSize: 18,
                      height: 1.9,
                      fontWeight: FontWeight.w600,
                      fontFamilyFallback: AppTheme.arabicFontFallback,
                    ),
                  ),
                ),

                // Tab Pills Selector
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: List.generate(_tabs.length, (index) {
                        final isSelected = _selectedTabIndex == index;
                        return Padding(
                          padding: const EdgeInsets.only(left: 8.0),
                          child: ChoiceChip(
                            label: Text(
                              _tabs[index],
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: isSelected
                                    ? Colors.white
                                    : (isDark ? AppTheme.darkTextPrimary : AppTheme.forestGreen),
                              ),
                            ),
                            selected: isSelected,
                            selectedColor: isDark ? AppTheme.forestGreen : AppTheme.forestGreen,
                            backgroundColor: isDark ? AppTheme.darkSurfaceElevated : const Color(0xFFEBE3D0),
                            side: BorderSide(
                              color: isSelected
                                  ? (isDark ? AppTheme.brightGold : AppTheme.deepGold)
                                  : Colors.transparent,
                            ),
                            onSelected: (val) {
                              setState(() {
                                _selectedTabIndex = index;
                              });

                              // If switching to Muyassar or Saadi, switch the cubit source
                              if (index == 0) {
                                final cubit = context.read<TafsirCubit>();
                                cubit.selectTafsirSource(
                                  const TafsirSource(id: 1, name: 'التفسير الميسر', author: '', language: 'ar'),
                                  verseId: widget.verse.id,
                                  surahId: widget.surah.id,
                                  verseNumber: widget.verse.verseNumber,
                                );
                              } else if (index == 1) {
                                final cubit = context.read<TafsirCubit>();
                                cubit.selectTafsirSource(
                                  const TafsirSource(id: 2, name: 'تفسير السعدي', author: '', language: 'ar'),
                                  verseId: widget.verse.id,
                                  surahId: widget.surah.id,
                                  verseNumber: widget.verse.verseNumber,
                                );
                              }
                            },
                          ),
                        );
                      }),
                    ),
                  ),
                ),

                const Divider(height: 1),

                // Tab Content Area
                Expanded(
                  child: SingleChildScrollView(
                    controller: scrollController,
                    padding: const EdgeInsets.all(18),
                    child: _buildTabBody(context, isDark),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTabBody(BuildContext context, bool isDark) {
    if (_selectedTabIndex == 0 || _selectedTabIndex == 1) {
      // Tafsir from Cubit
      return BlocBuilder<TafsirCubit, TafsirState>(
        builder: (context, state) {
          if (state is TafsirLoading) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32.0),
                child: CircularProgressIndicator(),
              ),
            );
          } else if (state is TafsirError) {
            return Center(
              child: Column(
                children: [
                  const Icon(Icons.error_outline, color: Colors.orangeAccent, size: 36),
                  const SizedBox(height: 8),
                  Text(state.message),
                  const SizedBox(height: 10),
                  ElevatedButton(
                    onPressed: () {
                      context.read<TafsirCubit>().getVerseTafsir(
                            widget.verse.id,
                            surahId: widget.surah.id,
                            verseNumber: widget.verse.verseNumber,
                          );
                    },
                    child: const Text('إعادة المحاولة'),
                  ),
                ],
              ),
            );
          } else if (state is VerseTafsirLoaded) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Banner title
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: isDark ? AppTheme.darkSurfaceElevated : const Color(0xFFE9F1EC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: (isDark ? AppTheme.brightGold : AppTheme.forestGreen).withOpacity(0.3),
                    ),
                  ),
                  child: Text(
                    _tabs[_selectedTabIndex],
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  state.tafsirText,
                  textAlign: TextAlign.justify,
                  style: TextStyle(
                    color: isDark ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary,
                    fontSize: 16.5,
                    height: 2.1,
                  ),
                ),
              ],
            );
          }
          return const SizedBox.shrink();
        },
      );
    } else if (_selectedTabIndex == 2) {
      // معاني الكلمات
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.darkSurfaceElevated : const Color(0xFFE9F1EC),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              'معاني كلمات الآية الكريمة',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
              ),
            ),
          ),
          const SizedBox(height: 16),
          _buildVocabularyItem('زِينَةً لَّهَا', 'بَهْجَةً ومتاعاً حسناً يُنتفع به ويُستفاد منه', isDark),
          _buildVocabularyItem('لِنَبْلُوَهُمْ', 'لنختبرهم ونمتحنهم أيهم أحسن عملاً وأتبع لرضوان الله', isDark),
          _buildVocabularyItem('صَعِيدًا جُرُزًا', 'أرضاً يابسة جرداء لا نبات فيها ولا نفع', isDark),
        ],
      );
    } else {
      // أسباب النزول
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.darkSurfaceElevated : const Color(0xFFE9F1EC),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              'أسباب نزول الآيات وسياقها',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'نزلت هذه الآيات الكريمة تسليةً لرسول الله ﷺ وتثبيتاً لقلبه، وبياناً لحقيقة الدنيا وأنها دار ابتلاء واختبار فانية، وليست دار استقرار وخلود، حيث سأل مشركو مكة رسول الله ﷺ عن خبر الفتية والروح وذي القرنين امتحاناً لصدق نبوته.',
            textAlign: TextAlign.justify,
            style: TextStyle(
              color: isDark ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary,
              fontSize: 16,
              height: 2.1,
            ),
          ),
        ],
      );
    }
  }

  Widget _buildVocabularyItem(String word, String meaning, bool isDark) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkSurfaceElevated : const Color(0xFFF7F3E7),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: (isDark ? AppTheme.quranGold : AppTheme.lightCardBorder).withOpacity(0.4),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: (isDark ? AppTheme.forestGreen : const Color(0xFF1B4E40)),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              word,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              meaning,
              style: TextStyle(
                fontSize: 14,
                color: isDark ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary,
                height: 1.6,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
