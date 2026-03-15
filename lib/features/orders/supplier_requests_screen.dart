// ============================================================
// supplier_requests_screen.dart
// شاشة الطلبات الواردة للمورد — يرى فيها طلبات العملاء ويقبل/يرفض
// ============================================================

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import 'dart:async';
import '../../core/utils/app_theme.dart';
import '../../data/models/service_request.dart';
import '../../data/services/notification_service.dart';
import '../../data/services/request_service.dart';
import '../../providers/auth_provider.dart';

class SupplierRequestsScreen extends StatefulWidget {
  const SupplierRequestsScreen({super.key});

  @override
  State<SupplierRequestsScreen> createState() => _SupplierRequestsScreenState();
}

class _SupplierRequestsScreenState extends State<SupplierRequestsScreen> {
  // للتبع الطلبات التي رأيناها مسبقاً لمنع تكرار الإشعارات
  final Set<String> _seenRequests = {};
  bool _isFirstLoad = true;
  
  late Stream<List<ServiceRequest>> _requestsStream;

  @override
  void initState() {
    super.initState();
    final supplierId = Provider.of<AuthProvider>(context, listen: false).user?.uid ?? '';
    if (supplierId.isNotEmpty) {
      _requestsStream = RequestService().getSupplierRequestsStream(supplierId);
    } else {
      _requestsStream = const Stream.empty();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFF0D1117),
        body: SafeArea(
          child: Column(
            children: [
              _buildHeader(context),
              Expanded(
                child: StreamBuilder<List<ServiceRequest>>(
                  stream: _requestsStream,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                          child: CircularProgressIndicator(
                              color: AppTheme.accent));
                    }

                    final requests = snapshot.data ?? [];
                    
                    // إطلاق إشعار محلي عند وصول طلب جديد
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      for (final r in requests) {
                        if (r.id != null && !_seenRequests.contains(r.id!)) {
                          _seenRequests.add(r.id!);
                          // لا نرسل إشعار عند أول تحميل للطلبات القديمة
                          if (!_isFirstLoad && r.status == RequestStatus.pending) {
                            NotificationService().showNewRequestNotification(
                              clientName: r.clientName,
                            );
                          }
                        }
                      }
                      if (_isFirstLoad) _isFirstLoad = false;
                    });

                    if (requests.isEmpty) {
                      return _buildEmptyState();
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
                      itemCount: requests.length,
                      itemBuilder: (_, i) =>
                          _SupplierRequestCard(request: requests[i]),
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
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('الطلبات الواردة',
                  style: GoogleFonts.cairo(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  )),
              Text('طلبات العملاء المرسلة إليك',
                  style: GoogleFonts.cairo(
                    color: Colors.white.withOpacity(0.4),
                    fontSize: 11,
                  )),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('📬', style: TextStyle(fontSize: 56)),
          const SizedBox(height: 16),
          Text('لا توجد طلبات واردة',
              style: GoogleFonts.cairo(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              )),
          const SizedBox(height: 6),
          Text('ستظهر هنا طلبات العملاء عند إرسالها',
              style: GoogleFonts.cairo(
                color: Colors.white.withOpacity(0.4),
                fontSize: 13,
              )),
        ],
      ),
    );
  }
}

// ── بطاقة طلب واحد من وجهة نظر المورد ───────────────────────
class _SupplierRequestCard extends StatefulWidget {
  final ServiceRequest request;
  const _SupplierRequestCard({required this.request});

  @override
  State<_SupplierRequestCard> createState() => _SupplierRequestCardState();
}

class _SupplierRequestCardState extends State<_SupplierRequestCard> {
  bool _updating = false;
  RequestStatus? _localStatus; // حالة محلية لتحديث البطاقة فوراً دون انتظار الاستريم


  // ── تحديث حالة الطلب ─────────────────────────────────────
  Future<void> _updateStatus(RequestStatus newStatus) async {
    setState(() => _updating = true);
    
    // التحديث المحلي الفوري لمنع اختفاء وبناء القائمة من جديد (Blinking) بسبب التأخير
    setState(() => _localStatus = newStatus); 

    try {
      await RequestService().updateRequestStatus(widget.request.id!, newStatus);
      if (!mounted) return;

      final label = newStatus == RequestStatus.accepted ? 'قبلت' : 'رفضت';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('✅ $label الطلب بنجاح', style: GoogleFonts.cairo()),
        backgroundColor: newStatus == RequestStatus.accepted
            ? AppTheme.success
            : AppTheme.error,
      ));

