// ============================================================
// notification_screen.dart
// شاشة الإشعارات الداخلية للمستخدم
// ============================================================

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/utils/app_theme.dart';
import '../../data/models/app_notification.dart';
import '../../data/services/notification_service_db.dart';
import '../../providers/auth_provider.dart';

// ✅ StatefulWidget بدل StatelessWidget
class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  late final NotificationServiceDB _svc;
  late final String _userId;
  late final Stream<List<AppNotification>> _stream;

  // ✅ الحل الجذري: نحفظ آخر بيانات ناجحة
  // حتى لو جاء snapshot فارغ أو خطأ — نبقي البيانات ظاهرة
  List<AppNotification> _lastGoodData = [];
  bool _firstLoad = true;

  @override
  void initState() {
    super.initState();
    _svc = NotificationServiceDB();
    _userId = Provider.of<AuthProvider>(context, listen: false).user?.uid ?? '';
    _stream = _svc.streamForUser(_userId);
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: SafeArea(
          child: Column(
            children: [
              // ── الترويسة ────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.arrow_forward_ios_rounded,
                            color: Colors.white, size: 18),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Text('الإشعارات',
                        style: GoogleFonts.cairo(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        )),
                    const Spacer(),
                    TextButton(
                      onPressed: () => _svc.markAllAsRead(_userId),
                      child: Text('قراءة الكل',
                          style: GoogleFonts.cairo(
                            color: AppTheme.accent,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          )),
                    ),
                  ],
                ),
              ),

              // ── قائمة الإشعارات ──────────────────────────
              Expanded(
                child: StreamBuilder<List<AppNotification>>(
                  stream: _stream,
                  builder: (context, snapshot) {
                    // ── حالة التحميل الأولى فقط ─────────────
                    if (_firstLoad &&
                        snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                          child: CircularProgressIndicator(
                              color: AppTheme.accent));
                    }

                    // ✅ إذا وصلت بيانات جديدة وهي ليست فارغة
                    // احفظها في _lastGoodData
                    if (snapshot.hasData && snapshot.data!.isNotEmpty) {
                      _lastGoodData = snapshot.data!;
                      _firstLoad = false;
                    } else if (snapshot.hasData &&
                        snapshot.data!.isEmpty &&
                        _firstLoad) {
                      // أول تحميل وفارغة فعلاً
                      _firstLoad = false;
                    }

                    // ✅ استخدم _lastGoodData دائماً إذا كانت موجودة
                    // هذا يمنع الاختفاء المفاجئ
                    final notifications = _lastGoodData.isNotEmpty
                        ? _lastGoodData
                        : (snapshot.data ?? []);

                    if (notifications.isEmpty && !_firstLoad) {
                      return _buildEmptyState();
                    }

                    return ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
                      itemCount: notifications.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (_, i) => _NotificationCard(
                        notification: notifications[i],
                        onTap: () {
                          if (!notifications[i].isRead) {
                            _svc.markAsRead(notifications[i].id!);
                          }
                        },
                        onDismiss: () {
                          // ✅ نحذفها من _lastGoodData فوراً
                          // حتى لا تظهر مرة أخرى قبل تحديث Firestore
                          setState(() {
                            _lastGoodData.removeWhere(
                                (n) => n.id == notifications[i].id);
                          });
                          _svc.deleteNotification(notifications[i].id!);
                        },
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.05),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.notifications_none_rounded,
                color: Colors.white38, size: 36),
          ),
          const SizedBox(height: 16),
          Text('لا توجد إشعارات',
              style: GoogleFonts.cairo(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              )),
          const SizedBox(height: 6),
          Text('ستظهر هنا إشعارات طلباتك وتحديثات الأسعار',
              style: GoogleFonts.cairo(
                color: Colors.white.withOpacity(0.4),
                fontSize: 13,
              ),
              textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

// ── بطاقة إشعار واحد ─────────────────────────────────────────
class _NotificationCard extends StatelessWidget {
  final AppNotification notification;
  final VoidCallback onTap;
  final VoidCallback onDismiss;

  const _NotificationCard({
    required this.notification,
    required this.onTap,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final isRead = notification.isRead;

    return Dismissible(
      key: Key(notification.id ?? notification.createdAt.toString()),
      direction: DismissDirection.startToEnd,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: AppTheme.error.withOpacity(0.2),
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Icon(Icons.delete_outline_rounded,
            color: AppTheme.error, size: 22),
      ),
      onDismissed: (_) => onDismiss(),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            // الإشعار غير المقروء له خلفية مميزة
            color: isRead
                ? Colors.white.withOpacity(0.04)
                : AppTheme.accent.withOpacity(0.08),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isRead
                  ? Colors.white.withOpacity(0.07)
                  : AppTheme.accent.withOpacity(0.3),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── أيقونة نوع الإشعار ─────────────────────
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: _bgColor().withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(notification.type.icon,
                      style: const TextStyle(fontSize: 20)),
                ),
              ),
              const SizedBox(width: 12),

              // ── محتوى الإشعار ──────────────────────────
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // العنوان
                    Text(notification.title,
                        style: GoogleFonts.cairo(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight:
                              isRead ? FontWeight.w500 : FontWeight.w700,
                        )),
                    const SizedBox(height: 3),
                    // النص
                    Text(notification.body,
                        style: GoogleFonts.cairo(
                          color: Colors.white.withOpacity(0.55),
                          fontSize: 12,
                        )),
                    const SizedBox(height: 6),
                    // التاريخ
                    Text(
                      _formatDate(notification.createdAt),
                      style: GoogleFonts.cairo(
                        color: Colors.white.withOpacity(0.3),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),

              // ── نقطة الإشعار غير المقروء ───────────────
              if (!isRead)
                Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.only(top: 4, right: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.accent,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Color _bgColor() {
    switch (notification.type) {
      case AppNotificationType.requestAccepted:
        return AppTheme.success;
      case AppNotificationType.requestRejected:
      case AppNotificationType.requestCancelled:
        return AppTheme.error;
      case AppNotificationType.priceUpdated:
        return Colors.blue;
      case AppNotificationType.newRequest:
        return AppTheme.accent; // Or any suitable color
      case AppNotificationType.newReview:
        return Colors.orange;
      case AppNotificationType.systemAlert:
        return Colors.grey;
    }
  }

  String _formatDate(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 60) return 'منذ ${diff.inMinutes} دقيقة';
    if (diff.inHours < 24) return 'منذ ${diff.inHours} ساعة';
    if (diff.inDays == 1) return 'أمس';
    final months = [
      '',
      'يناير',
      'فبراير',
      'مارس',
      'أبريل',
      'مايو',
      'يونيو',
      'يوليو',
      'أغسطس',
      'سبتمبر',
      'أكتوبر',
      'نوفمبر',
      'ديسمبر'
    ];
    return '${dt.day} ${months[dt.month]}';
  }
}

