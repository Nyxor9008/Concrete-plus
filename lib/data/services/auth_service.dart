// ============================================================
// auth_service.dart
// Reference: https://firebase.flutter.dev/docs/auth/usage
// ============================================================

import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/app_user.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  static const String _col = 'users';

  // ── Auth State ────────────────────────────────────────────────
  Stream<AppUser?> get authStateChanges =>
      _auth.authStateChanges().asyncMap(_toAppUser);

  // ── Sign Up ───────────────────────────────────────────────────
  Future<AppUser> signUp({
    required String fullName,
    required String email,
    required String password,
    required UserRole role,
    String? phoneNumber,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await cred.user!.updateDisplayName(fullName.trim());
    await cred.user!.sendEmailVerification();

    final user = AppUser(
      uid: cred.user!.uid,
      fullName: fullName.trim(),
      email: email.trim().toLowerCase(),
      role: role,
      phoneNumber: phoneNumber?.trim(),
      createdAt: DateTime.now(),
      isActive: role == UserRole.client,
      supplierStatus: role == UserRole.supplier
          ? SupplierStatus.pending
          : null,
    );

    await _db.collection(_col).doc(user.uid).set(user.toFirestore());

    // ⭐ المورد يتم تسجيل خروجه فوراً بعد التسجيل
    // لأنه يحتاج موافقة المدير أولاً
    if (role == UserRole.supplier) {
      await _auth.signOut();
    }

    return user;
  }

  // ── Sign In ───────────────────────────────────────────────────
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    final cred = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = await _toAppUser(cred.user);
    if (user == null) throw Exception('لم يتم العثور على بيانات المستخدم');

    // تحقق من حالة المورد
    if (user.isSupplier) {
      switch (user.supplierStatus) {
        case SupplierStatus.pending:
          await _auth.signOut();
          throw SupplierPendingException();
        case SupplierStatus.rejected:
          await _auth.signOut();
          throw SupplierRejectedException();
        case SupplierStatus.suspended:
          await _auth.signOut();
          throw SupplierSuspendedException();
        case SupplierStatus.active:
          break;
        case null:
          await _auth.signOut();
          throw SupplierPendingException();
      }
    }

    return user;
  }

  // ── Sign Out ──────────────────────────────────────────────────
  Future<void> signOut() => _auth.signOut();

  // ── Reset Password ────────────────────────────────────────────
  Future<void> sendPasswordReset(String email) =>
      _auth.sendPasswordResetEmail(email: email.trim());

  // ── Change Password ───────────────────────────────────────────
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _auth.currentUser!;
    final cred = EmailAuthProvider.credential(
        email: user.email!, password: currentPassword);
    await user.reauthenticateWithCredential(cred);
    await user.updatePassword(newPassword);
  }

  // ── Delete Account ────────────────────────────────────────────
  Future<void> deleteAccount(String currentPassword) async {
    final user = _auth.currentUser!;
    final cred = EmailAuthProvider.credential(
        email: user.email!, password: currentPassword);
    await user.reauthenticateWithCredential(cred);
    await _db.collection(_col).doc(user.uid).delete();
    await user.delete();
  }

  // ── Admin: تغيير حالة المورد ──────────────────────────────────
  Future<void> updateSupplierStatus(String uid, SupplierStatus status) async {
    await _db.collection(_col).doc(uid).update({
      'supplierStatus': status.name,
      'isActive': status == SupplierStatus.active,
    });
  }

  // ── Admin: تغيير الدور ────────────────────────────────────────
  Future<void> updateRole(String uid, UserRole role) =>
      _db.collection(_col).doc(uid).update({'role': role.name});

  // ── Admin: الموردون المعلقون ──────────────────────────────────
  Stream<List<AppUser>> pendingSuppliersStream() => _db
      .collection(_col)
      .where('role', isEqualTo: 'supplier')
      .where('supplierStatus', isEqualTo: 'pending')
      .snapshots()
      .map((s) => s.docs.map(AppUser.fromFirestore).toList());

  // ── Admin: كل المستخدمين ──────────────────────────────────────
  Stream<List<AppUser>> allUsers() => _db
      .collection(_col)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map(AppUser.fromFirestore).toList());

  // ── Helper ────────────────────────────────────────────────────
  Future<AppUser?> _toAppUser(User? user) async {
    if (user == null) return null;
    final doc = await _db.collection(_col).doc(user.uid).get();
    if (!doc.exists) return null;
    return AppUser.fromFirestore(doc);
  }

  // ── Error → Arabic ────────────────────────────────────────────
  static String arabicError(dynamic e) {
    if (e is SupplierPendingException)   return e.message;
    if (e is SupplierRejectedException)  return e.message;
    if (e is SupplierSuspendedException) return e.message;

    if (e is FirebaseAuthException) {
      switch (e.code) {
        case 'user-not-found':         return 'البريد الإلكتروني غير مسجّل';
        case 'wrong-password':         return 'كلمة المرور غير صحيحة';
        case 'invalid-credential':     return 'البريد أو كلمة المرور غير صحيحة';
        case 'email-already-in-use':   return 'البريد الإلكتروني مستخدم بالفعل';
        case 'weak-password':          return 'كلمة المرور ضعيفة (8 أحرف على الأقل)';
        case 'invalid-email':          return 'صيغة البريد غير صحيحة';
        case 'too-many-requests':      return 'تم تجاوز عدد المحاولات، حاول لاحقاً';
        case 'network-request-failed': return 'خطأ في الاتصال بالإنترنت';
        default:                       return 'حدث خطأ، حاول مجدداً';
      }
    }
    return 'حدث خطأ غير متوقع';
  }
}

// ── Custom Exceptions ─────────────────────────────────────────
class SupplierPendingException implements Exception {
  final String message =
      'حسابك قيد المراجعة من قِبل المدير.\nسيتم إشعارك عند الموافقة.';
}

class SupplierRejectedException implements Exception {
  final String message =
      'تم رفض طلبك.\nتواصل مع الإدارة لمزيد من المعلومات.';
}

class SupplierSuspendedException implements Exception {
  final String message =
      'تم إيقاف حسابك مؤقتاً.\nتواصل مع الإدارة لمزيد من المعلومات.';
}
