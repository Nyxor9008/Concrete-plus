// ============================================================
// notification_listener_service.dart
// خدمة مراقبة الإشعارات الجديدة — تُظهر إشعار محلي عند وصول
// إشعار جديد من Firestore (مثل: تحديث أسعار المورد)
// ============================================================

import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'notification_service.dart';

class NotificationListenerService {
  // Singleton — كائن واحد فقط
  static final NotificationListenerService _instance =
      NotificationListenerService._();
  factory NotificationListenerService() => _instance;
  NotificationListenerService._();

  StreamSubscription? _subscription;
  String? _activeUserId;

  // تجاهل أول snapshot لتجنب إظهار إشعارات قديمة عند بدء التشغيل
  bool _firstSnapshot = true;

  // عداد لتوليد IDs مختلفة للإشعارات المحلية
  int _notifIdCounter = 2000;

  // ── بدء الاستماع لإشعارات المستخدم ────────────────────────
  void startListening(String userId) {
    // لا تبدأ مرتين لنفس المستخدم
    if (_activeUserId == userId && _subscription != null) return;

    // إيقاف أي استماع سابق
    stopListening();

    _activeUserId = userId;
    _firstSnapshot = true;

    // الاستماع للإشعارات الجديدة فقط (بعد الوقت الحالي)
    _subscription = FirebaseFirestore.instance
        .collection('app_notifications')
        .where('userId', isEqualTo: userId)
        .where('isRead', isEqualTo: false)
        .snapshots()
        .listen(
      (snapshot) {
        // تجاهل أول snapshot (البيانات الموجودة مسبقاً)
        if (_firstSnapshot) {
          _firstSnapshot = false;
          return;
        }

        // فقط الإشعارات المضافة حديثاً
        for (final change in snapshot.docChanges) {
          if (change.type == DocumentChangeType.added) {
            final data = change.doc.data();
            if (data == null) continue;

            final title = data['title'] as String? ?? '';
            final body = data['body'] as String? ?? '';
            final type = data['type'] as String? ?? '';

            // عرض إشعار محلي على الهاتف
            _showLocalNotification(title, body, type);
          }
        }
      },
      onError: (error) {
        // في حالة خطأ الـ index، نستخدم طريقة بديلة بدون composite query
        _startSimpleListening(userId);
      },
    );
  }

  // ── طريقة بديلة بدون composite index ──────────────────────
  void _startSimpleListening(String userId) {
    _subscription?.cancel();
    _firstSnapshot = true;

    _subscription = FirebaseFirestore.instance
        .collection('app_notifications')
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .limit(1)
        .snapshots()
        .listen(
      (snapshot) {
        if (_firstSnapshot) {
          _firstSnapshot = false;
          return;
        }

        for (final change in snapshot.docChanges) {
          if (change.type == DocumentChangeType.added ||
              change.type == DocumentChangeType.modified) {
            final data = change.doc.data();
            if (data == null) continue;

            final isRead = data['isRead'] as bool? ?? false;
            if (isRead) continue;

            final title = data['title'] as String? ?? '';
            final body = data['body'] as String? ?? '';
            final type = data['type'] as String? ?? '';

            _showLocalNotification(title, body, type);
          }
        }
      },
      onError: (_) {
        // fallback silently
      },
    );
  }

  // ── عرض إشعار محلي على الهاتف ────────────────────────────
  Future<void> _showLocalNotification(
      String title, String body, String type) async {
    final notifService = NotificationService();
    await notifService.showGenericNotification(
      title: title,
      body: body,
      id: _notifIdCounter++,
    );
  }

  // ── إيقاف الاستماع ──────────────────────────────────────
  void stopListening() {
    _subscription?.cancel();
    _subscription = null;
    _activeUserId = null;
    _firstSnapshot = true;
  }
}
