import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/surah.dart';
import '../../domain/entities/verse.dart';
import 'ayah_share_card.dart';

String _arabicDigits(Object value) {
  const digits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
  return value
      .toString()
      .split('')
      .map((c) => int.tryParse(c) == null ? c : digits[int.parse(c)])
      .join();
}

class AyahShareModal extends StatefulWidget {
  final Verse verse;
  final Surah surah;

  const AyahShareModal({
    super.key,
    required this.verse,
    required this.surah,
  });

  static Future<void> show(BuildContext context, Verse verse, Surah surah) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => AyahShareModal(verse: verse, surah: surah),
    );
  }

  @override
  State<AyahShareModal> createState() => _AyahShareModalState();
}

class _AyahShareModalState extends State<AyahShareModal> {
  final GlobalKey _cardKey = GlobalKey();
  bool _isGeneratingImage = false;

  Future<void> _shareAsImage() async {
    if (_isGeneratingImage) return;

    setState(() {
      _isGeneratingImage = true;
    });

    try {
      // Small delay to ensure render tree is fully painted
      await Future.delayed(const Duration(milliseconds: 100));

      final boundary = _cardKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) {
        throw Exception('Render boundary not found');
      }

      final ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) {
        throw Exception('Failed to encode image data');
      }

      final pngBytes = byteData.buffer.asUint8List();
      final tempDir = await getTemporaryDirectory();
      final filePath = '${tempDir.path}/quran_${widget.surah.id}_${widget.verse.verseNumber}.png';
      final file = File(filePath);
      await file.writeAsBytes(pngBytes);

      if (mounted) {
        Navigator.pop(context);
        await Share.shareXFiles(
          [XFile(file.path)],
          text:
              '﴿${widget.verse.textUthmani}﴾\n[سورة ${widget.surah.nameAr} - الآية ${_arabicDigits(widget.verse.verseNumber)}]\nتطبيق قرآن مجيد',
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر إنشاء الصورة، جاري المشاركة كنص: $e')),
        );
        _shareAsText();
      }
    } finally {
      if (mounted) {
        setState(() {
          _isGeneratingImage = false;
        });
      }
    }
  }

  void _shareAsText() {
    Navigator.pop(context);
    Share.share(
      '﴿${widget.verse.textUthmani}﴾\n\n[سورة ${widget.surah.nameAr} - الآية ${_arabicDigits(widget.verse.verseNumber)}]\nتطبيق قرآن مجيد',
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.9,
        ),
        decoration: BoxDecoration(
          color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              blurRadius: 20,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Drag Handle
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),

              // Title Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Icon(
                          Icons.share_rounded,
                          color: isDark ? AppTheme.brightGold : AppTheme.deepGold,
                          size: 22,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'مشاركة الآية الكريمة',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // Card Preview (Captured by RepaintBoundary). The shadow sits on
              // the wrapper so the PNG has crisp edges.
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.25),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: RepaintBoundary(
                  key: _cardKey,
                  child: AyahShareCard(verse: widget.verse, surah: widget.surah),
                ),
              ),

              const SizedBox(height: 20),

              // Action Buttons. On a narrow phone the two buttons do not fit
              // side by side, so they stack instead of overflowing.
              LayoutBuilder(
                builder: (context, constraints) {
                  final imageButton = ElevatedButton.icon(
                    onPressed: _isGeneratingImage ? null : _shareAsImage,
                    icon: _isGeneratingImage
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Color(0xFF0D4A3A),
                            ),
                          )
                        : const Icon(Icons.image_outlined, color: Color(0xFF0D4A3A)),
                    label: Text(
                      _isGeneratingImage ? 'جاري إنشاء البطاقة...' : 'مشاركة كبطاقة مصورة',
                      style: const TextStyle(
                        color: Color(0xFF0D4A3A),
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE0C070),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 2,
                    ),
                  );

                  final textButton = OutlinedButton.icon(
                    onPressed: _isGeneratingImage ? null : _shareAsText,
                    icon: Icon(
                      Icons.text_fields_outlined,
                      color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
                    ),
                    label: Text(
                      'مشاركة كنص',
                      style: TextStyle(
                        color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(
                        color: (isDark ? AppTheme.brightGold : AppTheme.deepGold)
                            .withValues(alpha: 0.8),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  );

                  if (constraints.maxWidth < 380) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        imageButton,
                        const SizedBox(height: 10),
                        textButton,
                      ],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(flex: 3, child: imageButton),
                      const SizedBox(width: 10),
                      Expanded(flex: 2, child: textButton),
                    ],
                  );
                },
              ),

              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
