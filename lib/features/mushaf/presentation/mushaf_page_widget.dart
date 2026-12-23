import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../domain/mushaf_models.dart';

/// Renders one page of the Madani mushaf: fifteen fixed line slots, Uthmani
/// script, inline ayah markers, surah band, basmala, paper frame, page number.
///
/// Consecutive text lines are laid out as one justified paragraph, so every
/// line is stretched flush to both edges the way a printed mushaf is. The font
/// size is fitted to the widest line with a small safety margin; justification
/// then absorbs the remainder.
class MushafPageWidget extends StatefulWidget {
  final MushafPage page;
  final MushafIndex index;
  final String? highlightVerseKey;
  final void Function(String verseKey) onVerseTap;
  final bool dark;

  const MushafPageWidget({
    super.key,
    required this.page,
    required this.index,
    required this.onVerseTap,
    this.highlightVerseKey,
    this.dark = false,
  });

  @override
  State<MushafPageWidget> createState() => _MushafPageWidgetState();
}

class _MushafPageWidgetState extends State<MushafPageWidget> {
  static const Color _paperTop = Color(0xFFFCF8EE);
  static const Color _paperBottom = Color(0xFFF5EEDA);
  static const Color _paperTopDark = Color(0xFF17140F);
  static const Color _paperBottomDark = Color(0xFF0F0D09);
  static const Color _frame = Color(0xFFC2A05A);
  static const Color _frameDark = Color(0xFF6D5628);
  static const Color _ink = Color(0xFF2B2419);
  static const Color _inkDark = Color(0xFFF0E7D2);
  static const Color _gold = Color(0xFF8B6A2A);
  static const Color _goldDark = Color(0xFFD9B564);
  static const Color _green = Color(0xFF2B2419);
  static const Color _greenDark = Color(0xFFF0E7D2);
  /// شريط السورة الملوّن أعلى الصفحة التي تبدأ سورة.
  static const Color _bandGreen = Color(0xFF14543F);
  static const Color _bandGreenDark = Color(0xFF123F2F);
  static const Color _bandInk = Color(0xFFF6ECD2);
  /// The thin rules a printed page puts under every line of text.
  static const Color _rule = Color(0xFFD8CDB4);
  static const Color _ruleDark = Color(0xFF332C20);

  final Map<String, TapGestureRecognizer> _recognizers = {};

  @override
  void dispose() {
    for (final r in _recognizers.values) {
      r.dispose();
    }
    super.dispose();
  }

  TapGestureRecognizer _recognizerFor(String verseKey) {
    return _recognizers.putIfAbsent(
      verseKey,
      () => TapGestureRecognizer()..onTap = () => widget.onVerseTap(verseKey),
    );
  }

  /// The surah the page opens with, which is what the printed mushaf prints in
  /// the top margin (a page can start one surah and end another).
  MushafSurahInfo get _pageOpeningSurah {
    for (final row in widget.page.rows) {
      if (row.type == MushafRowType.text && row.tokens.isNotEmpty) {
        final id = int.tryParse(row.tokens.first.verseKey.split(':').first);
        if (id != null) return widget.index.surahById(id);
      }
    }
    return widget.index.surahAtPage(widget.page.page);
  }

  /// A page opens a surah when its first text verse is verse one, or when a
  /// surah row comes before the first text row.
  bool get _opensSurah {
    for (final row in widget.page.rows) {
      if (row.type == MushafRowType.surah) return true;
      if (row.type == MushafRowType.text && row.tokens.isNotEmpty) {
        final ayah = int.tryParse(row.tokens.first.verseKey.split(':').last);
        return ayah == 1;
      }
    }
    return false;
  }

