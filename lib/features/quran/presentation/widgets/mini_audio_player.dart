import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_theme.dart';
import '../bloc/audio_player_cubit.dart';
import '../bloc/audio_player_state.dart';
import 'sheikh_avatar.dart';
import '../screens/full_audio_player_screen.dart';

class MiniAudioPlayer extends StatelessWidget {
  const MiniAudioPlayer({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AudioPlayerCubit, AudioPlayerState>(
      builder: (context, state) {
        if (!state.isMiniPlayerVisible) return const SizedBox.shrink();

        final progress = (state.duration.inMilliseconds > 0)
            ? (state.position.inMilliseconds / state.duration.inMilliseconds).clamp(0.0, 1.0)
            : 0.0;

        return Directionality(
          textDirection: TextDirection.rtl,
          child: Container(
            margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            decoration: BoxDecoration(
              color: AppTheme.deepEmerald,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppTheme.quranGold.withOpacity(0.6), width: 1.2),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.35),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const FullAudioPlayerScreen(),
                    ),
                  );
                },
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Mini linear progress indicator at the top
                    ClipRRect(
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 2.5,
                        backgroundColor: Colors.white12,
                        valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.brightGold),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      child: Row(
                        children: [
                          // Play / Pause, or a retry when the verse would not
                          // load. Without this the mini player sits there
                          // doing nothing when tapped.
                          IconButton(
                            icon: Icon(
                              state.playbackError != null
                                  ? Icons.refresh_rounded
                                  : (state.isPlaying ? Icons.pause_circle_filled : Icons.play_circle_fill),
                              color: AppTheme.brightGold,
                              size: 34,
                            ),
                            tooltip: state.playbackError != null ? 'إعادة المحاولة' : null,
                            onPressed: () {
                              final cubit = context.read<AudioPlayerCubit>();
                              if (cubit.state.playbackError != null) {
                                cubit.retryPlayback();
                              } else {
                                cubit.togglePlayPause();
                              }
                            },
                          ),

                          const SizedBox(width: 6),

                          // Surah & Sheikh Info
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '${state.surahName} - آية (${state.verseNumber})',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppTheme.brightGold,
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  state.playbackError ?? state.currentReciter.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: state.playbackError != null
                                        ? Colors.orangeAccent
                                        : AppTheme.quranGold.withOpacity(0.8),
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          SheikhAvatar(
                            reciter: state.currentReciter,
                            size: 38,
                            borderWidth: 1.5,
                          ),

                          // Close Button
                          IconButton(
                            icon: const Icon(Icons.close, color: Colors.white70, size: 20),
                            onPressed: () {
                              context.read<AudioPlayerCubit>().dismissMiniPlayer();
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
