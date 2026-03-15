// ============================================================
// app_notification.dart
// نموذج الإشعار الداخلي للتطبيق
// المصادر: تغيير حالة الطلب، تحديث أسعار الموردين
// ============================================================

import 'package:cloud_firestore/cloud_firestore.dart';

// ── نوع الإشعار ──────────────────────────────────────────────
enum AppNotificationType {
  requestAccepted,  // تم قبول الطلب
  requestRejected,  // تم رفض الطلب
  priceUpdated,     // تم تحديث سعر مورد
  newRequest,       // [جديد] طلب جديد (للمورد)
  requestCancelled, // [جديد] إلغاء طلب (للمورد)
  newReview,        // [جديد] تقييم جديد (للمورد)
  systemAlert,      // [جديد] تنبيه إداري (عام)
}

extension AppNotificationTypeData on AppNotificationType {
  String get icon {
    switch (this) {
      case AppNotificationType.requestAccepted: return '✅';
      case AppNotificationType.requestRejected: return '❌';
      case AppNotificationType.priceUpdated:    return '💰';
      case AppNotificationType.newRequest:      return '📦';
      case AppNotificationType.requestCancelled:return '🚫';
      case AppNotificationType.newReview:       return '⭐';
      case AppNotificationType.systemAlert:     return '📢';
    }
  }

  String get label {
    switch (this) {
      case AppNotificationType.requestAccepted: return 'تم قبول طلبك';
      case AppNotificationType.requestRejected: return 'تم رفض طلبك';
      case AppNotificationType.priceUpdated:    return 'تحديث أسعار';
      case AppNotificationType.newRequest:      return 'طلب جديد';
      case AppNotificationType.requestCancelled:return 'إلغاء طلب';
      case AppNotificationType.newReview:       return 'تقييم جديد';
      case AppNotificationType.systemAlert:     return 'تنبيه إداري';
    }
  }
}

// ── نموذج الإشعار ────────────────────────────────────────────
class AppNotification {
  final String?              id;
  final String               userId;       // معرف المستخدم المستهدف
  final AppNotificationType  type;         // نوع الإشعار
  final String               title;        // عنوان الإشعار
  final String               body;         // نص الإشعار
  final bool                 isRead;       // هل قرأه المستخدم؟
  final DateTime             createdAt;

  const AppNotification({
    this.id,
    required this.userId,
    required this.type,
    required this.title,
    required this.body,
    this.isRead = false,
    required this.createdAt,
  });

  // ── تحويل إلى Firestore ───────────────────────────────────
  Map<String, dynamic> toFirestore() => {
    'userId':    userId,
    'type':      type.name,
    'title':     title,
    'body':      body,
    'isRead':    isRead,
    'createdAt': Timestamp.fromDate(createdAt),
  };

  // ── إنشاء من Firestore ────────────────────────────────────
  factory AppNotification.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return AppNotification(
      id:        doc.id,
      userId:    d['userId']  ?? '',
      type:      AppNotificationType.values.firstWhere(
        (t) => t.name == d['type'],
        orElse: () => AppNotificationType.priceUpdated,
      ),
      title:     d['title']   ?? '',
      body:      d['body']    ?? '',
      isRead:    d['isRead']  ?? false,
      createdAt: (d['createdAt'] as Timestamp).toDate(),
    );
  }

  // ── نسخة مقروءة ──────────────────────────────────────────
  AppNotification copyWithRead() => AppNotification(
    id:        id,
    userId:    userId,
    type:      type,
    title:     title,
    body:      body,
    isRead:    true,
    createdAt: createdAt,
  );
}