  List<MushafRow> get _rows {
    final rows = widget.page.rows;
    if (widget.page.page != 1) return rows;
    // Al-Fatiha is a short page: centre it vertically like the printed mushaf.
    final blanks = rows.where((r) => r.type == MushafRowType.blank).length;
    if (blanks < 4) return rows;
    final body = rows.where((r) => r.type != MushafRowType.blank).toList();
    final top = blanks ~/ 2;
    return [
      ...List<MushafRow>.filled(top, const MushafRow(type: MushafRowType.blank)),
      ...body,
      ...List<MushafRow>.filled(blanks - top, const MushafRow(type: MushafRowType.blank)),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final dark = widget.dark;
    final frame = dark ? _frameDark : _frame;
    final ink = dark ? _inkDark : _ink;
    final gold = dark ? _goldDark : _gold;
    final green = dark ? _greenDark : _green;
    final surah = _pageOpeningSurah;

    return Container(
      color: dark ? const Color(0xFF0B0A08) : const Color(0xFFE9DFC6),
      padding: const EdgeInsets.fromLTRB(8, 2, 8, 6),
      child: Column(
        children: [
          _buildHeader(surah, ink, gold, dark),
          const SizedBox(height: 3),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                border: Border.all(color: frame, width: 1.1),
                borderRadius: BorderRadius.circular(3),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: dark
                      ? const [_paperTopDark, _paperBottomDark]
                      : const [_paperTop, _paperBottom],
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: dark ? 0.45 : 0.10),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              padding: const EdgeInsets.all(3),
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(color: frame.withValues(alpha: 0.55), width: 0.8),
                ),
                padding: const EdgeInsets.fromLTRB(8, 5, 8, 2),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final rows = _rows;
                    final slot = (constraints.maxHeight - 14) / 15;
                    final fontSize = _fitFontSize(rows, constraints.maxWidth);
                    return Stack(
                      children: [
                        // A ruled page, the way a printed mushaf is set: one
                        // faint line under every line of text.
                        Positioned.fill(
                          child: CustomPaint(
                            painter: _RuledLines(
                              slot: slot,
                              color: dark ? _ruleDark : _rule,
                            ),
                          ),
                        ),
                        Column(
                          children: [
                            ..._buildSlots(rows, slot, fontSize, ink, gold, green),
                            const Spacer(),
                            _PageNumber(number: widget.page.page, color: gold),
                          ],
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Font size at which the widest line of the page still fits, with a small
  /// margin so justification never has to overflow.
  double _fitFontSize(List<MushafRow> rows, double maxWidth) {
    const base = 40.0;
    var widest = 0.0;
    for (final row in rows) {
      if (row.type != MushafRowType.text || row.tokens.isEmpty) continue;
      final painter = TextPainter(
        text: TextSpan(text: _plainText(row), style: _measureStyle(base)),
        textDirection: TextDirection.rtl,
        maxLines: 1,
        textScaler: TextScaler.noScaling,
      )..layout();
      if (painter.width > widest) widest = painter.width;
    }
    if (widest <= 0) return 20;
    return (base * (maxWidth / widest) * 0.93).clamp(6.0, 60.0);
  }

  TextStyle _measureStyle(double size) => TextStyle(
        fontFamily: 'Amiri Quran',
        fontSize: size,
        color: _ink,
        height: 1.0,
      );

  String _plainText(MushafRow row) {
    final buffer = StringBuffer();
    for (var i = 0; i < row.tokens.length; i++) {
      if (i > 0) buffer.write(' ');
      final token = row.tokens[i];
      buffer.write(token.isAyahEnd
          ? '\u06DD${toArabicDigits(token.verseKey.split(':').last)}'
          : token.text);
    }
    return buffer.toString();
  }

  List<Widget> _buildSlots(
    List<MushafRow> rows,
    double slot,
    double fontSize,
    Color ink,
    Color gold,
    Color green,
  ) {
    final widgets = <Widget>[];
    var i = 0;
    while (i < rows.length) {
      final row = rows[i];
      if (row.type == MushafRowType.text) {
        final lines = <MushafRow>[];
        while (i < rows.length && rows[i].type == MushafRowType.text) {
          lines.add(rows[i]);
          i++;
        }
        widgets.add(
          SizedBox(
            height: slot * lines.length,
            child: _buildTextBlock(lines, slot, fontSize, ink, gold),
          ),
        );
        continue;
      }
      widgets.add(SizedBox(height: slot, child: _buildSpecialRow(row, slot, fontSize, gold, green)));
      i++;
    }
    return widgets;
  }

  Widget _buildTextBlock(
    List<MushafRow> lines,
    double slot,
    double fontSize,
    Color ink,
    Color gold,
  ) {
    final baseStyle = TextStyle(
      fontFamily: 'Amiri Quran',
      fontSize: fontSize,
      color: ink,
      height: slot / fontSize,
    );

    final children = <InlineSpan>[];
    for (var li = 0; li < lines.length; li++) {
      if (li > 0) children.add(const TextSpan(text: '\n'));
      children.addAll(_verseSpans(lines[li], baseStyle, gold));
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: RichText(
        textAlign: TextAlign.justify,
        softWrap: false,
        text: TextSpan(style: baseStyle, children: children),
      ),
    );
  }

  List<InlineSpan> _verseSpans(MushafRow row, TextStyle style, Color gold) {
    final spans = <InlineSpan>[];
    final buffer = StringBuffer();
    var currentKey = '';

    void flush() {
      if (buffer.isEmpty) return;
      final text = buffer.toString();
      buffer.clear();
      final highlighted =
          widget.highlightVerseKey != null && currentKey == widget.highlightVerseKey;
      spans.add(
        TextSpan(
          text: text,
          style: highlighted ? style.copyWith(backgroundColor: gold.withValues(alpha: 0.20)) : null,
          recognizer: currentKey.isEmpty ? null : _recognizerFor(currentKey),
        ),
      );
    }

    for (var i = 0; i < row.tokens.length; i++) {
      final token = row.tokens[i];
      if (token.verseKey != currentKey) {
        flush();
        currentKey = token.verseKey;
        if (i > 0) buffer.write(' ');
      } else if (buffer.isNotEmpty) {
        buffer.write(' ');
      }
      buffer.write(token.isAyahEnd
          ? '\u06DD${toArabicDigits(token.verseKey.split(':').last)}'
          : token.text);
    }
    flush();
    return spans;
  }

  Widget _buildSpecialRow(
    MushafRow row,
    double slot,
    double fontSize,
    Color gold,
    Color green,
  ) {
    switch (row.type) {
      case MushafRowType.surah:
        final surahId = row.surahId ?? 1;
        final name = widget.index.surahById(surahId).name;
        // A page that opens this surah already names it in the green band at
        // the head of the page, so the in-flow row is only the divider there.
        final namedAbove = _opensSurah && surahId == _pageOpeningSurah.id;
        return _SurahBand(
          name: name,
          gold: gold,
          green: green,
          height: slot,
          showName: !namedAbove,
        );
      case MushafRowType.basmala:
        return Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text.rich(
              TextSpan(
                text: 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
                style: TextStyle(
                  fontFamily: 'Amiri Quran',
                  fontSize: fontSize * 1.12,
                  color: green,
                  height: 1.0,
                  decoration: TextDecoration.none,
                ),
              ),
            ),
          ),
        );
      default:
        return const SizedBox.shrink();
    }
  }

  /// Top margin: juz and page number on one line, and — on a page that opens
  /// a surah — the green surah band under it, the way a printed mushaf marks a
  /// new surah at the head of the page. Mid-surah pages get a quiet
  /// continuation label instead, so the reader always knows where they are
  /// without a second title competing with the page's own surah line.
  Widget _buildHeader(
    MushafSurahInfo surah,
    Color ink,
    Color gold,
    bool dark,
  ) {
    final opens = _opensSurah;
    final juzLabel = 'الجزء ${arabicOrdinal(widget.page.juz)}';
    final bar = SizedBox(
      height: 22,
      child: Row(
        children: [
          Expanded(
            child: Text.rich(
              TextSpan(
                text: juzLabel,
                style: TextStyle(
                  fontSize: 11,
                  fontFamily: 'Amiri',
                  color: ink.withValues(alpha: 0.8),
                  decoration: TextDecoration.none,
                ),
              ),
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 1),
            decoration: BoxDecoration(
              border: Border.all(color: gold.withValues(alpha: 0.8), width: 0.9),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text.rich(
              TextSpan(
                text: toArabicDigits(widget.page.page),
                style: TextStyle(
                  fontSize: 12,
                  fontFamily: 'Amiri',
                  fontWeight: FontWeight.bold,
                  color: gold,
                  decoration: TextDecoration.none,
                ),
              ),
            ),
          ),
          Expanded(
            child: Text.rich(
              TextSpan(
                text: opens ? '' : 'تَتِمَّةُ سُورَةِ ${surah.name}',
                style: TextStyle(
                  fontSize: 10.5,
                  fontFamily: 'Amiri',
                  color: ink.withValues(alpha: 0.62),
                  decoration: TextDecoration.none,
                ),
              ),
              textAlign: TextAlign.left,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );

    if (!opens) return bar;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        bar,
        const SizedBox(height: 2),
        Container(
          height: 21,
          margin: const EdgeInsets.symmetric(horizontal: 2),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: dark
                  ? const [_bandGreenDark, Color(0xFF0C2E22)]
                  : const [_bandGreen, Color(0xFF0E4130)],
            ),
            borderRadius: BorderRadius.circular(3),
            border: Border.all(
              color: gold.withValues(alpha: dark ? 0.55 : 0.45),
              width: 0.8,
            ),
          ),
          alignment: Alignment.center,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _Diamond(size: 3.4, color: gold.withValues(alpha: 0.85)),
                const SizedBox(width: 8),
                Text.rich(
                  TextSpan(
                    text: 'سُورَةُ ${surah.name}',
                    style: const TextStyle(
                      fontFamily: 'Amiri',
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      color: _bandInk,
                      height: 1.0,
                      decoration: TextDecoration.none,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _Diamond(size: 3.4, color: gold.withValues(alpha: 0.85)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SurahBand extends StatelessWidget {
  final String name;
  final Color gold;
  final Color green;
  final double height;
  final bool showName;

  const _SurahBand({
    required this.name,
    required this.gold,
    required this.green,
    required this.height,
    this.showName = true,
  });

  @override
  Widget build(BuildContext context) {
    // The printed page sets the surah name as a title between two rules, with
    // small ornaments either side, rather than inside a filled band.
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _OrnamentRule(color: gold.withValues(alpha: 0.75), ornament: gold),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _Diamond(size: height * 0.16, color: gold.withValues(alpha: 0.9)),
              if (showName) ...[
                const SizedBox(width: 10),
                Text.rich(
                  TextSpan(
                    text: 'سُورَةُ $name',
                    style: TextStyle(
                      fontFamily: 'Amiri',
                      fontWeight: FontWeight.bold,
                      fontSize: height * 0.5,
                      color: green,
                      height: 1.0,
                      decoration: TextDecoration.none,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
              ] else
                const SizedBox(width: 26),
              _Diamond(size: height * 0.16, color: gold.withValues(alpha: 0.9)),
            ],
          ),
        ),
        const SizedBox(height: 2),
        _OrnamentRule(color: gold.withValues(alpha: 0.75), ornament: gold),
      ],
    );
  }
}

/// A hairline with a small diamond in its middle, used above and below the
/// surah title.
class _OrnamentRule extends StatelessWidget {
  final Color color;
  final Color ornament;

  const _OrnamentRule({required this.color, required this.ornament});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: Row(
        children: [
          Expanded(child: Container(height: 0.7, color: color)),
          const SizedBox(width: 6),
          _Diamond(size: 3.4, color: ornament),
          const SizedBox(width: 6),
          Expanded(child: Container(height: 0.7, color: color)),
        ],
      ),
    );
  }
}

/// The faint rules a printed page puts under every line of text.
class _RuledLines extends CustomPainter {
  final double slot;
  final Color color;

  const _RuledLines({required this.slot, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    if (slot <= 0) return;
    final paint = Paint()
      ..color = color
      ..strokeWidth = 0.7;
    for (var i = 1; i < 15; i++) {
      final y = slot * i;
      if (y >= size.height) break;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_RuledLines oldDelegate) =>
      oldDelegate.slot != slot || oldDelegate.color != color;
}

/// A small gold diamond used as the band ornament. It is drawn rather than
/// typed: the ornamental glyphs are missing from the bundled faces and show up
/// as empty boxes.
class _Diamond extends StatelessWidget {
  final double size;
  final Color color;

  const _Diamond({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: 0.7853981634,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(1)),
      ),
    );
  }
}

/// The page number set small and centred at the foot of the page.
class _PageNumber extends StatelessWidget {
  final int number;
  final Color color;

  const _PageNumber({required this.number, required this.color});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 14,
      child: Center(
        child: Text.rich(
          TextSpan(
            text: toArabicDigits(number),
            style: TextStyle(
              fontFamily: 'Amiri',
              fontSize: 11,
              color: color.withValues(alpha: 0.9),
              decoration: TextDecoration.none,
            ),
          ),
        ),
      ),
    );
  }
}
