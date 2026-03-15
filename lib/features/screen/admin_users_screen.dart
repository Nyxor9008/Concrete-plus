// ============================================================
// admin_users_screen.dart
// Reference:
//   - Firestore realtime: https://firebase.flutter.dev/docs/firestore/usage
// ============================================================

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/utils/app_theme.dart';
import '../../data/models/app_user.dart';
import '../../data/services/auth_service.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  String search = '';

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppTheme.surface,
        appBar: AppBar(
          title: const Text('إدارة المستخدمين'),
          actions: [
            IconButton(
              icon: Icon(Icons.logout_rounded),
              onPressed: () async {
                await AuthService().signOut();
                if (context.mounted) {
                  Navigator.pushNamedAndRemoveUntil(
                      context, '/login', (route) => false);
                }
              },
              tooltip: 'تسجيل الخروج',
            )
          ],
          backgroundColor: Colors.white,
          bottom: TabBar(
            controller: _tabCtrl,
            labelStyle: GoogleFonts.cairo(fontWeight: FontWeight.w700),
            unselectedLabelStyle: GoogleFonts.cairo(),
            indicatorColor: AppTheme.primary,
            labelColor: AppTheme.primary,
            unselectedLabelColor: AppTheme.textSecondary,
            tabs: [
              // تبويب الطلبات المعلقة مع badge
              Tab(
                child: StreamBuilder<List<AppUser>>(
                  stream: AuthService().pendingSuppliersStream(),
                  builder: (context, snapshot) {
                    final count = snapshot.data?.length ?? 0;
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('طلبات الموردين'),
                        if (count > 0) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.red,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '$count',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ],
                    );
                  },
                ),
              ),
              const Tab(text: 'جميع المستخدمين'),
            ],
          ),
        ),
        body: TabBarView(
          controller: _tabCtrl,
          children: [
            _PendingSuppliersTab(),
            _AllUsersTab(),
          ],
        ),
      ),
    );
  }
}

// ── تبويب 1: طلبات الموردين المعلقة ──────────────────────────
class _PendingSuppliersTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<AppUser>>(
      stream: AuthService().pendingSuppliersStream(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final pending = snapshot.data ?? [];

        if (pending.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('✅', style: TextStyle(fontSize: 56)),
                const SizedBox(height: 16),
                Text('لا توجد طلبات معلقة',
                    style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 8),
                Text('جميع طلبات الموردين تمت معالجتها',
                    style: Theme.of(context).textTheme.bodyMedium),
              ],
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: pending.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (_, i) => _PendingSupplierCard(user: pending[i]),
        );
      },
    );
  }
}

// ── بطاقة مورد معلق ──────────────────────────────────────────
class _PendingSupplierCard extends StatelessWidget {
  final AppUser user;
  const _PendingSupplierCard({required this.user});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.amber.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.amber.withOpacity(0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── معلومات المورد ─────────────────────────────────
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppTheme.supplierColor.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    user.fullName.isNotEmpty ? user.fullName[0] : '?',
                    style: GoogleFonts.cairo(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.supplierColor),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(user.fullName,
                        style: GoogleFonts.cairo(
                            fontSize: 15, fontWeight: FontWeight.w700)),
                    Text(user.email,
                        style: GoogleFonts.cairo(
                            fontSize: 13, color: AppTheme.textSecondary)),
                    if (user.phoneNumber != null)
                      Text(user.phoneNumber!,
                          style: GoogleFonts.cairo(
                              fontSize: 13, color: AppTheme.textSecondary)),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.amber.shade300),
                ),
                child: Text('⏳ معلق',
                    style: GoogleFonts.cairo(
                        fontSize: 12,
                        color: Colors.amber.shade900,
                        fontWeight: FontWeight.w600)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'تاريخ التسجيل: ${_formatDate(user.createdAt)}',
            style:
                GoogleFonts.cairo(fontSize: 12, color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 14),
          const Divider(),
          const SizedBox(height: 10),

          // ── أزرار الموافقة والرفض ───────────────────────────
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () =>
                      _updateStatus(context, user.uid, SupplierStatus.active),
                  icon: const Icon(Icons.check_circle_outline, size: 18),
                  label: Text('موافقة',
                      style: GoogleFonts.cairo(fontWeight: FontWeight.w700)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.success,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _confirmReject(context, user),
                  icon: const Icon(Icons.cancel_outlined, size: 18),
                  label: Text('رفض',
                      style: GoogleFonts.cairo(fontWeight: FontWeight.w700)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.error,
                    side: const BorderSide(color: AppTheme.error),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _updateStatus(
      BuildContext context, String uid, SupplierStatus status) async {
    await AuthService().updateSupplierStatus(uid, status);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            status == SupplierStatus.active
                ? '✅ تم تفعيل حساب المورد بنجاح'
                : '❌ تم رفض طلب المورد',
            style: GoogleFonts.cairo(),
          ),
          backgroundColor: status == SupplierStatus.active
              ? AppTheme.success
              : AppTheme.error,
        ),
      );
    }
  }

  void _confirmReject(BuildContext context, AppUser user) {
    showDialog(
      context: context,
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text('تأكيد الرفض',
              style: GoogleFonts.cairo(fontWeight: FontWeight.w700)),
          content: Text(
            'هل أنت متأكد من رفض طلب ${user.fullName}؟',
            style: GoogleFonts.cairo(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('إلغاء', style: GoogleFonts.cairo()),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                _updateStatus(context, user.uid, SupplierStatus.rejected);
              },
              style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.error, elevation: 0),
              child: Text('رفض', style: GoogleFonts.cairo()),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) => '${date.day}/${date.month}/${date.year}';
}

