// ============================================================
// user_models.dart
// Reference: https://firebase.google.com/docs/firestore/data-model
// ============================================================

import 'package:cloud_firestore/cloud_firestore.dart';

// ── User Roles ────────────────────────────────────────────────
enum UserRole { client, supplier, admin }

extension UserRoleLabel on UserRole {
  String get label {
    switch (this) {
      case UserRole.client:   return 'مستخدم';
      case UserRole.supplier: return 'مورد';
      case UserRole.admin:    return 'مدير';
    }
  }
  String get icon {
    switch (this) {
      case UserRole.client:   return '👤';
      case UserRole.supplier: return '🏗️';
      case UserRole.admin:    return '⚙️';
    }
  }
}

// ── Supplier Status — الحالات الأربع للمورد ──────────────────
enum SupplierStatus { pending, active, rejected, suspended }

extension SupplierStatusLabel on SupplierStatus {
  String get label {
    switch (this) {
      case SupplierStatus.pending:   return 'قيد المراجعة';
      case SupplierStatus.active:    return 'نشط';
      case SupplierStatus.rejected:  return 'مرفوض';
      case SupplierStatus.suspended: return 'موقوف';
    }
  }
  String get icon {
    switch (this) {
      case SupplierStatus.pending:   return '⏳';
      case SupplierStatus.active:    return '✅';
      case SupplierStatus.rejected:  return '❌';
      case SupplierStatus.suspended: return '🚫';
    }
  }
}

// ── AppUser Model ─────────────────────────────────────────────
class AppUser {
  final String uid;
  final String fullName;
  final String email;
  final UserRole role;
  final String? phoneNumber;
  final DateTime createdAt;
  final bool isActive;

  // فقط للموردين — null للمستخدمين العاديين والمدير
  final SupplierStatus? supplierStatus;

  const AppUser({
    required this.uid,
    required this.fullName,
    required this.email,
    required this.role,
    this.phoneNumber,
    required this.createdAt,
    required this.isActive,
    this.supplierStatus,
  });

  // ── Convenience ───────────────────────────────────────────────
  bool get isAdmin    => role == UserRole.admin;
  bool get isSupplier => role == UserRole.supplier;
  bool get isClient   => role == UserRole.client;

  // هل المورد مفعّل ويستطيع الدخول؟
  bool get isSupplierActive =>
      isSupplier && supplierStatus == SupplierStatus.active;

  // هل ينتظر الموافقة؟
  bool get isPendingSupplier =>
      isSupplier && supplierStatus == SupplierStatus.pending;

  // ── Firestore serialization ───────────────────────────────────
  Map<String, dynamic> toFirestore() => {
    'uid': uid,
    'fullName': fullName,
    'email': email,
    'role': role.name,
    'phoneNumber': phoneNumber,
    'createdAt': Timestamp.fromDate(createdAt),
    'isActive': isActive,
    'supplierStatus': supplierStatus?.name,
  };

  factory AppUser.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    SupplierStatus? supplierStatus;
    if (data['supplierStatus'] != null) {
      supplierStatus = SupplierStatus.values.firstWhere(
        (s) => s.name == data['supplierStatus'],
        orElse: () => SupplierStatus.pending,
      );
    }

    return AppUser(
      uid: doc.id,
      fullName: data['fullName'] ?? '',
      email: data['email'] ?? '',
      role: UserRole.values.firstWhere(
        (r) => r.name == data['role'],
        orElse: () => UserRole.client,
      ),
      phoneNumber: data['phoneNumber'],
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isActive: data['isActive'] ?? true,
      supplierStatus: supplierStatus,
    );
  }
}
