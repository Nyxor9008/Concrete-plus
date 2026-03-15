// ============================================================
// client_orders_screen.dart
// شاشة طلباتي — يرى فيها العميل جميع طلباته مع حالاتها
// ============================================================

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../core/utils/app_theme.dart';
import '../../data/models/service_request.dart';
import '../../data/services/notification_service.dart';
import '../../data/services/request_service.dart';
import '../../providers/auth_provider.dart';
import 'send_request_screen.dart';

class ClientOrdersScreen extends StatefulWidget {
  const ClientOrdersScreen({super.key});

  @override
  State<ClientOrdersScreen> createState() => _ClientOrdersScreenState();
}

class _ClientOrdersScreenState extends State<ClientOrdersScreen> {
  // فلتر الحالة — null = الكل
  RequestStatus? _filterStatus;

  // آخر حالة معروفة لكل طلب (لتجنّب إرسال إشعارات متكررة)
  final Map<String, RequestStatus> _lastStatusByRequestId = {};

  @override
  Widget build(BuildContext context) {
    final userId = Provider.of<AuthProvider>(context, listen: false).user!.uid;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFF0D1117),
        body: SafeArea(
          child: Column(
            children: [
              _buildHeader(context),
              _buildFilterBar(),
              Expanded(
                child: StreamBuilder<List<ServiceRequest>>(
                  stream: RequestService().getClientRequestsStream(userId),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                          child: CircularProgressIndicator(
                              color: AppTheme.accent));
                    }

                    final allRequests = snapshot.data ?? [];

                    // إذا تغيرت حالة أي طلب منذ آخر مرة، أرسل إشعار محلي
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      for (final r in allRequests) {
                        if (r.id == null) continue;
                        final prevStatus = _lastStatusByRequestId[r.id!];
                        if (prevStatus != null && prevStatus != r.status) {
                          NotificationService().showOrderStatusNotification(
                            status: r.status == RequestStatus.accepted
                                ? 'accepted'
                                : 'rejected',
                            supplierName: r.supplierName,
                          );
                        }
                        _lastStatusByRequestId[r.id!] = r.status;
                      }
                    });

                    final requests = _filterStatus == null
                        ? allRequests
                        : allRequests
                            .where((r) => r.status == _filterStatus)
                            .toList();

                    if (requests.isEmpty) {
                      return _buildEmptyState(context);
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
                      itemCount: requests.length,
                      itemBuilder: (_, i) => _RequestCard(request: requests[i]),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        // زر طلب جديد
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: AppTheme.accent,
          onPressed: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const SendRequestScreen())),
          icon: const Icon(Icons.add_rounded, color: Colors.white),
          label: Text('طلب جديد',
              style: GoogleFonts.cairo(
                  color: Colors.white, fontWeight: FontWeight.w700)),
        ),
      ),
    );
  }

  // ── الرأسية ───────────────────────────────────────────────
  Widget _buildHeader(BuildContext context) {
    return Padding(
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
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('طلباتي',
                    style: GoogleFonts.cairo(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    )),
                Text('سجل جميع طلباتك',
                    style: GoogleFonts.cairo(
                      color: Colors.white.withOpacity(0.4),
                      fontSize: 11,
                    )),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── شريط فلتر الحالة ─────────────────────────────────────
  Widget _buildFilterBar() {
    final options = <RequestStatus?>[null, ...RequestStatus.values];
    return SizedBox(
      height: 42,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: options.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final opt = options[i];
          final isSelected = _filterStatus == opt;
          final label = opt == null ? 'الكل' : opt.label;

          return GestureDetector(
            onTap: () => setState(() => _filterStatus = opt),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                color: isSelected
                    ? _statusColor(opt).withOpacity(0.15)
                    : Colors.white.withOpacity(0.05),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isSelected
                      ? _statusColor(opt)
                      : Colors.white.withOpacity(0.1),
                ),
              ),
              child: Text(label,
                  style: GoogleFonts.cairo(
                    color: isSelected
                        ? _statusColor(opt)
                        : Colors.white.withOpacity(0.5),
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
                  )),
            ),
          );
        },
      ),
    );
  }

  // ── حالة فارغة ───────────────────────────────────────────
  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('📋', style: TextStyle(fontSize: 56)),
          const SizedBox(height: 16),
          Text('لا توجد طلبات بعد',
              style: GoogleFonts.cairo(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              )),
          const SizedBox(height: 6),
          Text('اضغط "طلب جديد" لإرسال أول طلب',
              style: GoogleFonts.cairo(
                color: Colors.white.withOpacity(0.4),
                fontSize: 13,
              )),
          const SizedBox(height: 20),
          GestureDetector(
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const SendRequestScreen())),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              decoration: BoxDecoration(
                color: AppTheme.accent.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.accent.withOpacity(0.5)),
              ),
              child: Text('إرسال طلب جديد ←',
                  style: GoogleFonts.cairo(
                    color: AppTheme.accent,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  )),
            ),
          ),
        ],
      ),
    );
  }

  // ── لون الحالة ───────────────────────────────────────────
  Color _statusColor(RequestStatus? status) {
    switch (status) {
      case RequestStatus.pending:
        return AppTheme.accent;
      case RequestStatus.accepted:
        return AppTheme.success;
      case RequestStatus.rejected:
        return AppTheme.error;
      case null:
        return AppTheme.primaryLight;
    }
  }
}

