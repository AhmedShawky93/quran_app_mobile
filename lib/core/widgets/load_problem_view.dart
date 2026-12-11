import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// What the reader sees when a part of the app cannot be read: what failed, a
/// short hint in plain words, and a button that asks for it again. Shared by
/// the mushaf page and the surah reader so a failure looks the same in both.
class LoadProblemView extends StatelessWidget {
  final String title;
  final String hint;
  final VoidCallback onRetry;
  final IconData icon;

  const LoadProblemView({
    super.key,
    required this.title,
    required this.hint,
    required this.onRetry,
    this.icon = Icons.menu_book_outlined,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppTheme.brightGold : AppTheme.forestGreen;
    final secondary =
        isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 46, color: accent),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Amiri',
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: accent,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              hint,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontFamily: 'Amiri',
                  fontSize: 14,
                  height: 1.6,
                  color: secondary),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: onRetry,
              style: FilledButton.styleFrom(backgroundColor: accent),
              child: const Text('إعادة المحاولة',
                  style: TextStyle(fontFamily: 'Amiri')),
            ),
          ],
        ),
      ),
    );
  }
}
