// ============================================================
// request_service.dart
// خدمة إدارة طلبات الخدمة في Firestore
// ============================================================

import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/service_request.dart';
import '../models/app_notification.dart'; // ✅
import 'notification_service_db.dart'; // ✅

class RequestService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  static const String _collection = 'service_requests';

  // ── إنشاء طلب جديد ──────────────────────────────────────
  Future<void> createRequest(ServiceRequest request) async {
    // 1. إضافة الطلب
    await _db.collection(_collection).add(request.toFirestore());

    // 2. إرسال إشعار للمورد
    await NotificationServiceDB().addNotification(
      AppNotification(
        userId: request.supplierId,
        type: AppNotificationType.newRequest,
        title: '📦 طلب جديد',
        body: 'لقد تلقيت طلباً جديداً من ${request.clientName}. يرجى مراجعته.',
        createdAt: DateTime.now(),
      ),
    );
  }

  // ── جلب طلبات العميل ────────────────────────────────────
  Stream<List<ServiceRequest>> getClientRequestsStream(String clientId) {
    return _db
        .collection(_collection)
        .where('clientId', isEqualTo: clientId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) =>
            snap.docs.map((doc) => ServiceRequest.fromFirestore(doc)).toList());
  }

  // ── جلب طلبات المورد ────────────────────────────────────
  Stream<List<ServiceRequest>> getSupplierRequestsStream(String supplierId) {
    return _db
        .collection(_collection)
        .where('supplierId', isEqualTo: supplierId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) =>
            snap.docs.map((doc) => ServiceRequest.fromFirestore(doc)).toList());
  }

  // ── تحديث حالة الطلب ────────────────────────────────────
  // ✅ يُرسل إشعاراً للعميل عند القبول أو الرفض
  Future<void> updateRequestStatus(
      String requestId, RequestStatus status, {String? rejectionReason}) async {
    // جلب بيانات الطلب أولاً للحصول على اسم العميل والمورد
    final doc = await _db.collection(_collection).doc(requestId).get();
    final request = ServiceRequest.fromFirestore(doc);

    // تحديث الحالة في Firestore
    await _db.collection(_collection).doc(requestId).update({
      'status': status.name,
      'updatedAt': FieldValue.serverTimestamp(),
      if (rejectionReason != null) 'rejectionReason': rejectionReason,
    });

    // ✅ إرسال إشعار للعميل عند القبول أو الرفض
    if (status == RequestStatus.accepted || status == RequestStatus.rejected) {
      final isAccepted = status == RequestStatus.accepted;

      await NotificationServiceDB().addNotification(AppNotification(
        userId: request.clientId,
        type: isAccepted
            ? AppNotificationType.requestAccepted
            : AppNotificationType.requestRejected,
        title: isAccepted ? '✅ تم قبول طلبك' : '❌ تم رفض طلبك',
        body: isAccepted
            ? '${request.supplierName} وافق على طلبك. تواصل معه لتحديد الموعد.'
            : (rejectionReason != null && rejectionReason.isNotEmpty
                ? '${request.supplierName} اعتذر عن تنفيذ طلبك للأسباب التالية: $rejectionReason'
                : '${request.supplierName} اعتذر عن تنفيذ طلبك. يمكنك إرسال طلب لمورد آخر.'),
        createdAt: DateTime.now(),
      ));
    }
  }
  // ── جلب كافة الطلبات (للأدمن) ─────────────────────────────
  Stream<List<ServiceRequest>> getAllRequestsStream() {
    return _db
        .collection(_collection)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) =>
            snap.docs.map((doc) => ServiceRequest.fromFirestore(doc)).toList());
  }
}
