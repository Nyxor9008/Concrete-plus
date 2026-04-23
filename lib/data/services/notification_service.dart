// ============================================================
// notification_service.dart
// خدمة الإشعارات المحلية — تُطلَق عند تغيير حالة الطلب
// تستخدم: flutter_local_notifications
// ============================================================

import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  // Singleton — كائن واحد للتطبيق كله
  static final NotificationService _instance = NotificationService._();
  factory NotificationService() => _instance;
  NotificationService._();

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  // ── تهيئة الخدمة (تُستدعى مرة واحدة عند بدء التطبيق) ──
  Future<void> init() async {
    if (_initialized) return;

    const android = AndroidInitializationSettings('@mipmap/launcher_icon');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    await _plugin.initialize(
      const InitializationSettings(android: android, iOS: ios),
    );

    // طلب الإذن على Android 13+
    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.requestNotificationsPermission();

    _initialized = true;
  }

  // ── إشعار تغيير حالة الطلب ──────────────────────────────
  Future<void> showOrderStatusNotification({
    required String status, // 'accepted' | 'rejected'
    required String supplierName,
    int id = 1001,
  }) async {
    await init();

    final bool isAccepted = status == 'accepted';

    final title = isAccepted ? '✅ تم قبول طلبك' : '❌ تم رفض طلبك';

    final body = isAccepted
        ? 'وافق $supplierName على طلبك. تواصل معه لتحديد الموعد.'
        : 'اعتذر $supplierName عن تنفيذ طلبك. يمكنك إرسال طلب لمورد آخر.';

    await _plugin.show(
      id,
      title,
      body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          'order_status_channel', // channel id
          'حالة الطلبات', // channel name
          channelDescription: 'إشعارات تغيير حالات الطلبات',
          importance: Importance.high,
          priority: Priority.high,
          color: isAccepted ? const Color(0xFF2E7D32) : const Color(0xFFB71C1C),
          enableLights: true,
          enableVibration: true,
          icon: '@mipmap/launcher_icon',
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
    );
  }

  // ── إشعار تغيير سعر مورد ────────────────────────────────
  Future<void> showPriceUpdateNotification({
    required String supplierName,
    required String materialName,
    int id = 1002,
  }) async {
    await init();

    await _plugin.show(
      id,
      '💰 تحديث في الأسعار',
      'عدّل $supplierName سعر $materialName — تحقق من السوق',
      NotificationDetails(
        android: AndroidNotificationDetails(
          'price_update_channel',
          'تحديثات الأسعار',
          channelDescription: 'إشعارات تغيير أسعار الموردين',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
          color: Color(0xFFE8A020),
          icon: '@mipmap/launcher_icon',
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentSound: true,
        ),
      ),
    );
  }

  // ── إشعار طلب جديد (للمورد) ──────────────────────────────
  Future<void> showNewRequestNotification({
    required String clientName,
    int id = 1003,
  }) async {
    await init();

    await _plugin.show(
      id,
      '📦 طلب جديد',
      'تلقيت طلبًا جديدًا من $clientName. يرجى مراجعته.',
      NotificationDetails(
        android: AndroidNotificationDetails(
          'new_request_channel',
          'الطلبات الجديدة',
          channelDescription: 'إشعارات تلقي طلبات جديدة من العملاء (خاص بالموردين)',
          importance: Importance.high,
          priority: Priority.high,
          color: const Color(0xFF1976D2),
          enableLights: true,
          enableVibration: true,
          icon: '@mipmap/launcher_icon',
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
    );
  }

  // ── إشعار بتقييم جديد (للمورد) ────────────────────────────
  Future<void> showNewReviewNotification({
    required String clientName,
    required double rating,
    int id = 1004,
  }) async {
    await init();

    await _plugin.show(
      id,
      '⭐ تقييم جديد',
      'قام $clientName بتقييمك بـ $rating نجوم.',
      NotificationDetails(
        android: AndroidNotificationDetails(
          'new_review_channel',
          'التقييمات الجديدة',
          channelDescription: 'إشعارات الحصول على تقييمات جديدة من العملاء (خاص بالموردين)',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
          color: const Color(0xFFFFB347),
          icon: '@mipmap/launcher_icon',
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentSound: true,
        ),
      ),
    );
  }

  // ── إشعار إرسال بريد (تحقق/نسيان كلمة مرور) ───────────────────
  Future<void> showAuthEmailNotification({
    required String title,
    required String body,
    int id = 1005,
  }) async {
    await init();

    await _plugin.show(
      id,
      title,
      body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          'auth_email_channel',
          'رسائل التحقق',
          channelDescription: 'إشعارات إرسال روابط التحقق وإعادة تعيين كلمة المرور',
          importance: Importance.high,
          priority: Priority.high,
          color: const Color(0xFFBC8F24),
          icon: '@mipmap/launcher_icon',
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
    );
  }

  // ── إشعار عام (يُستخدم من NotificationListenerService) ──────
  Future<void> showGenericNotification({
    required String title,
    required String body,
    int id = 2000,
  }) async {
    await init();

    await _plugin.show(
      id,
      title,
      body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          'general_channel',
          'إشعارات عامة',
          channelDescription: 'إشعارات عامة من التطبيق',
          importance: Importance.high,
          priority: Priority.high,
          color: const Color(0xFF0D47A1),
          enableLights: true,
          enableVibration: true,
          icon: '@mipmap/launcher_icon',
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
    );
  }

  // ── إلغاء إشعار معين ─────────────────────────────────────
  Future<void> cancel(int id) async => _plugin.cancel(id);

  // ── إلغاء جميع الإشعارات ─────────────────────────────────
  Future<void> cancelAll() async => _plugin.cancelAll();
}

