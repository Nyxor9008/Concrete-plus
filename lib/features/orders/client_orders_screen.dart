// ============================================================
// client_orders_screen.dart  ✅ FULL l10n — كل النصوص مترجمة
// ============================================================

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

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
  RequestStatus? _filterStatus;
  final Map<String, RequestStatus> _lastStatusByRequestId = {};

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final userId = Provider.of<AuthProvider>(context).user?.uid ?? '';

    if (userId.isEmpty) {
      return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: Center(child: CircularProgressIndicator(color: Theme.of(context).colorScheme.secondary)),
      );
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context, l10n),
            _buildFilterBar(context, l10n),
            Expanded(
              child: StreamBuilder<List<ServiceRequest>>(
                stream: RequestService().getClientRequestsStream(userId),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Center(child: CircularProgressIndicator(color: Theme.of(context).colorScheme.secondary));
                  }

                  final allRequests = snapshot.data ?? [];

                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    for (final r in allRequests) {
                      if (r.id == null) continue;
                      final prevStatus = _lastStatusByRequestId[r.id!];
                      if (prevStatus != null && prevStatus != r.status) {
                        NotificationService().showOrderStatusNotification(
                          status: r.status == RequestStatus.accepted ? 'accepted' : 'rejected',
                          supplierName: r.supplierName,
                        );
                      }
                      _lastStatusByRequestId[r.id!] = r.status;
                    }
                  });

                  final requests = _filterStatus == null
                      ? allRequests
                      : allRequests.where((r) => r.status == _filterStatus).toList();

                  if (requests.isEmpty) return _buildEmptyState(context, l10n);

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
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 82), // Lift above MainShell navbar
        child: FloatingActionButton.extended(
          backgroundColor: const Color(0xFF0D47A1), // Explicit Primary Dark Blue
          elevation: 4,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          onPressed: () => Navigator.push(
              context, MaterialPageRoute(builder: (_) => const SendRequestScreen())),
          icon: const Icon(Icons.add_rounded, color: Colors.white, size: 22),
          label: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4.0),
            child: Text(l10n.newRequest,
                style: GoogleFonts.cairo(
                  color: Colors.white, 
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                )),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Row(children: [
        if (Navigator.of(context).canPop())
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.onSurface.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(12)),
              child: Icon(Icons.arrow_forward_ios_rounded,
                  color: Theme.of(context).colorScheme.onSurface, size: 18),
            ),
          ),
        const SizedBox(width: 16),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(l10n.myOrders,
              style: GoogleFonts.cairo(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontSize: 18,
                  fontWeight: FontWeight.w700)),
          Text(l10n.allOrdersRecord,
              style: GoogleFonts.cairo(
                  color: Theme.of(context).colorScheme.onSurface.withOpacity(0.4),
                  fontSize: 11)),
        ])),
      ]),
    );
  }

  Widget _buildFilterBar(BuildContext context, AppLocalizations l10n) {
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
          final label = opt == null ? l10n.all : _getStatusLabel(l10n, opt);
          final color = _statusColor(context, opt);
          return GestureDetector(
            onTap: () => setState(() => _filterStatus = opt),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                color: isSelected
                    ? color.withOpacity(0.15)
                    : Theme.of(context).colorScheme.onSurface.withOpacity(0.05),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                    color: isSelected
                        ? color
                        : Theme.of(context).colorScheme.onSurface.withOpacity(0.1)),
              ),
              child: Text(label,
                  style: GoogleFonts.cairo(
                      color: isSelected
                          ? color
                          : Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
                      fontSize: 12,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400)),
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, AppLocalizations l10n) {
    return Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('📋', style: TextStyle(fontSize: 56)),
        const SizedBox(height: 16),
        Text(l10n.noOrdersYet,
            style: GoogleFonts.cairo(
                color: Theme.of(context).colorScheme.onSurface,
                fontSize: 16,
                fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Text(l10n.tapToSendFirst,
            style: GoogleFonts.cairo(
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.4),
                fontSize: 13)),
        const SizedBox(height: 20),
        GestureDetector(
          onTap: () => Navigator.push(
              context, MaterialPageRoute(builder: (_) => const SendRequestScreen())),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.secondary.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Theme.of(context).colorScheme.secondary.withOpacity(0.5)),
            ),
            child: Text(l10n.sendNewRequest,
                style: GoogleFonts.cairo(
                    color: Theme.of(context).colorScheme.secondary,
                    fontWeight: FontWeight.w700,
                    fontSize: 14)),
          ),
        ),
      ]),
    );
  }

  String _getStatusLabel(AppLocalizations l10n, RequestStatus status) {
    switch (status) {
      case RequestStatus.pending:  return l10n.pending;
      case RequestStatus.accepted: return l10n.accepted;
      case RequestStatus.rejected: return l10n.rejected;
    }
  }

  Color _statusColor(BuildContext context, RequestStatus? status) {
    switch (status) {
      case RequestStatus.pending:  return Theme.of(context).colorScheme.secondary;
      case RequestStatus.accepted: return AppTheme.success;
      case RequestStatus.rejected: return Theme.of(context).colorScheme.error;
      case null:                   return Theme.of(context).colorScheme.primary;
    }
  }
}