// ── تبويب 2: جميع المستخدمين ─────────────────────────────────
class _AllUsersTab extends StatefulWidget {
  @override
  State<_AllUsersTab> createState() => _AllUsersTabState();
}

class _AllUsersTabState extends State<_AllUsersTab> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Search
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            textDirection: TextDirection.rtl,
            onChanged: (v) => setState(() => _search = v),
            decoration: InputDecoration(
              hintText: 'ابحث بالاسم أو البريد...',
              hintStyle: GoogleFonts.cairo(),
              prefixIcon: const Icon(Icons.search_rounded),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppTheme.divider),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppTheme.divider),
              ),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            ),
          ),
        ),

        // List
        Expanded(
          child: StreamBuilder<List<AppUser>>(
            stream: AuthService().allUsers(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              var users = snapshot.data ?? [];

              if (_search.isNotEmpty) {
                users = users
                    .where((u) =>
                        u.fullName.contains(_search) ||
                        u.email.contains(_search))
                    .toList();
              }

              if (users.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.people_outline,
                          size: 56, color: AppTheme.textSecondary),
                      const SizedBox(height: 12),
                      Text('لا توجد نتائج',
                          style: Theme.of(context).textTheme.titleLarge),
                    ],
                  ),
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                itemCount: users.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (_, i) => _UserCard(user: users[i]),
              );
            },
          ),
        ),
      ],
    );
  }
}

// ── بطاقة مستخدم ─────────────────────────────────────────────
class _UserCard extends StatelessWidget {
  final AppUser user;
  const _UserCard({required this.user});

  @override
  Widget build(BuildContext context) {
    final roleColor = AppTheme.roleColor(user.role.name);
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.divider),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: roleColor.withOpacity(0.12),
          radius: 24,
          child: Text(
            user.fullName.isNotEmpty ? user.fullName[0] : '?',
            style: GoogleFonts.cairo(
                fontSize: 18, fontWeight: FontWeight.w700, color: roleColor),
          ),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(user.fullName,
                  style: GoogleFonts.cairo(
                      fontWeight: FontWeight.w700, fontSize: 15)),
            ),
            // حالة الحساب
            _StatusBadge(user: user),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(user.email,
                style: GoogleFonts.cairo(
                    fontSize: 13, color: AppTheme.textSecondary)),
            const SizedBox(height: 4),
            // الدور
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: roleColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${user.role.icon} ${user.role.label}',
                style: GoogleFonts.cairo(
                    fontSize: 12,
                    color: roleColor,
                    fontWeight: FontWeight.w600),
              ),
            ),
            // حالة المورد
            if (user.isSupplier && user.supplierStatus != null) ...[
              const SizedBox(height: 4),
              Text(
                '${user.supplierStatus!.icon} ${user.supplierStatus!.label}',
                style: GoogleFonts.cairo(
                    fontSize: 12, color: AppTheme.textSecondary),
              ),
            ],
          ],
        ),
        trailing: PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert_rounded,
              color: AppTheme.textSecondary),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          itemBuilder: (_) => [
            if (user.isSupplier) ...[
              if (user.supplierStatus != SupplierStatus.active)
                const PopupMenuItem(value: 'approve', child: Text('✅ تفعيل')),
              if (user.supplierStatus != SupplierStatus.suspended)
                const PopupMenuItem(value: 'suspend', child: Text('🚫 إيقاف')),
              if (user.supplierStatus != SupplierStatus.rejected)
                const PopupMenuItem(value: 'reject', child: Text('❌ رفض')),
            ],
          ],
          onSelected: (action) => _handleAction(context, action),
        ),
      ),
    );
  }

  void _handleAction(BuildContext context, String action) async {
    final service = AuthService();
    switch (action) {
      case 'approve':
        await service.updateSupplierStatus(user.uid, SupplierStatus.active);
        break;
      case 'suspend':
        await service.updateSupplierStatus(user.uid, SupplierStatus.suspended);
        break;
      case 'reject':
        await service.updateSupplierStatus(user.uid, SupplierStatus.rejected);
        break;
    }
  }
}

// ── Status Badge ──────────────────────────────────────────────
class _StatusBadge extends StatelessWidget {
  final AppUser user;
  const _StatusBadge({required this.user});

  @override
  Widget build(BuildContext context) {
    Color color;
    String label;

    if (user.isSupplier && user.supplierStatus != null) {
      switch (user.supplierStatus!) {
        case SupplierStatus.pending:
          color = Colors.amber;
          label = 'معلق';
          break;
        case SupplierStatus.active:
          color = AppTheme.success;
          label = 'نشط';
          break;
        case SupplierStatus.rejected:
          color = AppTheme.error;
          label = 'مرفوض';
          break;
        case SupplierStatus.suspended:
          color = Colors.grey;
          label = 'موقوف';
          break;
      }
    } else {
      color = user.isActive ? AppTheme.success : AppTheme.error;
      label = user.isActive ? 'نشط' : 'موقوف';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: GoogleFonts.cairo(
            fontSize: 11, color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}
