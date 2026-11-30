import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/surah.dart';
import '../../domain/entities/verse.dart';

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
      final filePath = '${tempDir.path}/ayah_${widget.surah.id}_${widget.verse.verseNumber}.png';
      final file = File(filePath);
      await file.writeAsBytes(pngBytes);

      if (mounted) {
        Navigator.pop(context);
        await Share.shareXFiles(
          [XFile(file.path)],
          text: '﴿${widget.verse.textUthmani}﴾\n[سورة ${widget.surah.nameAr} - الآية ${widget.verse.verseNumber}]\nتطبيق قرآن مجيد',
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
      '﴿${widget.verse.textUthmani}﴾\n\n[سورة ${widget.surah.nameAr} - الآية ${widget.verse.verseNumber}]\nتطبيق قرآن مجيد 📖',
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
              color: Colors.black.withOpacity(0.3),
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
                    color: Colors.grey.withOpacity(0.4),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),

              // Title Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.share_rounded,
                        color: isDark ? AppTheme.brightGold : AppTheme.deepGold,
                        size: 22,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'مشاركة الآية الكريمة',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // Card Preview (Captured by RepaintBoundary)
              RepaintBoundary(
                key: _cardKey,
                child: Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xFF09372B),
                        Color(0xFF052119),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: const Color(0xFFC9A24D),
                      width: 2.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.25),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Ornate Header Frame
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            height: 1,
                            width: 32,
                            color: const Color(0xFFC9A24D).withOpacity(0.6),
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            '۞',
                            style: TextStyle(
                              color: Color(0xFFE0C070),
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
                            style: TextStyle(
                              color: Color(0xFFE0C070),
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              fontFamilyFallback: AppTheme.arabicFontFallback,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            '۞',
                            style: TextStyle(
                              color: Color(0xFFE0C070),
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            height: 1,
                            width: 32,
                            color: const Color(0xFFC9A24D).withOpacity(0.6),
                          ),
                        ],
                      ),

                      const SizedBox(height: 18),

                      // Quranic Ayah Text in Uthmani Script
                      Text(
                        '﴿ ${widget.verse.textUthmani} ﴾',
                        textAlign: TextAlign.center,
                        textDirection: TextDirection.rtl,
                        style: const TextStyle(
                          color: Color(0xFFFBF8EE),
                          fontSize: 22,
                          height: 2.1,
                          fontWeight: FontWeight.w600,
                          fontFamilyFallback: AppTheme.arabicFontFallback,
                        ),
                      ),

                      const SizedBox(height: 18),

                      // Divider
                      Container(
                        height: 1,
                        margin: const EdgeInsets.symmetric(horizontal: 20),
                        color: const Color(0xFFC9A24D).withOpacity(0.4),
                      ),

                      const SizedBox(height: 12),

                      // Footer Reference and Branding
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFFC9A24D).withOpacity(0.18),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: const Color(0xFFC9A24D).withOpacity(0.6),
                                width: 1,
                              ),
                            ),
                            child: Text(
                              'سورة ${widget.surah.nameAr} • الآية ${widget.verse.verseNumber}',
                              style: const TextStyle(
                                color: Color(0xFFE0C070),
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                fontFamilyFallback: AppTheme.arabicFontFallback,
                              ),
                            ),
                          ),
                          const Text(
                            'قرآن مجيد 📖',
                            style: TextStyle(
                              color: Color(0xFF9EABA4),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              fontFamilyFallback: AppTheme.arabicFontFallback,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // Action Buttons
              Row(
                children: [
                  // 1. Share as Image
                  Expanded(
                    flex: 3,
                    child: ElevatedButton.icon(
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
                    ),
                  ),

                  const SizedBox(width: 10),

                  // 2. Share as Text
                  Expanded(
                    flex: 2,
                    child: OutlinedButton.icon(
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
                          color: (isDark ? AppTheme.brightGold : AppTheme.deepGold).withOpacity(0.8),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
