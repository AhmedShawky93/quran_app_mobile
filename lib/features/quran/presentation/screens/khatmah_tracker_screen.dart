import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../data/datasources/khatmah_storage.dart';
import '../widgets/wird_plan_card.dart';

class KhatmahTrackerScreen extends StatefulWidget {
  const KhatmahTrackerScreen({super.key});

  @override
  State<KhatmahTrackerScreen> createState() => _KhatmahTrackerScreenState();
}

class _KhatmahTrackerScreenState extends State<KhatmahTrackerScreen> {
  int _completedPagesToday = 0;
  int _targetPagesToday = 10;
  int _currentJuz = 0;
  final int _totalJuz = 30;
  int _streakDays = 0;
  bool _reminderEnabled = true;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final data = await KhatmahStorage.load();
    if (mounted) {
      setState(() {
        _completedPagesToday = data.completedPagesToday;
        _targetPagesToday = data.targetPagesToday;
        _currentJuz = data.currentJuz;
        _streakDays = data.streakDays;
        _reminderEnabled = data.reminderEnabled;
        _isLoading = false;
      });
    }
  }

  Future<void> _saveCurrentData() async {
    await KhatmahStorage.save(KhatmahData(
      completedPagesToday: _completedPagesToday,
      targetPagesToday: _targetPagesToday,
      currentJuz: _currentJuz,
      totalJuz: _totalJuz,
      streakDays: _streakDays,
      reminderEnabled: _reminderEnabled,
    ));
  }

  void _addPages(int count) {
    setState(() {
      _completedPagesToday = (_completedPagesToday + count).clamp(0, 604);
      if (_completedPagesToday > 0 && _streakDays == 0) {
        _streakDays = 1;
      }
      // Every 20 pages is approx 1 Juz
      final estimatedJuz = (_completedPagesToday / 20).floor().clamp(0, 30);
      if (estimatedJuz > _currentJuz) {
        _currentJuz = estimatedJuz;
      }
    });
    _saveCurrentData();
  }

  void _subtractPage() {
    if (_completedPagesToday > 0) {
      setState(() {
        _completedPagesToday--;
      });
      _saveCurrentData();
    }
  }

  void _adjustJuz(int delta) {
    setState(() {
      _currentJuz = (_currentJuz + delta).clamp(0, _totalJuz);
    });
    _saveCurrentData();
  }

  Future<void> _confirmReset() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Row(
            children: [
              Icon(Icons.refresh_rounded, color: Colors.amber),
              SizedBox(width: 8),
              Text('تصفير الورد والختمة'),
            ],
          ),
          content: const Text(
            'هل أنت متأكد من تصفير كافة صفحات الورد والأجزاء للبدء من جديد (0%)؟',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('تصفير الكل'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true && mounted) {
      await KhatmahStorage.resetAll();
      setState(() {
        _completedPagesToday = 0;
        _currentJuz = 0;
        _streakDays = 0;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم تصفير الورد والختمة بنجاح، بالتوفيق في وردك الجديد ✨'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final khatmahProgress = (_totalJuz > 0) ? (_currentJuz / _totalJuz).clamp(0.0, 1.0) : 0.0;
    final progressPercent = (khatmahProgress * 100).toInt();

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            'متابعة الختمة والورد اليومي',
            style: TextStyle(
              color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
              fontWeight: FontWeight.bold,
              fontSize: 21,
            ),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh_rounded),
              tooltip: 'تصفير الورد والختمة',
              onPressed: _confirmReset,
            ),
          ],
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            children: [
              const WirdPlanCard(),
              // Circular Progress Ring (Current Khatmah)
              Center(
                child: SizedBox(
                  width: 220,
                  height: 220,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Ambient Glow
                      Container(
                        width: 200,
                        height: 200,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: (isDark ? AppTheme.quranGold : AppTheme.deepGold).withOpacity(0.15),
                              blurRadius: 30,
                              spreadRadius: 4,
                            ),
                          ],
                        ),
                      ),
                      // Background Track
                      SizedBox(
                        width: 190,
                        height: 190,
                        child: CircularProgressIndicator(
                          value: 1.0,
                          strokeWidth: 12,
                          color: (isDark ? Colors.white12 : const Color(0xFFE2D6C3)),
                        ),
                      ),
                      // Active Progress Ring
                      SizedBox(
                        width: 190,
                        height: 190,
                        child: CircularProgressIndicator(
                          value: khatmahProgress,
                          strokeWidth: 12,
                          strokeCap: StrokeCap.round,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            isDark ? AppTheme.brightGold : AppTheme.deepGold,
                          ),
                        ),
                      ),
                      // Center Content
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'الختمة الحالية',
                            style: TextStyle(
                              color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '$progressPercent%',
                            style: TextStyle(
                              color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
                              fontSize: 34,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '$_currentJuz / $_totalJuz جزء',
                            style: TextStyle(
                              color: isDark ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                            decoration: BoxDecoration(
                              color: (isDark ? AppTheme.forestGreen : const Color(0xFFE5EDE8)),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              _currentJuz == 0 ? 'ابدأ اليوم 🌟' : 'متبقي ${_totalJuz - _currentJuz} جزء',
                              style: TextStyle(
                                color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Juz Increment/Decrement Stepper Controls
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: (isDark ? AppTheme.quranGold : AppTheme.lightCardBorder).withOpacity(0.5),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'إنجاز الأجزاء في الختمة:',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
                      ),
                    ),
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.remove_circle_outline),
                          tooltip: 'إنقاص جزء',
                          color: Colors.redAccent,
                          onPressed: _currentJuz > 0 ? () => _adjustJuz(-1) : null,
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                          decoration: BoxDecoration(
                            color: isDark ? AppTheme.darkSurfaceElevated : const Color(0xFFF0E8D7),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '$_currentJuz جزء',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.add_circle_outline),
                          tooltip: 'إضافة جزء كامل',
                          color: AppTheme.quranGold,
                          onPressed: _currentJuz < _totalJuz ? () => _adjustJuz(1) : null,
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Card 1: الورد اليومي (Daily Pages) with Smooth Controls
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: (isDark ? AppTheme.quranGold : AppTheme.lightCardBorder).withOpacity(0.5),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: const Color(0xFFE9D8A6).withOpacity(0.3),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Center(
                            child: Text('📖', style: TextStyle(fontSize: 24)),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'الورد اليومي',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'الهدف: $_targetPagesToday صفحات • المنجز: $_completedPagesToday صفحة',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Minus Button
                        IconButton(
                          icon: const Icon(Icons.remove_circle_outline, color: Colors.redAccent, size: 28),
                          tooltip: 'إنقاص صفحة',
                          onPressed: _completedPagesToday > 0 ? _subtractPage : null,
                        ),
                        // Plus Button
                        IconButton(
                          icon: const Icon(Icons.add_circle, color: AppTheme.quranGold, size: 32),
                          tooltip: 'إضافة صفحة مقروءة (+1)',
                          onPressed: () => _addPages(1),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    // Progress Bar
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: (_targetPagesToday > 0)
                            ? (_completedPagesToday / _targetPagesToday).clamp(0.0, 1.0)
                            : 0.0,
                        minHeight: 8,
                        backgroundColor: isDark ? Colors.white12 : Colors.black12,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          isDark ? AppTheme.brightGold : AppTheme.deepGold,
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Quick Page Add Chips
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildQuickAddChip('+1 صفحة', () => _addPages(1), isDark),
                        _buildQuickAddChip('+5 صفحات', () => _addPages(5), isDark),
                        _buildQuickAddChip('+10 صفحات (نصف جزء)', () => _addPages(10), isDark),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // Card 2: سلسلة الإنجاز (Streak)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: (isDark ? AppTheme.quranGold : AppTheme.lightCardBorder).withOpacity(0.5),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: Colors.orange.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Center(
                        child: Text('🔥', style: TextStyle(fontSize: 24)),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'سلسلة الإنجاز المستمر',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            _streakDays == 0
                                ? 'ابدأ القراءة اليوم لبدء سلسلة إنجازك!'
                                : '$_streakDays يوم متواصل من القراءة اليومية',
                            style: TextStyle(
                              fontSize: 13,
                              color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.orange.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '$_streakDays يوم',
                        style: const TextStyle(
                          color: Colors.orangeAccent,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // Card 3: منبه الورد
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: (isDark ? AppTheme.quranGold : AppTheme.lightCardBorder).withOpacity(0.5),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: Colors.purple.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Center(
                        child: Text('⏰', style: TextStyle(fontSize: 24)),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'منبه الورد اليومي',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '08:00 مساءً يومياً',
                            style: TextStyle(
                              fontSize: 13,
                              color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: _reminderEnabled,
                      activeColor: AppTheme.brightGold,
                      onChanged: (val) {
                        setState(() {
                          _reminderEnabled = val;
                        });
                        _saveCurrentData();
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Reset Button
              OutlinedButton.icon(
                onPressed: _confirmReset,
                icon: const Icon(Icons.refresh_rounded, color: Colors.orangeAccent),
                label: const Text(
                  'تصفير الورد والبدء من جديد',
                  style: TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.bold),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.orangeAccent),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),

              const SizedBox(height: 80),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickAddChip(String label, VoidCallback onTap, bool isDark) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isDark ? AppTheme.darkSurfaceElevated : const Color(0xFFF1E9D7),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: (isDark ? AppTheme.brightGold : AppTheme.deepGold).withOpacity(0.5),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: isDark ? AppTheme.brightGold : AppTheme.forestGreen,
          ),
        ),
      ),
    );
  }
}
