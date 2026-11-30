import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../widgets/mini_audio_player.dart';
import 'surah_index_screen.dart';
import 'mushaf_tab_screen.dart';
import 'reciters_screen.dart';
import 'khatmah_tracker_screen.dart';
import 'search_bookmarks_screen.dart';

class MainNavigationScaffold extends StatefulWidget {
  const MainNavigationScaffold({super.key});

  @override
  State<MainNavigationScaffold> createState() => _MainNavigationScaffoldState();
}

class _MainNavigationScaffoldState extends State<MainNavigationScaffold> {
  int _currentIndex = 0;

  final List<Widget> _screens = const [
    SurahIndexScreen(),
    MushafTabScreen(),
    RecitersScreen(),
    KhatmahTrackerScreen(),
    SearchBookmarksScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: Stack(
          children: [
            // Active Tab Content
            IndexedStack(
              index: _currentIndex,
              children: _screens,
            ),

            // Persistent Floating Mini Audio Player above bottom bar
            const Positioned(
              left: 0,
              right: 0,
              bottom: 68,
              child: MiniAudioPlayer(),
            ),
          ],
        ),
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
            border: Border(
              top: BorderSide(
                color: (isDark ? AppTheme.quranGold : AppTheme.lightCardBorder).withOpacity(0.4),
                width: 1.0,
              ),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 10,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          child: SafeArea(
            child: SizedBox(
              height: 64,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildNavItem(0, Icons.home_rounded, 'الرئيسية', isDark),
                  _buildNavItem(1, Icons.menu_book_rounded, 'المصحف', isDark),
                  _buildNavItem(2, Icons.record_voice_over_rounded, 'الأصوات', isDark),
                  _buildNavItem(3, Icons.auto_stories_rounded, 'الختمة', isDark),
                  _buildNavItem(4, Icons.bookmark_rounded, 'المحفوظات', isDark),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, IconData icon, String label, bool isDark) {
    final isSelected = _currentIndex == index;
    final activeColor = isDark ? AppTheme.brightGold : AppTheme.forestGreen;
    final inactiveColor = isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary;

    return InkWell(
      onTap: () => setState(() => _currentIndex = index),
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? (isDark ? AppTheme.darkSurfaceElevated : const Color(0xFFF1EAD8))
              : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: isSelected ? activeColor : inactiveColor,
              size: 24,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected ? activeColor : inactiveColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
