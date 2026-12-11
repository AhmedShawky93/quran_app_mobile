import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_theme.dart';
import '../../data/models/reciter_model.dart';
import '../bloc/audio_player_cubit.dart';
import '../bloc/audio_player_state.dart';
import '../widgets/sheikh_avatar.dart';

class FullAudioPlayerScreen extends StatefulWidget {
  const FullAudioPlayerScreen({super.key});

  @override
  State<FullAudioPlayerScreen> createState() => _FullAudioPlayerScreenState();
}

class _FullAudioPlayerScreenState extends State<FullAudioPlayerScreen> with SingleTickerProviderStateMixin {
  late AnimationController _waveController;

  @override
  void initState() {
    super.initState();
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _waveController.dispose();
    super.dispose();
  }

  String _formatDuration(Duration d) {
    final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: isDark ? AppTheme.darkBackground : AppTheme.lightBackground,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.arrow_back_ios_new, color: isDark ? AppTheme.brightGold : AppTheme.forestGreen),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(
            'المشغل الصوتي الكامل',
            style: TextStyle(
              color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
              fontWeight: FontWeight.bold,
              fontSize: 20,
            ),
          ),
          actions: [
            IconButton(
              icon: Icon(Icons.queue_music, color: isDark ? AppTheme.brightGold : AppTheme.forestGreen),
              onPressed: () {
                // Show reciter quick switcher
                _showRecitersSheet(context);
              },
            ),
          ],
        ),
        body: BlocBuilder<AudioPlayerCubit, AudioPlayerState>(
          builder: (context, state) {
            return SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                child: Column(
                  children: [
                    const SizedBox(height: 10),

                    // Sheikh Avatar in Islamic Mandala Frame
                    Center(
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // Outer decorative glow/ring
                          Container(
                            width: 210,
                            height: 210,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  (isDark ? AppTheme.quranGold : AppTheme.deepGold).withOpacity(0.25),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                          // Golden ornate border
                          SheikhAvatar(
                            reciter: state.currentReciter,
                            size: 176,
                            borderWidth: 3.5,
                            borderColor: isDark ? AppTheme.brightGold : AppTheme.quranGold,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 22),

                    // Surah Name Calligraphy Style
                    Text(
                      state.surahName,
                      style: TextStyle(
                        color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        fontFamilyFallback: AppTheme.arabicFontFallback,
                      ),
                    ),
                    const SizedBox(height: 4),

                    // Reciter Name & Riwayah
                    Text(
                      '${state.currentReciter.name} (${state.currentReciter.riwayah})',
                      style: TextStyle(
                        color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary,
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                    ),

                    const SizedBox(height: 18),

                    // Current Verse Card
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                      decoration: BoxDecoration(
                        color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: (isDark ? AppTheme.quranGold : AppTheme.lightCardBorder).withOpacity(0.6),
                        ),
                      ),
                      child: Text(
                        '﴿ ${state.verseText} ﴾',
                        textAlign: TextAlign.center,
                        textDirection: TextDirection.rtl,
                        style: TextStyle(
                          color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
                          fontSize: 18,
                          height: 1.9,
                          fontWeight: FontWeight.bold,
                          fontFamilyFallback: AppTheme.arabicFontFallback,
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Animated Interactive Waveform
                    AnimatedBuilder(
                      animation: _waveController,
                      builder: (context, child) {
                        return SizedBox(
                          height: 52,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(34, (index) {
                              final waveOffset = (index * 0.18);
                              final animVal = state.isPlaying
                                  ? (0.2 + 0.8 * ((_waveController.value + waveOffset) % 1.0))
                                  : 0.25;
                              final barHeight = (animVal * 44).clamp(6.0, 48.0);

                              return Container(
                                width: 3.8,
                                height: barHeight,
                                margin: const EdgeInsets.symmetric(horizontal: 2.2),
                                decoration: BoxDecoration(
                                  color: isDark ? AppTheme.brightGold : AppTheme.deepGold,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              );
                            }),
                          ),
                        );
                      },
                    ),

                    const SizedBox(height: 16),

                    // Slider & Timestamps
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        activeTrackColor: isDark ? AppTheme.brightGold : AppTheme.deepGold,
                        inactiveTrackColor: (isDark ? AppTheme.quranGold : AppTheme.lightCardBorder).withOpacity(0.3),
                        thumbColor: isDark ? AppTheme.brightGold : AppTheme.deepGold,
                        trackHeight: 4,
                        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
                      ),
                      child: Slider(
                        value: state.duration.inMilliseconds > 0
                            ? state.position.inMilliseconds.clamp(0, state.duration.inMilliseconds).toDouble()
                            : 0.0,
                        max: state.duration.inMilliseconds > 0 ? state.duration.inMilliseconds.toDouble() : 1.0,
                        onChanged: (val) {
                          context.read<AudioPlayerCubit>().seek(Duration(milliseconds: val.toInt()));
                        },
                      ),
                    ),

                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _formatDuration(state.position),
                            style: TextStyle(
                              color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary,
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            _formatDuration(state.duration),
                            style: TextStyle(
                              color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    // A recitation that would not load says so, with a retry,
                    // instead of a player that looks like it is playing.
                    if (state.playbackError != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.cloud_off_rounded, size: 18, color: Colors.orangeAccent),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                state.playbackError!,
                                style: const TextStyle(fontFamily: 'Amiri', fontSize: 13),
                              ),
                            ),
                            TextButton(
                              onPressed: context.read<AudioPlayerCubit>().retryPlayback,
                              child: const Text('إعادة المحاولة', style: TextStyle(fontFamily: 'Amiri')),
                            ),
                          ],
                        ),
                      ),

                    // Main Playback Controls Row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Repeat Button
                        IconButton(
                          icon: Icon(
                            state.isRepeating ? Icons.repeat_one : Icons.repeat,
                            color: state.isRepeating ? AppTheme.brightGold : (isDark ? Colors.white60 : Colors.black45),
                            size: 26,
                          ),
                          onPressed: () {
                            context.read<AudioPlayerCubit>().toggleRepeat();
                          },
                        ),
                        const SizedBox(width: 10),

                        // Repeat this verse a few times
                        IconButton(
                          icon: Icon(
                            state.verseRepeats > 0 ? Icons.replay_circle_filled : Icons.replay,
                            color: state.verseRepeats > 0
                                ? AppTheme.brightGold
                                : (isDark ? Colors.white60 : Colors.black45),
                            size: 24,
                          ),
                          tooltip: state.verseRepeats > 0
                              ? 'تكرار الآية ${state.verseRepeats} مرات'
                              : 'تكرار الآية',
                          onPressed: () => _openVerseRepeatSheet(context, state.verseRepeats),
                        ),
                        const SizedBox(width: 10),

                        // Stop at the end of this verse
                        IconButton(
                          icon: Icon(
                            state.stopAfterVerse ? Icons.stop_circle : Icons.stop_circle_outlined,
                            color: state.stopAfterVerse
                                ? AppTheme.brightGold
                                : (isDark ? Colors.white60 : Colors.black45),
                            size: 24,
                          ),
                          tooltip: state.stopAfterVerse ? 'سيتوقف بعد هذه الآية' : 'التوقف بعد هذه الآية',
                          onPressed: () {
                            context.read<AudioPlayerCubit>().toggleStopAfterVerse();
                          },
                        ),
                        const SizedBox(width: 10),

                        // Sleep timer
                        IconButton(
                          icon: Icon(
                            state.sleepMinutesLeft > 0 ? Icons.bedtime : Icons.bedtime_outlined,
                            color: state.sleepMinutesLeft > 0
                                ? AppTheme.brightGold
                                : (isDark ? Colors.white60 : Colors.black45),
                            size: 24,
                          ),
                          tooltip: state.sleepMinutesLeft > 0
                              ? 'مؤقت النوم: باقٍ ${state.sleepMinutesLeft} دقيقة'
                              : 'مؤقت النوم',
                          onPressed: () => _openSleepTimerSheet(context, state.sleepMinutesLeft),
                        ),
                        const SizedBox(width: 10),

                        // Previous Verse
                        IconButton(
                          icon: Icon(
                            Icons.skip_next,
                            color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
                            size: 34,
                          ),
                          tooltip: 'الآية السابقة',
                          onPressed: () {
                            context.read<AudioPlayerCubit>().playPreviousVerse();
                          },
                        ),
                        const SizedBox(width: 16),

                        // Large Play/Pause Button
                        GestureDetector(
                          onTap: () {
                            context.read<AudioPlayerCubit>().togglePlayPause();
                          },
                          child: Container(
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const RadialGradient(
                                colors: [AppTheme.brightGold, AppTheme.quranGold],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: AppTheme.quranGold.withOpacity(0.4),
                                  blurRadius: 16,
                                  spreadRadius: 2,
                                ),
                              ],
                            ),
                            child: Icon(
                              state.isPlaying ? Icons.pause : Icons.play_arrow,
                              color: AppTheme.deepEmerald,
                              size: 40,
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),

                        // Next Verse
                        IconButton(
                          icon: Icon(
                            Icons.skip_previous,
                            color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
                            size: 34,
                          ),
                          tooltip: 'الآية التالية',
                          onPressed: () {
                            context.read<AudioPlayerCubit>().playNextVerse();
                          },
                        ),
                        const SizedBox(width: 14),

                        // Speed Picker
                        TextButton(
                          onPressed: () {
                            final speeds = [0.75, 1.0, 1.25, 1.5];
                            final curIdx = speeds.indexOf(state.speed);
                            final nextSpeed = speeds[(curIdx + 1) % speeds.length];
                            context.read<AudioPlayerCubit>().changeSpeed(nextSpeed);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: (isDark ? AppTheme.brightGold : AppTheme.deepGold).withOpacity(0.5),
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${state.speed}x',
                              style: TextStyle(
                                color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  void _showRecitersSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Directionality(
          textDirection: TextDirection.rtl,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'اختر القارئ',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
                    ),
                  ),
                  const Divider(),
                  ...ReciterModel.defaultReciters.map((reciter) {
                    return ListTile(
                      leading: SheikhAvatar(reciter: reciter, size: 42),
                      title: Text(reciter.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(reciter.riwayah),
                      onTap: () {
                        Navigator.pop(sheetContext);
                        final curState = context.read<AudioPlayerCubit>().state;
                        context.read<AudioPlayerCubit>().playVerse(
                              surahId: curState.surahId,
                              verseNumber: curState.verseNumber,
                              surahName: curState.surahName,
                              verseText: curState.verseText,
                              reciter: reciter,
                            );
                      },
                    );
                  }),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _openSleepTimerSheet(BuildContext context, int minutesLeft) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppTheme.brightGold : AppTheme.forestGreen;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetContext) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'مؤقت النوم',
                  style: TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: accent,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  minutesLeft > 0
                      ? 'يتوقف التشغيل بعد $minutesLeft دقيقة.'
                      : 'يتوقف التشغيل وحده بعد الوقت الذي تختاره.',
                  style: TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 14,
                    color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final minutes in [15, 30, 45, 60])
                      ActionChip(
                        label: Text(
                          '$minutes دقيقة',
                          style: const TextStyle(fontFamily: 'Amiri'),
                        ),
                        onPressed: () {
                          context.read<AudioPlayerCubit>().startSleepTimer(Duration(minutes: minutes));
                          Navigator.pop(sheetContext);
                        },
                      ),
                    if (minutesLeft > 0)
                      ActionChip(
                        avatar: const Icon(Icons.close_rounded, size: 16),
                        label: const Text('إلغاء المؤقت', style: TextStyle(fontFamily: 'Amiri')),
                        onPressed: () {
                          context.read<AudioPlayerCubit>().cancelSleepTimer();
                          Navigator.pop(sheetContext);
                        },
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _openVerseRepeatSheet(BuildContext context, int repeats) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppTheme.brightGold : AppTheme.forestGreen;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetContext) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'تكرار الآية',
                  style: TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: accent,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  repeats > 0
                      ? 'الآية الحالية تُكرر $repeats مرات ثم يتوقف التشغيل.'
                      : 'تُكرر الآية التي تستمع إليها الآن ثم يتوقف التشغيل.',
                  style: TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 14,
                    color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final times in [3, 5, 7, 10])
                      ActionChip(
                        label: Text('$times مرات', style: const TextStyle(fontFamily: 'Amiri')),
                        onPressed: () {
                          context.read<AudioPlayerCubit>().repeatCurrentVerse(times);
                          Navigator.pop(sheetContext);
                        },
                      ),
                    if (repeats > 0)
                      ActionChip(
                        avatar: const Icon(Icons.close_rounded, size: 16),
                        label: const Text('إيقاف التكرار', style: TextStyle(fontFamily: 'Amiri')),
                        onPressed: () {
                          context.read<AudioPlayerCubit>().stopRepeatingVerse();
                          Navigator.pop(sheetContext);
                        },
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
