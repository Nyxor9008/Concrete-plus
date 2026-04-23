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
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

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
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primaryColor = theme.textTheme.bodyLarge?.color ?? Colors.black;
    final canPop = Navigator.canPop(context);
    
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: AppBar(
          backgroundColor: theme.appBarTheme.backgroundColor ?? theme.scaffoldBackgroundColor,
          elevation: 0,
          leadingWidth: canPop ? 70 : 16,
          leading: canPop ? Padding(
            padding: const EdgeInsets.only(right: 16, top: 8, bottom: 8),
            child: GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                decoration: BoxDecoration(
                  color: isDark ? Colors.white.withOpacity(0.08) : AppTheme.borderLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.arrow_forward_ios_rounded,
                    color: primaryColor, size: 18),
              ),
            ),
          ) : const SizedBox.shrink(),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.incomingRequests,
                  style: GoogleFonts.cairo(
                    color: primaryColor,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  )),
              Text(l10n.dashboard, // OR a better subtext if available
                  style: GoogleFonts.cairo(
                    color: primaryColor.withOpacity(0.4),
                    fontSize: 11,
                  )),
            ],
          ),
          bottom: TabBar(
            indicatorColor: AppTheme.accent,
            labelStyle: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 13),
            unselectedLabelStyle: GoogleFonts.cairo(fontSize: 12),
            labelColor: primaryColor,
            unselectedLabelColor: primaryColor.withOpacity(0.5),
            tabs: [
              Tab(text: l10n.pending),
              Tab(text: l10n.accepted),
              Tab(text: l10n.rejected),
            ],
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: StreamBuilder<List<ServiceRequest>>(
                  stream: _requestsStream,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                          child: CircularProgressIndicator(
                              color: AppTheme.accent));
                    }

                    final allRequests = snapshot.data ?? [];
                    
                    // إطلاق إشعار محلي عند وصول طلب جديد
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      for (final r in allRequests) {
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

                    if (allRequests.isEmpty) {
                      return _buildEmptyState(context, primaryColor);
                    }

                    return TabBarView(
                      children: [
                        _buildRequestList(allRequests, RequestStatus.pending, primaryColor, isDark),
                        _buildRequestList(allRequests, RequestStatus.accepted, primaryColor, isDark),
                        _buildRequestList(allRequests, RequestStatus.rejected, primaryColor, isDark),
                      ],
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

  Widget _buildRequestList(List<ServiceRequest> requests, RequestStatus status, Color primaryColor, bool isDark) {
    final filtered = requests.where((r) => r.status == status).toList();
    if (filtered.isEmpty) {
      return _buildEmptyState(context, primaryColor);
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
      itemCount: filtered.length,
      itemBuilder: (_, i) =>
          _SupplierRequestCard(request: filtered[i], primaryColor: primaryColor, isDark: isDark),
    );
  }

  Widget _buildEmptyState(BuildContext context, Color primaryColor) {
    final l10n = AppLocalizations.of(context)!;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('📬', style: TextStyle(fontSize: 56)),
          const SizedBox(height: 16),
          Text(l10n.noResults,
              style: GoogleFonts.cairo(
                color: primaryColor,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              )),
          const SizedBox(height: 6),
          Text('لا توجد طلبات في هذا القسم حالياً',
              style: GoogleFonts.cairo(
                color: primaryColor.withOpacity(0.4),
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
  final Color primaryColor;
  final bool isDark;

  const _SupplierRequestCard({
    required this.request,
    required this.primaryColor,
    required this.isDark,
  });

  @override
  State<_SupplierRequestCard> createState() => _SupplierRequestCardState();
}

class _SupplierRequestCardState extends State<_SupplierRequestCard> {
  bool _updating = false;
  RequestStatus? _localStatus; // حالة محلية لتحديث البطاقة فوراً دون انتظار الاستريم


  // ── تحديث حالة الطلب ─────────────────────────────────────
  Future<void> _updateStatus(RequestStatus newStatus, {String? rejectionReason}) async {
    setState(() => _updating = true);
    
    // التحديث المحلي الفوري لمنع اختفاء وبناء القائمة من جديد (Blinking) بسبب التأخير
    setState(() => _localStatus = newStatus); 

    try {
      await RequestService().updateRequestStatus(widget.request.id!, newStatus, rejectionReason: rejectionReason);
      if (!mounted) return;

      final l10n = AppLocalizations.of(context)!;
      final label = newStatus == RequestStatus.accepted ? l10n.approve : l10n.reject;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('✅ $label ${l10n.success}', style: GoogleFonts.cairo()),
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
    final l10n = AppLocalizations.of(context)!;
    final isRejecting = newStatus == RequestStatus.rejected;
    final reasonCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
          backgroundColor: widget.isDark ? const Color(0xFF1A2332) : AppTheme.surfaceLight,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(
            '$actionLabel ${l10n.request}',
            style: GoogleFonts.cairo(
                color: widget.primaryColor, fontWeight: FontWeight.w700),
          ),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${l10n.confirmReject} "$actionLabel" ${widget.request.clientName}?',
                  style: GoogleFonts.cairo(color: widget.primaryColor.withOpacity(0.7)),
                ),
                if (isRejecting) ...[
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: reasonCtrl,
                    style: GoogleFonts.cairo(color: widget.primaryColor),
                    decoration: InputDecoration(
                      labelText: 'سبب الرفض (مطلوب)',
                      labelStyle: GoogleFonts.cairo(color: widget.primaryColor.withOpacity(0.5)),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                    validator: (v) => v == null || v.trim().isEmpty ? 'يرجى كتابة سبب الرفض للعميل' : null,
                    maxLines: 3,
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n.cancel,
                  style:
                      GoogleFonts.cairo(color: widget.primaryColor.withOpacity(0.5))),
            ),
            TextButton(
              onPressed: () {
                if (isRejecting && !formKey.currentState!.validate()) {
                  return;
                }
                Navigator.pop(context, true);
              },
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
    );
    if (confirmed == true) {
      _updateStatus(newStatus, rejectionReason: isRejecting ? reasonCtrl.text.trim() : null);
    }
  }

  @override
  Widget build(BuildContext context) {
    // نستخدم الحالة المحلية إذا وُجدت، وإلا فحالة الـ Stream القادمة من الفايربيس
    final status = _localStatus ?? widget.request.status;
    final statusColor = _statusColor(status);
    final l10n = AppLocalizations.of(context)!;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: widget.isDark ? Colors.white.withOpacity(0.04) : AppTheme.surfaceLight,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: widget.isDark ? statusColor.withOpacity(0.25) : AppTheme.borderLight),
        boxShadow: widget.isDark ? [] : [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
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
                            color: widget.primaryColor,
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
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: statusColor.withOpacity(0.4)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(status.icon,
                              style: const TextStyle(fontSize: 11)),
                          const SizedBox(width: 4),
                          Text(_getStatusLabel(context, status),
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
                    label: AppLocalizations.of(context)!.fullName,
                    value: widget.request.clientName,
                    primaryColor: widget.primaryColor),
                if (widget.request.clientPhone != null)
                  _InfoRow(
                      icon: Icons.phone_outlined,
                      label: AppLocalizations.of(context)!.phoneNumber,
                      value: widget.request.clientPhone!,
                      primaryColor: widget.primaryColor),

                _InfoRow(
                    icon: Icons.location_on_outlined,
                    label: AppLocalizations.of(context)!.settings, // OR Location
                    value: widget.request.location.address,
                    primaryColor: widget.primaryColor),

                if (widget.request.concreteVolume != null)
                  _InfoRow(
                      icon: Icons.straighten_outlined,
                      label: AppLocalizations.of(context)!.results,
                      value: '${widget.request.concreteVolume} ${AppLocalizations.of(context)!.cubicMeter} • '
                          '${widget.request.cementBags?.ceil()} ${AppLocalizations.of(context)!.cementBag} • '
                          '${widget.request.steelTons} ${AppLocalizations.of(context)!.steelTon}',
                      primaryColor: widget.primaryColor),

                _InfoRow(
                    icon: Icons.calendar_today_outlined,
                    label: AppLocalizations.of(context)!.reports,
                    value: _formatDate(context, widget.request.createdAt),
                    primaryColor: widget.primaryColor),

                // الملاحظات
                if (widget.request.notes != null &&
                    widget.request.notes!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: widget.isDark ? Colors.white.withOpacity(0.03) : AppTheme.bgLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '💬 ${widget.request.notes!}',
                      style: GoogleFonts.cairo(
                        color: widget.primaryColor.withOpacity(0.6),
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          ClipRRect(
            borderRadius:
                const BorderRadius.vertical(bottom: Radius.circular(20)),
            child: SizedBox(
              height: 300,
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
                        urlTemplate: 'https://mt1.google.com/vt/lyrs=y&x={x}&y={y}&z={z}',
                        userAgentPackageName: 'com.tiez.app',
                      ),
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: LatLng(
                              widget.request.location.latitude,
                              widget.request.location.longitude,
                            ),
                            width: 60,
                            height: 60,
                            child: const Icon(
                                Icons.location_on_rounded,
                                color: Colors.red,
                                size: 45,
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
                              _confirmAndUpdate(RequestStatus.accepted, l10n.approve),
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
                                  Text(AppLocalizations.of(context)!.approve,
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
                              _confirmAndUpdate(RequestStatus.rejected, l10n.reject),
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
                            Text(AppLocalizations.of(context)!.reject,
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
                    ? '✅ ${AppLocalizations.of(context)!.accepted}'
                    : '❌ ${AppLocalizations.of(context)!.rejected}',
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

  String _formatDate(BuildContext context, DateTime dt) {
    // Basic formatting without hardcoded Arabic months if possible, 
    // or use localizations for months. For simplicity, we'll use a better approach.
    return '${dt.day}/${dt.month}/${dt.year}';
  }

  String _getStatusLabel(BuildContext context, RequestStatus s) {
    final l10n = AppLocalizations.of(context)!;
    switch (s) {
      case RequestStatus.pending: return l10n.pending;
      case RequestStatus.accepted: return l10n.accepted;
      case RequestStatus.rejected: return l10n.rejected;
    }
  }
}

// ── صف معلومة ─────────────────────────────────────────────────
class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label, value;
  final Color primaryColor;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.primaryColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: primaryColor.withOpacity(0.35), size: 14),
          const SizedBox(width: 8),
          Text('$label: ',
              style: GoogleFonts.cairo(
                color: primaryColor.withOpacity(0.5),
                fontSize: 12,
              )),
          Expanded(
            child: Text(value,
                style: GoogleFonts.cairo(
                  color: primaryColor.withOpacity(0.8),
                  fontSize: 12,
                )),
          ),
        ],
      ),
    );
  }
}
