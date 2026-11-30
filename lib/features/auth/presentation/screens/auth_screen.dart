import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/auth_cubit.dart';
import '../bloc/auth_state.dart';
import 'package:quran_app_mobile/core/theme/app_theme.dart';
import 'package:quran_app_mobile/features/quran/presentation/screens/home_screen.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  bool _isRegisterMode = false;
  int _selectedTab = 0; // 0 = Email, 1 = Phone

  @override
  void dispose() {
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: BlocListener<AuthCubit, AuthState>(
          listener: (context, state) {
            if (state is Authenticated || state is GuestMode) {
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (_) => const HomeScreen()),
              );
            } else if (state is AuthError) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(state.message, textAlign: TextAlign.right),
                  backgroundColor: Colors.redAccent.shade700,
                ),
              );
            }
          },
          child: Container(
            width: double.infinity,
            height: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [AppTheme.deepEmerald, AppTheme.emerald, AppTheme.surfaceGreen],
              ),
            ),
            child: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // App Icon & Title
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppTheme.surfaceGreen,
                          border: Border.all(color: AppTheme.quranGold, width: 2),
                        ),
                        child: const Icon(Icons.menu_book, size: 68, color: AppTheme.brightGold),
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'القرآن الكريم',
                        style: TextStyle(
                          fontSize: 32,
                          color: AppTheme.brightGold,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'تطبيق المصحف الشريف والتفاسير المعتمدة',
                        style: TextStyle(
                          fontSize: 14,
                          color: AppTheme.quranGold.withOpacity(0.8),
                        ),
                      ),
                      const SizedBox(height: 32),

                      // Auth Mode Selector Card
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceGreen,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: AppTheme.quranGold.withOpacity(0.5)),
                        ),
                        child: Column(
                          children: [
                            // Tabs: Email vs Phone
                            Row(
                              children: [
                                Expanded(
                                  child: ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: _selectedTab == 0 ? AppTheme.quranGold : AppTheme.deepEmerald,
                                      foregroundColor: _selectedTab == 0 ? AppTheme.deepEmerald : AppTheme.quranGold,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                      elevation: 0,
                                    ),
                                    onPressed: () {
                                      setState(() {
                                        _selectedTab = 0;
                                      });
                                    },
                                    child: const Text('البريد الإلكتروني'),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: _selectedTab == 1 ? AppTheme.quranGold : AppTheme.deepEmerald,
                                      foregroundColor: _selectedTab == 1 ? AppTheme.deepEmerald : AppTheme.quranGold,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                      elevation: 0,
                                    ),
                                    onPressed: () {
                                      setState(() {
                                        _selectedTab = 1;
                                      });
                                    },
                                    child: const Text('رقم الهاتف'),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),

                            if (_selectedTab == 0) ...[
                              // Email Field
                              TextField(
                                controller: _emailController,
                                keyboardType: TextInputType.emailAddress,
                                textDirection: TextDirection.ltr,
                                style: const TextStyle(color: Colors.white),
                                decoration: InputDecoration(
                                  labelText: 'البريد الإلكتروني',
                                  labelStyle: const TextStyle(color: AppTheme.quranGold),
                                  hintText: 'example@domain.com',
                                  hintStyle: TextStyle(color: Colors.white.withOpacity(0.3)),
                                  prefixIcon: const Icon(Icons.email_outlined, color: AppTheme.quranGold),
                                  filled: true,
                                  fillColor: AppTheme.deepEmerald,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(16),
                                    borderSide: const BorderSide(color: AppTheme.quranGold),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(16),
                                    borderSide: BorderSide(color: AppTheme.quranGold.withOpacity(0.5)),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 18),

                              BlocBuilder<AuthCubit, AuthState>(
                                builder: (context, state) {
                                  if (state is AuthLoading) {
                                    return const Padding(
                                      padding: EdgeInsets.all(12.0),
                                      child: CircularProgressIndicator(color: AppTheme.quranGold),
                                    );
                                  }
                                  return Column(
                                    children: [
                                      ElevatedButton(
                                        style: ElevatedButton.styleFrom(
                                          minimumSize: const Size(double.infinity, 48),
                                          backgroundColor: AppTheme.quranGold,
                                          foregroundColor: AppTheme.deepEmerald,
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                        ),
                                        onPressed: () {
                                          final email = _emailController.text.trim();
                                          if (_isRegisterMode) {
                                            context.read<AuthCubit>().registerWithEmail(email);
                                          } else {
                                            context.read<AuthCubit>().loginWithEmail(email);
                                          }
                                        },
                                        child: Text(
                                          _isRegisterMode ? 'إنشاء حساب جديد' : 'تسجيل الدخول',
                                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                      TextButton(
                                        onPressed: () {
                                          setState(() {
                                            _isRegisterMode = !_isRegisterMode;
                                          });
                                        },
                                        child: Text(
                                          _isRegisterMode
                                              ? 'لديك حساب بالفعل؟ تسجيل الدخول'
                                              : 'ليس لديك حساب؟ إنشاء حساب جديد',
                                          style: const TextStyle(color: AppTheme.brightGold),
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                            ] else ...[
                              // Phone Field
                              TextField(
                                controller: _phoneController,
                                keyboardType: TextInputType.phone,
                                textDirection: TextDirection.ltr,
                                style: const TextStyle(color: Colors.white),
                                decoration: InputDecoration(
                                  labelText: 'رقم الهاتف',
                                  labelStyle: const TextStyle(color: AppTheme.quranGold),
                                  hintText: '+201012345678',
                                  hintStyle: TextStyle(color: Colors.white.withOpacity(0.3)),
                                  prefixIcon: const Icon(Icons.phone_android_outlined, color: AppTheme.quranGold),
                                  filled: true,
                                  fillColor: AppTheme.deepEmerald,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(16),
                                    borderSide: const BorderSide(color: AppTheme.quranGold),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(16),
                                    borderSide: BorderSide(color: AppTheme.quranGold.withOpacity(0.5)),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 18),

                              BlocBuilder<AuthCubit, AuthState>(
                                builder: (context, state) {
                                  if (state is AuthLoading) {
                                    return const Padding(
                                      padding: EdgeInsets.all(12.0),
                                      child: CircularProgressIndicator(color: AppTheme.quranGold),
                                    );
                                  }
                                  return ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      minimumSize: const Size(double.infinity, 48),
                                      backgroundColor: AppTheme.quranGold,
                                      foregroundColor: AppTheme.deepEmerald,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                    ),
                                    onPressed: () {
                                      final phone = _phoneController.text.trim();
                                      context.read<AuthCubit>().loginWithPhone(phone);
                                    },
                                    child: const Text(
                                      'المتابعة برقم الهاتف',
                                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ],
                        ),
                      ),

                      const SizedBox(height: 24),
                      Row(
                        children: [
                          Expanded(child: Divider(color: AppTheme.quranGold.withOpacity(0.4))),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Text(
                              'أو',
                              style: TextStyle(color: AppTheme.quranGold.withOpacity(0.8)),
                            ),
                          ),
                          Expanded(child: Divider(color: AppTheme.quranGold.withOpacity(0.4))),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Guest Mode Button
                      OutlinedButton.icon(
                        icon: const Icon(Icons.person_outline, color: AppTheme.brightGold),
                        label: const Text(
                          'المتابعة كضيف بدون تسجيل',
                          style: TextStyle(color: AppTheme.brightGold, fontSize: 16),
                        ),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(double.infinity, 50),
                          side: const BorderSide(color: AppTheme.brightGold, width: 1.5),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        onPressed: () {
                          context.read<AuthCubit>().loginAsGuest();
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