// ── بطاقة الطلب ──────────────────────────────────────────────
class _RequestCard extends StatelessWidget {
  final ServiceRequest request;
  const _RequestCard({required this.request});

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor(request.status);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.04),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: statusColor.withOpacity(0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── الصف العلوي: نوع الخدمة + الحالة
          Row(
            children: [
              Text(request.requestType.icon,
                  style: const TextStyle(fontSize: 22)),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(request.requestType.label,
                        style: GoogleFonts.cairo(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        )),
                    Text(request.supplierName,
                        style: GoogleFonts.cairo(
                          color: Colors.white.withOpacity(0.5),
                          fontSize: 12,
                        )),
                  ],
                ),
              ),
              // شارة الحالة
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: statusColor.withOpacity(0.4)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(request.status.icon,
                        style: const TextStyle(fontSize: 11)),
                    const SizedBox(width: 4),
                    Text(request.status.label,
                        style: GoogleFonts.cairo(
                          color: statusColor,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        )),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),
          // فاصل
          Divider(color: Colors.white.withOpacity(0.06), height: 1),
          const SizedBox(height: 12),

          // ── الموقع
          Row(
            children: [
              Icon(Icons.location_on_outlined,
                  color: Colors.white.withOpacity(0.4), size: 14),
              const SizedBox(width: 6),
              Expanded(
                child: Text(request.location.address,
                    style: GoogleFonts.cairo(
                      color: Colors.white.withOpacity(0.5),
                      fontSize: 12,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
              ),
            ],
          ),

          const SizedBox(height: 6),

          // ── الكميات (إن وُجدت)
          if (request.concreteVolume != null)
            Row(
              children: [
                Icon(Icons.straighten_outlined,
                    color: Colors.white.withOpacity(0.4), size: 14),
                const SizedBox(width: 6),
                Text(
                  '${request.concreteVolume} م³ خرسانة • '
                  '${request.cementBags?.ceil()} كيس • '
                  '${request.steelTons} طن حديد',
                  style: GoogleFonts.cairo(
                    color: Colors.white.withOpacity(0.5),
                    fontSize: 12,
                  ),
                ),
              ],
            ),

          const SizedBox(height: 6),

          // ── التاريخ
          Row(
            children: [
              Icon(Icons.calendar_today_outlined,
                  color: Colors.white.withOpacity(0.3), size: 13),
              const SizedBox(width: 6),
              Text(
                _formatDate(request.createdAt),
                style: GoogleFonts.cairo(
                  color: Colors.white.withOpacity(0.3),
                  fontSize: 11,
                ),
              ),
            ],
          ),

          // ── الملاحظات
          if (request.notes != null && request.notes!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.03),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(request.notes!,
                  style: GoogleFonts.cairo(
                    color: Colors.white.withOpacity(0.5),
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                  )),
            ),
          ],
        ],
      ),
    );
  }

  Color _statusColor(RequestStatus s) {
    switch (s) {
      case RequestStatus.pending:
        return AppTheme.accent;
      case RequestStatus.accepted:
        return AppTheme.success;
      case RequestStatus.rejected:
        return AppTheme.error;
    }
  }

  String _formatDate(DateTime dt) {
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
    return '${dt.day} ${months[dt.month]} ${dt.year}';
  }
}
