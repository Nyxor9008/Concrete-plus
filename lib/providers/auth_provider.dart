// ============================================================
// auth_provider.dart
// Reference: https://pub.dev/packages/provider
// ============================================================

import 'package:flutter/material.dart';
import '../data/models/app_user.dart';
import '../data/services/auth_service.dart';
import 'dart:async';

enum AuthStatus { initial, loading, authenticated, unauthenticated, error }

class AuthProvider extends ChangeNotifier {
  final AuthService _service = AuthService();

  AuthStatus _status = AuthStatus.initial;
  AppUser? _user;
  String? _errorMessage;

  AuthStatus get status => _status;
  AppUser? get user => _user;
  String? get errorMessage => _errorMessage;
  bool get isLoading => _status == AuthStatus.loading;
  bool get isAdmin => _user?.isAdmin ?? false;
  bool get isSupplier => _user?.isSupplier ?? false;
  bool get isClient => _user?.isClient ?? false;

  // AuthProvider() {
  //   _service.authStateChanges.listen((appUser) {
  //     _user = appUser;
  //     _status = appUser != null
  //         ? AuthStatus.authenticated
  //         : AuthStatus.unauthenticated;
  //     notifyListeners();
  //   });
  // }
  StreamSubscription? _authSub;
  AuthProvider() {
    _authSub = _service.authStateChanges.listen((appUser) {
      _user = appUser;
      _status = appUser != null
          ? AuthStatus.authenticated
          : AuthStatus.unauthenticated;
      notifyListeners();
    });
  }
  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  // ── Sign In ───────────────────────────────────────────────────
  Future<bool> signIn(String email, String password) async {
    _setLoading();
    try {
      _user = await _service.signIn(email: email, password: password);
      _status = AuthStatus.authenticated;
      notifyListeners();
      return true;
    } catch (e) {
      _setError(AuthService.arabicError(e));
      return false;
    }
  }

  // ── Sign Up ───────────────────────────────────────────────────
  // ⭐ يعيد true عند نجاح التسجيل سواء كان مستخدماً أو مورداً
  // ⭐ المورد يتم تسجيل خروجه تلقائياً في auth_service
  // ⭐ الـ register_screen يقرأ الـ role ويعرض الشاشة المناسبة
  Future<bool> signUp({
    required String fullName,
    required String email,
    required String password,
    required UserRole role,
    String? phoneNumber,
  }) async {
    _setLoading();
    try {
      await _service.signUp(
        fullName: fullName,
        email: email,
        password: password,
        role: role,
        phoneNumber: phoneNumber,
      );
      // بعد signUp:
      // - المستخدم العادي: لا يزال مسجلاً → authStateChanges سيحدّثه
      // - المورد: تم تسجيل خروجه تلقائياً → authStateChanges سيضعه unauthenticated
      _status = AuthStatus.unauthenticated;
      notifyListeners();
      return true;
    } catch (e) {
      _setError(AuthService.arabicError(e));
      return false;
    }
  }

  // ── Sign Out ──────────────────────────────────────────────────
  Future<void> signOut() async {
    await _service.signOut();
    _user = null;
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  // ── Reset Password ────────────────────────────────────────────
  Future<bool> sendPasswordReset(String email) async {
    _setLoading();
    try {
      await _service.sendPasswordReset(email);
      _status = AuthStatus.unauthenticated;
      notifyListeners();
      return true;
    } catch (e) {
      _setError(AuthService.arabicError(e));
      return false;
    }
  }

  // ── Change Password ───────────────────────────────────────────
  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    _setLoading();
    try {
      await _service.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
      _status = AuthStatus.authenticated;
      notifyListeners();
      return true;
    } catch (e) {
      _setError(AuthService.arabicError(e));
      return false;
    }
  }

  // ── Delete Account ────────────────────────────────────────────
  Future<bool> deleteAccount(String password) async {
    _setLoading();
    try {
      await _service.deleteAccount(password);
      _user = null;
      _status = AuthStatus.unauthenticated;
      notifyListeners();
      return true;
    } catch (e) {
      _setError(AuthService.arabicError(e));
      return false;
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  void _setLoading() {
    _status = AuthStatus.loading;
    _errorMessage = null;
    notifyListeners();
  }

  void _setError(String msg) {
    _status = AuthStatus.error;
    _errorMessage = msg;
    notifyListeners();
  }
}