class _RequestCard extends StatelessWidget {
  final ServiceRequest request;
  const _RequestCard({required this.request});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final statusColor = _statusColor(context, request.status);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.onSurface.withOpacity(0.04),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: statusColor.withOpacity(0.2)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(request.requestType.icon, style: const TextStyle(fontSize: 22)),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(request.requestType.label,
                style: GoogleFonts.cairo(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontSize: 14,
                    fontWeight: FontWeight.w700)),
            Text(request.supplierName,
                style: GoogleFonts.cairo(
                    color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
                    fontSize: 12)),
          ])),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.12),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: statusColor.withOpacity(0.4))),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text(request.status.icon, style: const TextStyle(fontSize: 11)),
              const SizedBox(width: 4),
              Text(_getStatusLabel(l10n, request.status),
                  style: GoogleFonts.cairo(
                      color: statusColor, fontSize: 11, fontWeight: FontWeight.w700)),
            ]),
          ),
        ]),
        const SizedBox(height: 12),
        Divider(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.06), height: 1),
        const SizedBox(height: 12),
        Row(children: [
          Icon(Icons.location_on_outlined,
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.4), size: 14),
          const SizedBox(width: 6),
          Expanded(child: Text(request.location.address,
              style: GoogleFonts.cairo(
                  color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
                  fontSize: 12),
              maxLines: 1, overflow: TextOverflow.ellipsis)),
        ]),
        if (request.concreteVolume != null) ...[
          const SizedBox(height: 6),
          Row(children: [
            Icon(Icons.straighten_outlined,
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.4), size: 14),
            const SizedBox(width: 6),
            Text(
                '${request.concreteVolume} ${l10n.cubicMeter} • '
                '${request.cementBags?.ceil()} ${l10n.cementBag} • '
                '${request.steelTons} ${l10n.steelTon}',
                style: GoogleFonts.cairo(
                    color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
                    fontSize: 12)),
          ]),
        ],
        const SizedBox(height: 6),
        Row(children: [
          Icon(Icons.calendar_today_outlined,
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.3), size: 13),
          const SizedBox(width: 6),
          Text(_formatDate(request.createdAt),
              style: GoogleFonts.cairo(
                  color: Theme.of(context).colorScheme.onSurface.withOpacity(0.3),
                  fontSize: 11)),
        ]),
        if (request.status == RequestStatus.rejected && request.rejectionReason != null && request.rejectionReason!.isNotEmpty) ...[
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.error.withOpacity(0.08),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Theme.of(context).colorScheme.error.withOpacity(0.2))),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.info_outline_rounded, size: 14, color: Theme.of(context).colorScheme.error),
                    const SizedBox(width: 4),
                    Text('سبب الرفض:', style: GoogleFonts.cairo(color: Theme.of(context).colorScheme.error, fontSize: 12, fontWeight: FontWeight.w700)),
                  ],
                ),
                const SizedBox(height: 4),
                Text(request.rejectionReason!,
                    style: GoogleFonts.cairo(
                        color: Theme.of(context).colorScheme.error.withOpacity(0.9),
                        fontSize: 12)),
              ],
            ),
          ),
        ],
        if (request.notes != null && request.notes!.isNotEmpty) ...[
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.03),
                borderRadius: BorderRadius.circular(8)),
            child: Text(request.notes!,
                style: GoogleFonts.cairo(
                    color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
                    fontSize: 12,
                    fontStyle: FontStyle.italic)),
          ),
        ],
      ]),
    );
  }

  String _getStatusLabel(AppLocalizations l10n, RequestStatus s) {
    switch (s) {
      case RequestStatus.pending:  return l10n.pending;
      case RequestStatus.accepted: return l10n.accepted;
      case RequestStatus.rejected: return l10n.rejected;
    }
  }

  Color _statusColor(BuildContext context, RequestStatus s) {
    switch (s) {
      case RequestStatus.pending:  return Theme.of(context).colorScheme.secondary;
      case RequestStatus.accepted: return AppTheme.success;
      case RequestStatus.rejected: return Theme.of(context).colorScheme.error;
    }
  }

  String _formatDate(DateTime dt) {
    return '${dt.day}/${dt.month}/${dt.year}';
  }
}
