import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/di/service_locator.dart';
import '../../../core/theme/app_theme.dart';
import '../../quran/data/datasources/word_audio_player.dart';
import '../../quran/data/datasources/word_audio_source.dart';
import '../../quran/domain/entities/verse.dart';
import '../../quran/domain/repositories/quran_repository.dart';
import '../domain/halaqa_session.dart';

String _arabicDigits(Object value) {
  const digits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
  return value
      .toString()
      .split('')
      .map((c) => int.tryParse(c) == null ? c : digits[int.parse(c)])
      .join();
}

/// A circle around one phone: the verses are shared out in turns, each turn has
/// the same time, and the phone moves to the next person when the turn ends.
class HalaqaScreen extends StatefulWidget {
  final int initialSurahId;
  final String initialSurahName;
  final Future<List<Verse>> Function(int surahId)? loadVerses;
  final WordAudioController? controller;

  const HalaqaScreen({
    super.key,
    this.initialSurahId = 1,
    this.initialSurahName = 'الفاتحة',
    this.loadVerses,
    this.controller,
  });

  @override
  State<HalaqaScreen> createState() => _HalaqaScreenState();
}

class _HalaqaScreenState extends State<HalaqaScreen> {
  late final WordAudioController _player = widget.controller ?? wordAudioPlayer;

  HalaqaSession? _session;
  Timer? _timer;
  bool _loading = false;
  String? _error;

  int _versesPerTurn = 2;
  int _secondsPerTurn = 60;

  @override
  void dispose() {
    _timer?.cancel();
    _player.stop();
    super.dispose();
  }

