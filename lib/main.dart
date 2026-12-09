import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'core/di/service_locator.dart' as di;
import 'core/theme/app_theme.dart';
import 'core/theme/theme_cubit.dart';

import 'features/quran/presentation/screens/main_navigation_scaffold.dart';
import 'features/quran/presentation/bloc/surah_cubit.dart';
import 'features/quran/presentation/bloc/reading_progress_cubit.dart';
import 'features/quran/presentation/bloc/audio_player_cubit.dart';
import 'features/quran/presentation/bloc/bookmark_cubit.dart';

import 'features/quran/data/models/surah_model.dart';
import 'features/quran/data/models/tafsir_source_model.dart';
import 'features/quran/data/models/bookmark_model.dart';
import 'features/quran/data/models/reading_progress_model.dart';
import 'features/quran/data/models/verse_model.dart';

import 'features/auth/presentation/bloc/auth_cubit.dart';
import 'features/prayer/data/adhan_planner.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Hive.initFlutter();

  Hive.registerAdapter(SurahModelAdapter());
  Hive.registerAdapter(TafsirSourceModelAdapter());
  Hive.registerAdapter(BookmarkModelAdapter());
  Hive.registerAdapter(ReadingProgressModelAdapter());
  Hive.registerAdapter(VerseModelAdapter());

  await di.init();

  // Keep the queued adhan notifications topped up (no await: never delay start).
  refreshAdhanOnStart();

  runApp(const QuranApp());
}

class QuranApp extends StatelessWidget {
  const QuranApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => di.sl<ThemeCubit>(),
        ),
        BlocProvider(
          create: (_) => di.sl<AudioPlayerCubit>(),
        ),
        BlocProvider(
          create: (_) => di.sl<AuthCubit>(),
        ),
        BlocProvider(
          create: (_) => di.sl<SurahCubit>()..fetchSurahs(),
        ),
        BlocProvider(
          create: (_) => di.sl<ReadingProgressCubit>()..loadReadingProgress('default_user'),
        ),
        BlocProvider(
          create: (_) => di.sl<BookmarkCubit>()..fetchBookmarks('default_user'),
        ),
      ],
      child: BlocBuilder<ThemeCubit, ThemeMode>(
        builder: (context, themeMode) {
          return MaterialApp(
            title: 'قرآن مجيد',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: themeMode,
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [
              Locale('ar', 'SA'),
              Locale('en', 'US'),
            ],
            locale: const Locale('ar', 'SA'),
            home: const MainNavigationScaffold(),
          );
        },
      ),
    );
  }
}
