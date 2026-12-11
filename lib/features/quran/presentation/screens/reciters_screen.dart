import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_theme.dart';
import '../../data/models/reciter_model.dart';
import '../bloc/audio_player_cubit.dart';
import '../bloc/audio_player_state.dart';
import '../../data/datasources/favourite_reciter_store.dart';
import '../widgets/sheikh_avatar.dart';
import 'full_audio_player_screen.dart';

class RecitersScreen extends StatelessWidget {
  const RecitersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            'القراء والأصوات',
            style: TextStyle(
              color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
              fontWeight: FontWeight.bold,
              fontSize: 22,
            ),
          ),
          actions: [
            IconButton(
              icon: Icon(
                Icons.music_note,
                color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
              ),
              tooltip: 'المشغل الصوتي الكامل',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const FullAudioPlayerScreen()),
                );
              },
            ),
          ],
        ),
        body: ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          itemCount: ReciterModel.defaultReciters.length,
          itemBuilder: (context, index) {
            final reciter = ReciterModel.defaultReciters[index];
            return BlocBuilder<AudioPlayerCubit, AudioPlayerState>(
              builder: (context, state) {
                final isSelected = state.currentReciter.id == reciter.id;

                return Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isSelected
                          ? (isDark ? AppTheme.brightGold : AppTheme.deepGold)
                          : (isDark ? AppTheme.quranGold : AppTheme.lightCardBorder).withOpacity(0.5),
                      width: isSelected ? 2.0 : 1.0,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.04),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        SheikhAvatar(
                          reciter: reciter,
                          size: 68,
                          borderColor: isDark ? AppTheme.brightGold : AppTheme.quranGold,
                        ),

                        const SizedBox(width: 16),

                        // Info
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                reciter.name,
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: isDark ? AppTheme.darkTextPrimary : AppTheme.forestGreen,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                reciter.riwayah,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary,
                                ),
                              ),
                              if (reciter.bio.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Text(
                                  reciter.bio,
                                  style: TextStyle(
                                    fontFamily: 'Amiri',
                                    fontSize: 13,
                                    height: 1.5,
                                    color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 10),

                              // "استماع وتحميل" Button
                              InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () => _listen(context, reciter, state),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: (isDark ? AppTheme.forestGreen : const Color(0xFF1B4E40)),
                                    borderRadius: BorderRadius.circular(12),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.1),
                                        blurRadius: 4,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        'استماع',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
                                        ),
                                      ),
                                      SizedBox(width: 6),
                                      Icon(Icons.play_arrow_rounded, color: AppTheme.brightGold, size: 18),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              ListenableBuilder(
                                listenable: FavouriteReciterStore.instance,
                                builder: (context, _) {
                                  final isFavourite =
                                      FavouriteReciterStore.instance.isFavourite(reciter.id);
                                  return InkWell(
                                    borderRadius: BorderRadius.circular(12),
                                    onTap: () async {
                                      final store = FavouriteReciterStore.instance;
                                      if (isFavourite) {
                                        await store.clear();
                                      } else {
                                        await store.setFavourite(reciter.id);
                                        if (context.mounted) {
                                          context.read<AudioPlayerCubit>().setReciter(reciter);
                                        }
                                      }
                                    },
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          isFavourite ? Icons.star_rounded : Icons.star_border_rounded,
                                          size: 18,
                                          color: AppTheme.quranGold,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          isFavourite ? 'قارئي المفضل' : 'اجعله قارئي المفضل',
                                          style: TextStyle(
                                            fontFamily: 'Amiri',
                                            fontSize: 13,
                                            color: isFavourite
                                                ? AppTheme.quranGold
                                                : (isDark
                                                    ? AppTheme.darkTextSecondary
                                                    : AppTheme.lightTextSecondary),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

/// Starts a reciter and opens the player only when the sound actually started.
/// A recitation that will not load is reported where he tapped, instead of
/// leaving him on a silent player.
Future<void> _listen(BuildContext context, ReciterModel reciter, AudioPlayerState state) async {
  final cubit = context.read<AudioPlayerCubit>();
  cubit.setReciter(reciter);
  await cubit.playVerse(
    surahId: state.surahId,
    verseNumber: state.verseNumber,
    surahName: state.surahName,
    verseText: state.verseText,
    reciter: reciter,
  );
  if (!context.mounted) return;
  final error = cubit.state.playbackError;
  if (error != null) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(error, style: const TextStyle(fontFamily: 'Amiri')),
        action: SnackBarAction(label: 'إعادة المحاولة', onPressed: cubit.retryPlayback),
      ),
    );
    return;
  }
  await Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => const FullAudioPlayerScreen()),
  );
}
