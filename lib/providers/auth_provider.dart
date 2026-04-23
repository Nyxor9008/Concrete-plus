import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../data/models/app_user.dart';
import '../data/services/auth_service.dart';
import '../data/services/storage_service.dart';
import 'dart:async';

enum AuthStatus { initial, loading, authenticated, unauthenticated, error }

class AuthProvider extends ChangeNotifier {
  final AuthService _service = AuthService();

  AuthStatus _status = AuthStatus.initial;
  AppUser? _user;
  String? _errorMessage;

  StreamSubscription? _authSub;

  AuthProvider() {
    _listenToAuth();
  }

  void _listenToAuth() {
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

  // Getters
  AuthStatus get status => _status;
  AppUser? get user => _user;
  String? get errorMessage => _errorMessage;

  bool get isLoading => _status == AuthStatus.loading;
  bool get isAuthenticated => _status == AuthStatus.authenticated;

  bool get isAdmin => _user?.isAdmin ?? false;
  bool get isSupplier => _user?.isSupplier ?? false;
  bool get isClient => _user?.isClient ?? false;

  // Sign In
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

  // Google
  Future<bool> signInWithGoogle() async {
    _setLoading();

    try {
      _user = await _service.signInWithGoogle();
      _status = AuthStatus.authenticated;
      notifyListeners();
      return true;
    } catch (e) {
      _setError(AuthService.arabicError(e));
      return false;
    }
  }

  // Sign Up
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

      _status = AuthStatus.unauthenticated;
      notifyListeners();
      return true;
    } catch (e) {
      _setError(AuthService.arabicError(e));
      return false;
    }
  }

  Future<void> resendVerificationEmail() async {
    try {
      await _service.resendEmailVerification();
    } catch (e) {
      _setError(AuthService.arabicError(e));
    }
  }

  // ✅ تم إصلاحها
  Future<void> refreshUser() async {
    try {
      final refreshed = await _service.getCurrentUser();
      _user = refreshed;

      if (refreshed != null) {
        _status = AuthStatus.authenticated;
      }

      notifyListeners();
    } catch (e) {
      _setError(AuthService.arabicError(e));
    }
  }

  Future<void> signOut() async {
    _setLoading();

    try {
      await _service.signOut();
      _user = null;
      _status = AuthStatus.unauthenticated;
      notifyListeners();
    } catch (e) {
      _setError('فشل تسجيل الخروج');
    }
  }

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

  // ── رفع وتحديث الصورة الشخصية ──────────────────────────
  Future<bool> updateProfileImage(File file) async {
    if (_user == null) return false;
    try {
      _status = AuthStatus.loading;
      notifyListeners();

      final storage = StorageService();
      final url = await storage.uploadProfileImage(_user!.uid, file);
      
      if (url != null) {
        // Update Firestore
        await FirebaseFirestore.instance
            .collection('users')
            .doc(_user!.uid)
            .update({'photoUrl': url});
        
        // Update local state
        _user = _user!.copyWith(photoUrl: url);
        _status = AuthStatus.authenticated;
        notifyListeners();
        return true;
      }
      
      _setError('فشل رفع الصورة');
      return false;
    } catch (e) {
      _setError(AuthService.arabicError(e));
      return false;
    }
  }

  // ── Role Switching ─────────────────
  Future<bool> requestSupplierRole() async {
    if (_user == null) return false;
    _setLoading();
    try {
      await _service.requestSupplierRole(_user!.uid);
      await refreshUser();
      return true;
    } catch (e) {
      _setError(AuthService.arabicError(e));
      return false;
    }
  }

  Future<bool> switchToClientRole() async {
    if (_user == null) return false;
    _setLoading();
    try {
      await _service.switchToClientRole(_user!.uid);
      await refreshUser();
      return true;
    } catch (e) {
      _setError(AuthService.arabicError(e));
      return false;
    }
  }

  // ── Profile ────────────────────────
  Future<bool> updateProfile({
    required String fullName,
    String? phoneNumber,
    String? photoUrl,
  }) async {
    if (_user == null) return false;
    _setLoading();
    try {
      // Manual update in Firestore (can be move to service later)
      final doc = FirebaseFirestore.instance.collection('users').doc(_user!.uid);
      await doc.update({
        'fullName': fullName,
        'phoneNumber': phoneNumber,
        if (photoUrl != null) 'photoUrl': photoUrl,
      });
      await refreshUser();
      return true;
    } catch (e) {
      _setError(AuthService.arabicError(e));
      return false;
    }
  }

  // Helpers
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

  // ✅ تم إصلاحها
  Future<void> forceGoogleAccountSelection() async {
    await _service.signOut();
  }
}
