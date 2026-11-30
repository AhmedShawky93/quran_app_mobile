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
      child: ClipOval(
        child: Image.asset(
          reciter.assetImage,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Image.network(
            reciter.fallbackUrl,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              color: AppTheme.deepEmerald,
              child: Icon(Icons.person, color: goldColor, size: size * 0.55),
            ),
          ),
        ),
      ),
    );
  }
}
