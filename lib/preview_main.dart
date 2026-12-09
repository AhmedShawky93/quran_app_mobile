// Preview entrypoint used to render the reader in a browser (for screenshots
// during development). It wires only the providers the reader needs and skips
// Firebase/Hive, which have no configuration in a plain web build.
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/di/service_locator.dart' as di;
import 'core/theme/app_theme.dart';
import 'core/theme/theme_cubit.dart';
import 'features/quran/presentation/bloc/audio_player_cubit.dart';
import 'features/quran/presentation/bloc/bookmark_cubit.dart';
import 'features/quran/presentation/bloc/reading_progress_cubit.dart';
import 'features/quran/presentation/bloc/surah_cubit.dart';
import 'features/mushaf/presentation/mushaf_reader_screen.dart';
import 'features/azkar/data/azkar_repository.dart';
import 'features/azkar/presentation/azkar_screens.dart';
import 'features/prayer/presentation/prayer_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await di.init();
  runApp(const MushafPreviewApp());
}

Widget _home() {
  final params = Uri.base.queryParameters;
  switch (params['screen']) {
    case 'azkar':
      final cat = params['cat'];
      if (cat == null) return const AzkarScreen();
      return FutureBuilder<List<ZikrCategory>>(
        future: AzkarRepository.instance.categories(),
        builder: (context, snapshot) {
          final categories = snapshot.data;
          if (categories == null) return const Center(child: CircularProgressIndicator());
          final match = categories.firstWhere((c) => c.id == cat, orElse: () => categories.first);
          return AzkarCategoryScreen(category: match);
        },
      );
    case 'prayer':
      return const PrayerScreen();
    default:
      return MushafReaderScreen(
        initialPage: int.tryParse(params['page'] ?? '') ?? 50,
      );
  }
}

class MushafPreviewApp extends StatelessWidget {
  const MushafPreviewApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => di.sl<ThemeCubit>()),
        BlocProvider(create: (_) => di.sl<AudioPlayerCubit>()),
        BlocProvider(create: (_) => di.sl<BookmarkCubit>()),
        BlocProvider(create: (_) => di.sl<ReadingProgressCubit>()),
        BlocProvider(create: (_) => di.sl<SurahCubit>()..fetchSurahs()),
      ],
      child: MaterialApp(
        title: 'قرآن مجيد',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('ar', 'SA'), Locale('en', 'US')],
        locale: const Locale('ar', 'SA'),
        home: _home(),
      ),
    );
  }
}
