import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/network/api_client.dart';
import 'auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  final ApiClient apiClient;

  AuthCubit(this.apiClient) : super(AuthInitial());

  Future<void> loginAsGuest() async {
    emit(AuthLoading());
    try {
      final response = await apiClient.dio.post('auth/register', data: {
        'authProvider': 'Guest',
      });

      if (response.statusCode == 200) {
        final token = response.data['token'] ?? 'guest-token';
        emit(Authenticated(token, 'Guest'));
      } else {
        emit(const AuthError('فشل الدخول كضيف'));
      }
    } catch (e) {
      // Offline fallback for guest mode
      emit(const Authenticated('guest-offline-token', 'Guest'));
    }
  }

  Future<void> loginWithEmail(String email) async {
    if (email.trim().isEmpty) {
      emit(const AuthError('يرجى إدخال البريد الإلكتروني'));
      return;
    }
    emit(AuthLoading());
    try {
      final response = await apiClient.dio.post('auth/login', data: {
        'email': email.trim(),
      });

      if (response.statusCode == 200 && response.data['token'] != null) {
        final token = response.data['token'];
        emit(Authenticated(token, 'Email'));
      } else {
        emit(const AuthError('الحساب غير موجود، يرجى إنشاء حساب جديد'));
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        emit(const AuthError('البريد الإلكتروني غير مسجل، يمكنك إنشاء حساب جديد'));
      } else {
        emit(AuthError('خطأ أثناء تسجيل الدخول: ${e.message}'));
      }
    } catch (e) {
      emit(AuthError('خطأ غير متوقع: $e'));
    }
  }

  Future<void> registerWithEmail(String email, {String? phone}) async {
    if (email.trim().isEmpty) {
      emit(const AuthError('يرجى إدخال البريد الإلكتروني'));
      return;
    }
    emit(AuthLoading());
    try {
      final response = await apiClient.dio.post('auth/register', data: {
        'email': email.trim(),
        'phone': phone?.trim() ?? '',
        'authProvider': 'Email',
      });

      if (response.statusCode == 200 && response.data['token'] != null) {
        final token = response.data['token'];
        emit(Authenticated(token, 'Email'));
      } else {
        emit(const AuthError('فشل إنشاء الحساب'));
      }
    } catch (e) {
      emit(AuthError('تعذر إنشاء الحساب: $e'));
    }
  }

  Future<void> loginWithPhone(String phone) async {
    if (phone.trim().isEmpty) {
      emit(const AuthError('يرجى إدخال رقم الهاتف'));
      return;
    }
    emit(AuthLoading());
    try {
      final response = await apiClient.dio.post('auth/register', data: {
        'phone': phone.trim(),
        'authProvider': 'Phone',
      });

      if (response.statusCode == 200 && response.data['token'] != null) {
        final token = response.data['token'];
        emit(Authenticated(token, 'Phone'));
      } else {
        emit(const AuthError('فشل الدخول برقم الهاتف'));
      }
    } catch (e) {
      emit(AuthError('خطأ أثناء تسجيل الدخول بالهاتف: $e'));
    }
  }

  void logout() {
    emit(Unauthenticated());
  }
}
