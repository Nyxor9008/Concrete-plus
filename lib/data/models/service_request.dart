// ============================================================
// service_request.dart
// نموذج بيانات طلب الخدمة (مقاولات / خلاطة)
// المجموعة في Firestore: service_requests
// ============================================================

import 'package:cloud_firestore/cloud_firestore.dart';

// ── نوع الخدمة المطلوبة ─────────────────────────────────────
enum ServiceRequestType {
  concreteMixing, // خلاطة / خرسانة جاهزة
  contracting,    // مقاولات عامة
}

extension ServiceRequestTypeData on ServiceRequestType {
  String get label {
    switch (this) {
      case ServiceRequestType.concreteMixing: return 'خلاطة / خرسانة جاهزة';
      case ServiceRequestType.contracting:    return 'مقاولات عامة';
    }
  }

  String get icon {
    switch (this) {
      case ServiceRequestType.concreteMixing: return '🏗️';
      case ServiceRequestType.contracting:    return '🔨';
    }
  }

  String get description {
    switch (this) {
      case ServiceRequestType.concreteMixing:
        return 'طلب توريد خرسانة جاهزة أو خلط في الموقع';
      case ServiceRequestType.contracting:
        return 'طلب تنفيذ أعمال مقاولات وبناء';
    }
  }
}

// ── حالة الطلب ──────────────────────────────────────────────
enum RequestStatus {
  pending,   // معلق — ينتظر رد المورد
  accepted,  // مقبول — وافق المورد
  rejected,  // مرفوض — رفض المورد
}

extension RequestStatusData on RequestStatus {
  String get label {
    switch (this) {
      case RequestStatus.pending:  return 'معلق';
      case RequestStatus.accepted: return 'مقبول';
      case RequestStatus.rejected: return 'مرفوض';
    }
  }

  String get icon {
    switch (this) {
      case RequestStatus.pending:  return '⏳';
      case RequestStatus.accepted: return '✅';
      case RequestStatus.rejected: return '❌';
    }
  }
}

// ── نموذج موقع الطلب ────────────────────────────────────────
class RequestLocation {
  final double latitude;
  final double longitude;
  final String address; // اسم المنطقة / العنوان

  const RequestLocation({
    required this.latitude,
    required this.longitude,
    required this.address,
  });

  Map<String, dynamic> toMap() => {
    'latitude':  latitude,
    'longitude': longitude,
    'address':   address,
  };

  factory RequestLocation.fromMap(Map<String, dynamic> m) => RequestLocation(
    latitude:  (m['latitude'] as num).toDouble(),
    longitude: (m['longitude'] as num).toDouble(),
    address:   m['address'] ?? '',
  );
}

// ── نموذج الطلب الكامل ──────────────────────────────────────
class ServiceRequest {
  final String? id;             // معرف Firestore (null عند الإنشاء)
  final String clientId;        // معرف العميل
  final String clientName;      // اسم العميل
  final String? clientPhone;    // رقم هاتف العميل
  final String supplierId;      // معرف المورد
  final String supplierName;    // اسم المورد
  final ServiceRequestType requestType; // نوع الخدمة
  final RequestStatus status;   // حالة الطلب
  final RequestLocation location; // الموقع الجغرافي
  final String? notes;          // ملاحظات إضافية (اختياري)
  final String? rejectionReason; // سبب الرفض (اختياري، يملأه المورد)

  // كميات مرتبطة بحساب الخرسانة (اختياري)
  final double? concreteVolume;   // م³
  final double? cementBags;       // أكياس أسمنت
  final double? steelTons;        // أطنان حديد

  final DateTime createdAt;
  final DateTime updatedAt;

  const ServiceRequest({
    this.id,
    required this.clientId,
    required this.clientName,
    this.clientPhone,
    required this.supplierId,
    required this.supplierName,
    required this.requestType,
    required this.status,
    required this.location,
    this.notes,
    this.rejectionReason,
    this.concreteVolume,
    this.cementBags,
    this.steelTons,
    required this.createdAt,
    required this.updatedAt,
  });

  // ── نسخة معدّلة (للتحديث) ─────────────────────────────────
  ServiceRequest copyWith({
    String? id,
    RequestStatus? status,
    String? rejectionReason,
    DateTime? updatedAt,
  }) =>
      ServiceRequest(
        id: id ?? this.id,
        clientId: clientId,
        clientName: clientName,
        clientPhone: clientPhone,
        supplierId: supplierId,
        supplierName: supplierName,
        requestType: requestType,
        status: status ?? this.status,
        location: location,
        notes: notes,
        rejectionReason: rejectionReason ?? this.rejectionReason,
        concreteVolume: concreteVolume,
        cementBags: cementBags,
        steelTons: steelTons,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  // ── تحويل إلى Map لـ Firestore ─────────────────────────────
  Map<String, dynamic> toFirestore() => {
    'clientId':    clientId,
    'clientName':  clientName,
    'clientPhone': clientPhone,
    'supplierId':  supplierId,
    'supplierName': supplierName,
    'requestType': requestType.name,
    'status':      status.name,
    'location':    location.toMap(),
    'notes':       notes,
    'rejectionReason': rejectionReason,
    'concreteVolume': concreteVolume,
    'cementBags':     cementBags,
    'steelTons':      steelTons,
    'createdAt':   Timestamp.fromDate(createdAt),
    'updatedAt':   Timestamp.fromDate(updatedAt),
  };

  // ── إنشاء من Firestore ─────────────────────────────────────
  factory ServiceRequest.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;

    return ServiceRequest(
      id: doc.id,
      clientId:    d['clientId'] ?? '',
      clientName:  d['clientName'] ?? '',
      clientPhone: d['clientPhone'],
      supplierId:  d['supplierId'] ?? '',
      supplierName: d['supplierName'] ?? '',
      requestType: ServiceRequestType.values.firstWhere(
        (t) => t.name == d['requestType'],
        orElse: () => ServiceRequestType.concreteMixing,
      ),
      status: RequestStatus.values.firstWhere(
        (s) => s.name == d['status'],
        orElse: () => RequestStatus.pending,
      ),
      location: RequestLocation.fromMap(
          d['location'] as Map<String, dynamic>),
      notes: d['notes'],
      rejectionReason: d['rejectionReason'],
      concreteVolume: (d['concreteVolume'] as num?)?.toDouble(),
      cementBags:     (d['cementBags'] as num?)?.toDouble(),
      steelTons:      (d['steelTons'] as num?)?.toDouble(),
      createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (d['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
