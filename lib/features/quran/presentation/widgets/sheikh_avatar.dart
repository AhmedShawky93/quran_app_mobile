import 'package:flutter/material.dart';
import '../../data/models/reciter_model.dart';
import '../../../../core/theme/app_theme.dart';

class SheikhAvatar extends StatelessWidget {
  final ReciterModel reciter;
  final double size;
  final double borderWidth;
  final Color? borderColor;

  const SheikhAvatar({
    super.key,
    required this.reciter,
    this.size = 64,
    this.borderWidth = 2,
    this.borderColor,
  });

  /// A reciter without a photo gets a plain initial instead of a broken image.
  Widget _picture(Color goldColor) {
    final placeholder = Container(
      color: AppTheme.deepEmerald,
      child: Center(
        child: reciter.name.isEmpty
            ? Icon(Icons.person, color: goldColor, size: size * 0.55)
            : Text(
                reciter.name.trim().substring(0, 1),
                style: TextStyle(
                  fontFamily: 'Amiri',
                  color: goldColor,
                  fontWeight: FontWeight.bold,
                  fontSize: size * 0.42,
                ),
              ),
      ),
    );

    Widget network() {
      if (reciter.fallbackUrl.isEmpty) return placeholder;
      return Image.network(
        reciter.fallbackUrl,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => placeholder,
      );
    }

    if (reciter.assetImage.isEmpty) return network();
    return Image.asset(
      reciter.assetImage,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => network(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final goldColor = borderColor ?? AppTheme.quranGold;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: goldColor, width: borderWidth),
      ),
      child: ClipOval(child: _picture(goldColor)),
    );
  }
}