      // إشعار محلي عند تغيير حالة الطلب
      await NotificationService().showOrderStatusNotification(
        status: newStatus == RequestStatus.accepted ? 'accepted' : 'rejected',
        supplierName: widget.request.clientName,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('حدث خطأ: $e', style: GoogleFonts.cairo()),
          backgroundColor: AppTheme.error,
        ));
      }
    } finally {
      if (mounted) setState(() => _updating = false);
    }
  }

  // ── حوار تأكيد ───────────────────────────────────────────
  Future<void> _confirmAndUpdate(
      RequestStatus newStatus, String actionLabel) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: const Color(0xFF1A2332),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(
            '$actionLabel الطلب',
            style: GoogleFonts.cairo(
                color: Colors.white, fontWeight: FontWeight.w700),
          ),
          content: Text(
            'هل تريد $actionLabel هذا الطلب من "${widget.request.clientName}"؟',
            style: GoogleFonts.cairo(color: Colors.white.withOpacity(0.7)),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text('إلغاء',
                  style:
                      GoogleFonts.cairo(color: Colors.white.withOpacity(0.5))),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(
                actionLabel,
                style: GoogleFonts.cairo(
                  color: newStatus == RequestStatus.accepted
                      ? AppTheme.success
                      : AppTheme.error,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    if (confirmed == true) _updateStatus(newStatus);
  }

  @override
  Widget build(BuildContext context) {
    // نستخدم الحالة المحلية إذا وُجدت، وإلا فحالة الـ Stream القادمة من الفايربيس
    final status = _localStatus ?? widget.request.status;
    final statusColor = _statusColor(status);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.04),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: statusColor.withOpacity(0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── رأسية البطاقة ─────────────────────────────────
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // النوع + الحالة
                Row(
                  children: [
                    Text(widget.request.requestType.icon,
                        style: const TextStyle(fontSize: 24)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(widget.request.requestType.label,
                          style: GoogleFonts.cairo(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          )),
                    ),
                    // شارة الحالة
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: statusColor.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: statusColor.withOpacity(0.4)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(status.icon,
                              style: const TextStyle(fontSize: 11)),
                          const SizedBox(width: 4),
                          Text(status.label,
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

                // بيانات العميل
                _InfoRow(
                    icon: Icons.person_outline_rounded,
                    label: 'العميل',
                    value: widget.request.clientName),
                if (widget.request.clientPhone != null)
                  _InfoRow(
                      icon: Icons.phone_outlined,
                      label: 'الهاتف',
                      value: widget.request.clientPhone!),

                _InfoRow(
                    icon: Icons.location_on_outlined,
                    label: 'الموقع',
                    value: widget.request.location.address),

                // الكميات إن وُجدت
                if (widget.request.concreteVolume != null)
                  _InfoRow(
                      icon: Icons.straighten_outlined,
                      label: 'الكميات',
                      value: '${widget.request.concreteVolume} م³ • '
                          '${widget.request.cementBags?.ceil()} كيس • '
                          '${widget.request.steelTons} طن'),

                _InfoRow(
                    icon: Icons.calendar_today_outlined,
                    label: 'التاريخ',
                    value: _formatDate(widget.request.createdAt)),

                // الملاحظات
                if (widget.request.notes != null &&
                    widget.request.notes!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.03),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '💬 ${widget.request.notes!}',
                      style: GoogleFonts.cairo(
                        color: Colors.white.withOpacity(0.6),
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          // ── الخريطة الصغيرة ───────────────────────────────
          ClipRRect(
            borderRadius:
                const BorderRadius.vertical(bottom: Radius.circular(20)),
            child: SizedBox(
              height: 160,
              child: Stack(
                children: [
                  FlutterMap(
                    options: MapOptions(
                      initialCenter: LatLng(
                        widget.request.location.latitude,
                        widget.request.location.longitude,
                      ),
                      initialZoom: 14.0,
                      interactionOptions: const InteractionOptions(
                        flags: InteractiveFlag.none, // للعرض فقط
                      ),
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.tiez.app',
                      ),
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: LatLng(
                              widget.request.location.latitude,
                              widget.request.location.longitude,
                            ),
                            width: 40,
                            height: 40,
                            child: Container(
                              decoration: BoxDecoration(
                                color: AppTheme.accent,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: AppTheme.accent.withOpacity(0.5),
                                    blurRadius: 10,
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.location_on_rounded,
                                color: Colors.white,
                                size: 22,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  // طبقة شفافة فوق الخريطة لمنع التمرير العرضي
                  Container(color: Colors.transparent),
                ],
              ),
            ),
          ),

          // ── أزرار القبول والرفض (للطلبات المعلقة فقط) ────
          if (status == RequestStatus.pending)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Row(
                children: [
                  // زر القبول
                  Expanded(
                    child: GestureDetector(
                      onTap: _updating
                          ? null
                          : () =>
                              _confirmAndUpdate(RequestStatus.accepted, 'قبول'),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          color: AppTheme.success.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                              color: AppTheme.success.withOpacity(0.5)),
                        ),
                        child: _updating
                            ? const Center(
                                child: SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                      color: AppTheme.success, strokeWidth: 2),
                                ),
                              )
                            : Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.check_circle_outline,
                                      color: AppTheme.success, size: 18),
                                  const SizedBox(width: 6),
                                  Text('قبول الطلب',
                                      style: GoogleFonts.cairo(
                                        color: AppTheme.success,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                      )),
                                ],
                              ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  // زر الرفض
                  Expanded(
                    child: GestureDetector(
                      onTap: _updating
                          ? null
                          : () =>
                              _confirmAndUpdate(RequestStatus.rejected, 'رفض'),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          color: AppTheme.error.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                              color: AppTheme.error.withOpacity(0.4)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.cancel_outlined,
                                color: AppTheme.error.withOpacity(0.8),
                                size: 18),
                            const SizedBox(width: 6),
                            Text('رفض الطلب',
                                style: GoogleFonts.cairo(
                                  color: AppTheme.error.withOpacity(0.8),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                )),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            // رسالة للطلبات المعالجة
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              child: Text(
                status == RequestStatus.accepted
                    ? '✅ تمت الموافقة على هذا الطلب'
                    : '❌ تم رفض هذا الطلب',
                style: GoogleFonts.cairo(
                  color: statusColor.withOpacity(0.7),
                  fontSize: 12,
                ),
              ),
            ),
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

// ── صف معلومة ─────────────────────────────────────────────────
class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label, value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Colors.white.withOpacity(0.35), size: 14),
          const SizedBox(width: 8),
          Text('$label: ',
              style: GoogleFonts.cairo(
                color: Colors.white.withOpacity(0.4),
                fontSize: 12,
              )),
          Expanded(
            child: Text(value,
                style: GoogleFonts.cairo(
                  color: Colors.white.withOpacity(0.7),
                  fontSize: 12,
                )),
          ),
        ],
      ),
    );
  }
}
