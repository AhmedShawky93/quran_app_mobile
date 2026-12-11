import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/di/service_locator.dart';
import '../../domain/entities/surah.dart';
import '../bloc/surah_cubit.dart';
import '../bloc/surah_state.dart';
import '../bloc/reading_progress_cubit.dart';
import '../bloc/reading_progress_state.dart';
import '../bloc/verse_cubit.dart';
import '../bloc/bookmark_cubit.dart';
import '../../../mushaf/presentation/mushaf_reader_screen.dart';
import 'surah_reader_screen.dart';

class MushafTabScreen extends StatefulWidget {
  const MushafTabScreen({super.key});

  @override
  State<MushafTabScreen> createState() => _MushafTabScreenState();
}

class _MushafTabScreenState extends State<MushafTabScreen> {
  Surah? _selectedSurah;
  int? _initialVerseId;

  /// The mushaf page view is the default reading surface; the verse-by-verse
  /// reader stays one tap away behind the toggle.
  bool _mushafMode = true;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ReadingProgressCubit, ReadingProgressState>(
      builder: (context, progressState) {
        return BlocBuilder<SurahCubit, SurahState>(
          builder: (context, surahState) {
            if (surahState is SurahLoading || surahState is SurahInitial) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }

            if (surahState is SurahLoaded) {
              final surahs = surahState.surahs;
              if (surahs.isEmpty) {
                return const Scaffold(
                  body: Center(child: Text('لا توجد سور متاحة')),
                );
              }

              // Determine active surah
              Surah activeSurah = _selectedSurah ?? surahs.first;
              int? activeVerse = _initialVerseId;

              if (_selectedSurah == null &&
                  progressState is ReadingProgressLoaded &&
                  progressState.readingProgress != null) {
                final lastId = progressState.readingProgress!.lastSurahId;
                final match = surahs.where((s) => s.id == lastId).toList();
                if (match.isNotEmpty) {
                  activeSurah = match.first;
                  activeVerse = progressState.readingProgress!.lastVerseId;
                }
              }

              if (_mushafMode) {
                return MushafReaderScreen(
                  key: ValueKey('mushaf_page_${activeSurah.id}'),
                  isTab: true,
                  initialSurahId: activeSurah.id,
                  // Coming back to a stop in the middle of a surah opens the
                  // page that verse is on, not the first page of the surah.
                  initialVerseKey: activeVerse == null ? null : '${activeSurah.id}:$activeVerse',
                  onSwitchToVerses: () => setState(() => _mushafMode = false),
                );
              }

              return MultiBlocProvider(
                key: ValueKey('mushaf_tab_${activeSurah.id}'),
                providers: [
                  BlocProvider(create: (_) => sl<VerseCubit>()..fetchVerses(activeSurah.id)),
                  BlocProvider.value(value: sl<BookmarkCubit>()),
                  BlocProvider.value(value: sl<ReadingProgressCubit>()),
                ],
                child: SurahReaderScreen(
                  surah: activeSurah,
                  initialVerseId: activeVerse,
                  isTab: true,
                  onSwitchToMushaf: () => setState(() => _mushafMode = true),
                  onSurahChanged: (newSurah) {
                    setState(() {
                      _selectedSurah = newSurah;
                      _initialVerseId = 1;
                    });
                  },
                ),
              );
            }

            return Scaffold(
              body: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('تعذر تحميل المصحف الشريف'),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () => context.read<SurahCubit>().fetchSurahs(),
                      child: const Text('إعادة المحاولة'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