  Future<void> _begin() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final loader = widget.loadVerses ?? (id) => sl<QuranRepository>().getSurahVerses(id);
      final verses = await loader(widget.initialSurahId);
      if (!mounted) return;
      final refs = verses
          .where((v) => v.verseNumber > 0)
          .map((v) => HalaqaVerseRef(
                surahId: widget.initialSurahId,
                surahName: widget.initialSurahName,
                verseNumber: v.verseNumber,
                text: v.textUthmani,
              ))
          .toList();
      setState(() {
        _session = HalaqaSession(
          verses: refs,
          versesPerTurn: _versesPerTurn,
          secondsPerTurn: _secondsPerTurn,
        );
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'تعذر تحميل السورة';
        _loading = false;
      });
    }
  }

  void _startTurns() {
    final session = _session;
    if (session == null) return;
    session.start();
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final ranOut = session.tick();
      setState(() {});
      if (ranOut) {
        timer.cancel();
        _player.stop();
      }
    });
    setState(() {});
  }

  void _nextTurn() {
    final session = _session;
    if (session == null) return;
    _timer?.cancel();
    _player.stop();
    setState(() => session.nextTurn());
    if (session.isFinished) return;
    _startTurns();
  }

  Future<void> _listen() async {
    final session = _session;
    if (session == null) return;
    final turn = session.currentTurnVerses;
    if (turn.isEmpty) return;
    final first = turn.first;
    final words = WordAudioSource.splitVerse(first.text);
    if (words.isEmpty) return;
    await _player.start(
      WordAudioSource.urlsFor(
        surahId: first.surahId,
        verseNumber: first.verseNumber,
        wordCount: words.length,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppTheme.darkSurface : AppTheme.lightSurface;
    final accent = isDark ? AppTheme.brightGold : AppTheme.forestGreen;
    final secondary = isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary;
    final session = _session;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: isDark ? AppTheme.darkBackground : AppTheme.lightBackground,
        appBar: AppBar(
          title: const Text(
            'حلقة',
            style: TextStyle(fontFamily: 'Amiri', fontWeight: FontWeight.bold),
          ),
          actions: [
            if (session != null)
              IconButton(
                icon: const Icon(Icons.restart_alt_rounded),
                tooltip: 'إعادة الحلقة من البداية',
                onPressed: () {
                  _timer?.cancel();
                  setState(() => session.restart());
                },
              ),
          ],
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: _loading
                ? Center(child: CircularProgressIndicator(color: accent))
                : _error != null
                    ? Center(
                        child: Text(_error!,
                            style: TextStyle(fontFamily: 'Amiri', fontSize: 18, color: secondary)),
                      )
                    : session == null
                        ? _setup(surface: surface, accent: accent, secondary: secondary)
                        : _circle(session,
                            surface: surface, accent: accent, secondary: secondary),
          ),
        ),
      ),
    );
  }

  Widget _setup({required Color surface, required Color accent, required Color secondary}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'سورة ${widget.initialSurahName}',
          style: TextStyle(fontFamily: 'Amiri', fontSize: 22, fontWeight: FontWeight.bold, color: accent),
        ),
        const SizedBox(height: 6),
        Text(
          'الآيات تُوزَّع أدواراً بالتساوي، ولكل دور الوقت نفسه. يقرأ صاحب الدور آياته، ثم يمرّر الهاتف لمن بعده.',
          style: TextStyle(fontFamily: 'Amiri', fontSize: 14, height: 1.6, color: secondary),
        ),
        const SizedBox(height: 18),
        Text('آيات في الدور', style: TextStyle(fontFamily: 'Amiri', fontSize: 15, color: accent)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            for (final count in [1, 2, 3, 5])
              ChoiceChip(
                label: Text(_arabicDigits(count),
                    style: TextStyle(fontFamily: 'Amiri', color: count == _versesPerTurn ? Colors.white : accent)),
                selected: count == _versesPerTurn,
                selectedColor: accent,
                backgroundColor: surface,
                onSelected: (_) => setState(() => _versesPerTurn = count),
              ),
          ],
        ),
        const SizedBox(height: 18),
        Text('وقت الدور', style: TextStyle(fontFamily: 'Amiri', fontSize: 15, color: accent)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            for (final seconds in [30, 60, 90, 120])
              ChoiceChip(
                label: Text('${_arabicDigits(seconds)} ثانية',
                    style: TextStyle(fontFamily: 'Amiri', color: seconds == _secondsPerTurn ? Colors.white : accent)),
                selected: seconds == _secondsPerTurn,
                selectedColor: accent,
                backgroundColor: surface,
                onSelected: (_) => setState(() => _secondsPerTurn = seconds),
              ),
          ],
        ),
        const Spacer(),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: _begin,
            style: FilledButton.styleFrom(
              backgroundColor: accent,
              foregroundColor: isDarkOn(context) ? AppTheme.forestGreen : Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            child: const Text('ابدأ الحلقة', style: TextStyle(fontFamily: 'Amiri', fontSize: 18)),
          ),
        ),
      ],
    );
  }

  bool isDarkOn(BuildContext context) => Theme.of(context).brightness == Brightness.dark;

  Widget _circle(
    HalaqaSession session, {
    required Color surface,
    required Color accent,
    required Color secondary,
  }) {
    if (session.isFinished) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_circle_rounded, size: 64, color: accent),
            const SizedBox(height: 14),
            Text(
              'انتهت الحلقة',
              style: TextStyle(fontFamily: 'Amiri', fontSize: 24, fontWeight: FontWeight.bold, color: accent),
            ),
            const SizedBox(height: 8),
            Text(
              '${_arabicDigits(session.turnsFinished)} دوراً • ${_arabicDigits(session.verses.length)} آية',
              style: TextStyle(fontFamily: 'Amiri', fontSize: 16, color: secondary),
            ),
            const SizedBox(height: 20),
            OutlinedButton(
              onPressed: () {
                session.restart();
                setState(() {});
              },
              child: const Text('حلقة أخرى', style: TextStyle(fontFamily: 'Amiri')),
            ),
          ],
        ),
      );
    }

    final turn = session.currentTurnVerses;
    return Column(
      children: [
        Row(
          children: [
            Text(
              'الدور ${_arabicDigits(session.turnIndex + 1)} من ${_arabicDigits(session.turnCount)}',
              style: TextStyle(fontFamily: 'Amiri', fontSize: 16, fontWeight: FontWeight.bold, color: accent),
            ),
            const Spacer(),
            Icon(Icons.timer_outlined, size: 18, color: secondary),
            const SizedBox(width: 4),
            Text(
              '${_arabicDigits(session.secondsLeft)} ث',
              style: TextStyle(
                fontFamily: 'Amiri',
                fontSize: 16,
                color: session.secondsLeft <= 10 ? Colors.redAccent : secondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Expanded(
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: (isDarkOn(context) ? AppTheme.brightGold : AppTheme.deepGold).withValues(alpha: 0.45),
              ),
            ),
            child: SingleChildScrollView(
              child: Column(
                children: [
                  for (final verse in turn)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Column(
                        children: [
                          Text(
                            verse.text,
                            textAlign: TextAlign.center,
                            textDirection: TextDirection.rtl,
                            style: TextStyle(
                              fontFamily: 'Amiri Quran',
                              fontSize: 26,
                              height: 2.0,
                              color: isDarkOn(context)
                                  ? AppTheme.darkTextPrimary
                                  : AppTheme.lightTextPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${verse.surahName} • ${_arabicDigits(verse.verseNumber)}',
                            style: TextStyle(fontFamily: 'Amiri', fontSize: 12, color: secondary),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            IconButton.filledTonal(
              onPressed: _listen,
              icon: const Icon(Icons.play_arrow_rounded),
              tooltip: 'استماع للآية الأولى',
            ),
            if (!session.isRunning)
              FilledButton(
                onPressed: _startTurns,
                style: FilledButton.styleFrom(backgroundColor: accent),
                child: const Text('ابدأ الوقت', style: TextStyle(fontFamily: 'Amiri')),
              )
            else
              OutlinedButton(
                onPressed: () {
                  session.pause();
                  _timer?.cancel();
                  setState(() {});
                },
                child: const Text('إيقاف مؤقت', style: TextStyle(fontFamily: 'Amiri')),
              ),
            FilledButton.tonal(
              onPressed: _nextTurn,
              child: const Text('مرّر الهاتف', style: TextStyle(fontFamily: 'Amiri')),
            ),
          ],
        ),
        const SizedBox(height: 6),
      ],
    );
  }
}
