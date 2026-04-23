import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../models/app_user.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  static const String _col = 'users';

  // ── Auth State ─────────────────────────
  Stream<AppUser?> get authStateChanges =>
      _auth.authStateChanges().asyncMap(_toAppUser);

  // ── Current Firebase User (مضافة) ──────
  User? get currentFirebaseUser => _auth.currentUser;

  // ── Sign Up ─────────────────────────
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
      supplierStatus:
          role == UserRole.supplier ? SupplierStatus.pending : null,
    );

    await _db.collection(_col).doc(user.uid).set(user.toFirestore());

    if (role == UserRole.supplier) {
      await _auth.signOut();
    }

    return user;
  }

  // ── Sign In ─────────────────────────
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    final cred = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    await cred.user!.reload();
    final firebaseUser = _auth.currentUser!;

    if (!firebaseUser.emailVerified) {
      await _auth.signOut();
      throw EmailNotVerifiedException();
    }

    final user = await _toAppUser(firebaseUser);
    if (user == null) throw Exception('لم يتم العثور على المستخدم');

    // ── فحص حالة المورد أولاً (قبل فحص isActive) ─────────────────────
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

    // ── فحص الحسابات المعطّلة (للكل ما عدا الأدمن) ─────────────────────
    if (!user.isAdmin && !user.isActive) {
      await _auth.signOut();
      throw AccountDeactivatedException();
    }

    // ── Update lastActiveAt ─────────────────────
    await _db.collection(_col).doc(user.uid).update({
      'lastActiveAt': FieldValue.serverTimestamp(),
    });

    return user.copyWith(lastActiveAt: DateTime.now());
  }

  // ── Google Sign In ─────────────────
  Future<AppUser> signInWithGoogle() async {
    await _googleSignIn.signOut(); // مهم لإجبار اختيار حساب

    final googleUser = await _googleSignIn.signIn();

    if (googleUser == null) {
      throw Exception('تم إلغاء تسجيل الدخول');
    }

    final googleAuth = await googleUser.authentication;

    final credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );

    final cred = await _auth.signInWithCredential(credential);
    final firebaseUser = cred.user!;

    final doc = await _db.collection(_col).doc(firebaseUser.uid).get();

    if (!doc.exists) {
      final newUser = AppUser(
        uid: firebaseUser.uid,
        fullName: firebaseUser.displayName ?? '',
        email: firebaseUser.email ?? '',
        role: UserRole.client,
        createdAt: DateTime.now(),
        isActive: true,
      );

      await _db.collection(_col).doc(newUser.uid).set(newUser.toFirestore());

      return newUser;
    }

    await _db.collection(_col).doc(doc.id).update({
      'lastActiveAt': FieldValue.serverTimestamp(),
    });

    return AppUser.fromFirestore(doc).copyWith(lastActiveAt: DateTime.now());
  }

  // ── Streams ─────────────────────────
  Stream<List<AppUser>> pendingSuppliersStream() {
    return _db
        .collection(_col)
        .where('role', isEqualTo: 'supplier')
        .where('supplierStatus', isEqualTo: 'pending')
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((e) => AppUser.fromFirestore(e)).toList());
  }

  Stream<List<AppUser>> allUsers() {
    return _db
        .collection(_col)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((e) => AppUser.fromFirestore(e)).toList());
  }

  // ── Update Supplier ─────────────────
  Future<void> updateSupplierStatus(
      String uid, SupplierStatus status) async {
    await _db.collection(_col).doc(uid).update({
      'supplierStatus': status.name,
      'isActive': status == SupplierStatus.active,
    });
  }

  // ── Toggle Client Active Status (Admin) ──────────────────────
  Future<void> updateUserActiveStatus(String uid, bool isActive) async {
    await _db.collection(_col).doc(uid).update({
      'isActive': isActive,
    });
  }

  // ── Role Management ─────────────────
  Future<void> requestSupplierRole(String uid) async {
    await _db.collection(_col).doc(uid).update({
      'role': UserRole.supplier.name,
      'supplierStatus': SupplierStatus.pending.name,
      'isActive': false,
    });
  }

  Future<void> switchToClientRole(String uid) async {
    await _db.collection(_col).doc(uid).update({
      'role': UserRole.client.name,
      'supplierStatus': FieldValue.delete(),
      'isActive': true,
    });
  }

  // ── Email Verification ──────────────
  Future<bool> isEmailVerified() async {
    final user = _auth.currentUser;
    if (user == null) return false;

    await user.reload();
    return user.emailVerified;
  }

  Future<void> resendEmailVerification() async {
    final user = _auth.currentUser;
    if (user != null && !user.emailVerified) {
      await user.sendEmailVerification();
    }
  }

  // ── Password ───────────────────────
  Future<void> sendPasswordReset(String email) =>
      _auth.sendPasswordResetEmail(email: email.trim());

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

  Future<void> deleteAccount(String password) async {
    final user = _auth.currentUser!;
    final cred = EmailAuthProvider.credential(
        email: user.email!, password: password);
    await user.reauthenticateWithCredential(cred);

    await _db.collection(_col).doc(user.uid).delete();
    await user.delete();
  }

  // ── Sign Out ───────────────────────
  Future<void> signOut() async {
    await _googleSignIn.signOut();
    await _auth.signOut();
  }

  // ── Helper ─────────────────────────
  Future<AppUser?> _toAppUser(User? user) async {
    if (user == null) return null;
    final doc = await _db.collection(_col).doc(user.uid).get();
    if (!doc.exists) return null;
    return AppUser.fromFirestore(doc);
  }

  Future<AppUser?> getCurrentUser() async {
    final user = _auth.currentUser;
    if (user == null) return null;

    await user.reload();
    return await _toAppUser(user);
  }

  // ── Errors ─────────────────────────
  static String arabicError(dynamic e) {
    if (e is EmailNotVerifiedException) {
      return 'يجب تأكيد البريد الإلكتروني أولاً';
    }

    if (e is AccountDeactivatedException) return e.message;
    if (e is SupplierPendingException) return e.message;
    if (e is SupplierRejectedException) return e.message;
    if (e is SupplierSuspendedException) return e.message;

    if (e is FirebaseAuthException) {
      switch (e.code) {
        case 'user-not-found':
          return 'البريد الإلكتروني غير مسجل لدينا';
        case 'wrong-password':
          return 'كلمة المرور غير صحيحة';
        case 'email-already-in-use':
          return 'هذا البريد الإلكتروني مستخدم بالفعل بحساب آخر';
        case 'invalid-email':
          return 'صيغة البريد الإلكتروني غير صحيحة';
        case 'weak-password':
          return 'كلمة المرور ضعيفة جداً، يرجى اختيار كلمة أقوى';
        case 'network-request-failed':
          return 'فشل الاتصال بالشبكة، يرجى التأكد من الإنترنت';
        case 'too-many-requests':
          return 'تم حظر المحاولات المتعددة، يرجى المحاولة لاحقاً';
        case 'user-disabled':
          return 'تم تعطيل هذا الحساب من قبل الإدارة';
        case 'operation-not-allowed':
          return 'هذه العملية غير مسموح بها حالياً';
        case 'invalid-credential':
          return 'بيانات الاعتماد غير صحيحة أو منتهية';
        case 'channel-error':
          return 'يرجى إكمال جميع الحقول المطلوبة';
        default:
          return 'حدث خطأ غير متوقع: ${e.message ?? e.code}';
      }
    }

    return e.toString();
  }
}

// Exceptions
class EmailNotVerifiedException implements Exception {}

class AccountDeactivatedException implements Exception {
  final String message =
      'تم تعطيل حسابك من قِبَل الإدارة. يرجى التواصل مع المدير.';
}

class SupplierPendingException implements Exception {
  final String message =
      'لم تتم الموافقة على حسابك بعد من قِبَل الإدارة. يرجى الانتظار.';
}

class SupplierRejectedException implements Exception {
  final String message = 'تم رفض طلبك';
}

class SupplierSuspendedException implements Exception {
  final String message = 'حسابك موقوف';
}
