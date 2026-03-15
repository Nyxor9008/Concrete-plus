// ============================================================
// notification_service_db.dart
// خدمة إشعارات Firestore — حفظ وجلب وتحديث الإشعارات
// المجموعة: app_notifications
// ============================================================

import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/app_notification.dart';

class NotificationServiceDB {
  // Singleton
  static final NotificationServiceDB _i = NotificationServiceDB._();
  factory NotificationServiceDB() => _i;
  NotificationServiceDB._();

  final _db = FirebaseFirestore.instance;
  static const _col = 'app_notifications';

  // ── Stream: إشعارات المستخدم الحية ───────────────────────
  Stream<List<AppNotification>> streamForUser(String userId) {
    return _db
        .collection(_col)
        .where('userId', isEqualTo: userId)
        .limit(50)
        .snapshots()
        .map((s) {
      final list = s.docs.map(AppNotification.fromFirestore).toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    })
        // ✅ handleError: لا نرمي exception — نُعيد آخر بيانات ناجحة
        .handleError((error) {
      // نتجاهل الخطأ ولا نُصدر قيمة فارغة
      // Stream يبقى مفتوحاً والبيانات السابقة تبقى ظاهرة
    })
        // ✅ asBroadcastStream: يسمح لأكثر من مستمع واحد بدون مشكلة
        .asBroadcastStream();
  }

  // ── Stream: عدد الإشعارات غير المقروءة (للـ Badge) ───────
  Stream<int> unreadCountStream(String userId) {
    return _db
        .collection(_col)
        .where('userId', isEqualTo: userId)
        .where('isRead', isEqualTo: false)
        .snapshots()
        .map((s) => s.docs.length);
  }

  // ── إضافة إشعار جديد ─────────────────────────────────────
  Future<void> addNotification(AppNotification notification) async {
    await _db.collection(_col).add(notification.toFirestore());
  }

  // ── تحديد إشعار واحد كمقروء ──────────────────────────────
  Future<void> markAsRead(String notificationId) async {
    await _db.collection(_col).doc(notificationId).update({'isRead': true});
  }

  // ── تحديد جميع الإشعارات كمقروءة ────────────────────────
  Future<void> markAllAsRead(String userId) async {
    final snap = await _db
        .collection(_col)
        .where('userId', isEqualTo: userId)
        .where('isRead', isEqualTo: false)
        .get();

    // تحديث جماعي في batch لأداء أفضل
    final batch = _db.batch();
    for (final doc in snap.docs) {
      batch.update(doc.reference, {'isRead': true});
    }
    await batch.commit();
  }

  // ── حذف إشعار ────────────────────────────────────────────
  Future<void> deleteNotification(String notificationId) async {
    await _db.collection(_col).doc(notificationId).delete();
  }
}
