import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import '../../data/models/service_request.dart';
import '../../data/services/request_service.dart';
import '../../core/utils/app_theme.dart';
import '../../data/models/app_user.dart';
import '../../data/models/supplier_review.dart';
import '../../data/services/auth_service.dart';
import 'package:provider/provider.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import '../../providers/locale_provider.dart';
import '../../providers/theme_provider.dart';
import '../../providers/auth_provider.dart';
import '../projectes/projects_screen.dart';

// ─────────────────────────────────────────────────────────────
// خط عربي عصري قريب من خط iOS (Noto Kufi Arabic)
// ─────────────────────────────────────────────────────────────
TextStyle _ios({
  double size = 14,
  FontWeight weight = FontWeight.w400,
  Color? color,
  double? letterSpacing,
  double? height,
}) =>
    GoogleFonts.notoKufiArabic(
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: letterSpacing,
      height: height,
    );

// ─────────────────────────────────────────────────────────────
// ألوان مركزية
// ─────────────────────────────────────────────────────────────
class _C {
  static Color bg(BuildContext c) => Theme.of(c).scaffoldBackgroundColor;
  static Color surf(BuildContext c) => Theme.of(c).cardColor;
  static Color txt(BuildContext c) =>
      Theme.of(c).textTheme.bodyLarge?.color ??
      (Theme.of(c).brightness == Brightness.dark ? Colors.white : Colors.black);
  static Color dim(BuildContext c) =>
      (Theme.of(c).textTheme.bodyMedium?.color ?? Colors.grey)
          .withValues(alpha: 0.55);
  static const Color gold = AppTheme.accent;
  static Color err(BuildContext c) => AppTheme.error;
  static Color card(BuildContext c) => Theme.of(c).brightness == Brightness.dark
      ? const Color(0xFF112235)
      : Colors.white;
  static Color border(BuildContext c) =>
      Theme.of(c).brightness == Brightness.dark
          ? const Color(0xFF2A2D34)
          : Colors.grey.withValues(alpha: 0.2);
}

// ─────────────────────────────────────────────────────────────
// الشاشة الرئيسية
// ─────────────────────────────────────────────────────────────
class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});
  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  int _idx = 0;
  DateTime? _lastPressed;
  final Set<int> _visited = {0};

  void _go(int i) {
    if (i == _idx) return;
    HapticFeedback.selectionClick();
    setState(() {
      _visited.add(i);
      _idx = i;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final locale = Provider.of<LocaleProvider>(context).locale;
    final isRtl = locale.languageCode == 'ar';
    final navItems = [
      _NavItem(Icons.dashboard_rounded, l10n.home),
      _NavItem(Icons.storefront_rounded, l10n.suppliers),
      _NavItem(Icons.people_alt_rounded, l10n.clients),
      _NavItem(Icons.receipt_long_rounded, l10n.orders),
      _NavItem(Icons.folder_shared_rounded, l10n.projects),
      _NavItem(Icons.settings_rounded, l10n.settings),
    ];

    return Directionality(
        textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
        child: PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) return;
            if (_idx != 0) {
              setState(() => _idx = 0);
              return;
            }
            final now = DateTime.now();
            if (_lastPressed == null ||
                now.difference(_lastPressed!) > const Duration(seconds: 2)) {
              _lastPressed = now;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                    content: Text(l10n.exit, style: _ios()),
                    duration: const Duration(seconds: 2)),
              );
              return;
            }
            SystemNavigator.pop();
          },
          child: Scaffold(
            extendBody: true,
            backgroundColor: _C.bg(context),
            appBar: _buildMainAppBar(context),
            body: IndexedStack(
              index: _idx,
              children: List.generate(6, (i) {
                if (!_visited.contains(i)) return const SizedBox.shrink();
                return switch (i) {
                  0 => _DashboardView(onNavigate: _go, key: const ValueKey(0)),
                  1 => _SuppliersManagementView(key: const ValueKey(1)),
                  2 => _UsersManagementView(key: const ValueKey(2)),
                  3 => _OrdersManagementView(key: const ValueKey(3)),
                  4 => const ProjectsView(showAll: true, key: ValueKey(4)),
                  5 => _SettingsView(key: const ValueKey(5)),
                  _ => const SizedBox.shrink(),
                };
              }),
            ),
            bottomNavigationBar:
                _BottomNav(items: navItems, current: _idx, onTap: _go),
          ),
        ));
  }

  PreferredSizeWidget _buildMainAppBar(BuildContext context) {
    return AppBar(
      automaticallyImplyLeading: false,
      toolbarHeight: 64,
      backgroundColor: _C.card(context).withValues(alpha: 0.95),
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0.5,
      shadowColor: _C.gold.withValues(alpha: 0.15),
      centerTitle: true,
      title: _BrandText(),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(20)),
      ),
      flexibleSpace: Container(
        decoration: BoxDecoration(
          borderRadius:
              const BorderRadius.vertical(bottom: Radius.circular(20)),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              _C.card(context),
              _C.card(context).withValues(alpha: 0.95),
            ],
          ),
        ),
      ),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(
          height: 0.5,
          margin: const EdgeInsets.symmetric(horizontal: 40),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(1),
            gradient: LinearGradient(
              colors: [
                Colors.transparent,
                _C.gold.withValues(alpha: 0.5),
                Colors.transparent,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final String label;
  const _NavItem(this.icon, this.label);
}

// ─────────────────────────────────────────────────────────────
// شريط التنقل السفلي
// ─────────────────────────────────────────────────────────────
class _BottomNav extends StatelessWidget {
  final List<_NavItem> items;
  final int current;
  final void Function(int) onTap;
  const _BottomNav(
      {required this.items, required this.current, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF0D1B2A) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.08),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            child: Row(
              children: List.generate(items.length, (i) {
                final active = i == current;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => onTap(i),
                    behavior: HitTestBehavior.opaque,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: active ? 1.0 : 0.0),
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOutCubic,
                      builder: (context, value, _) {
                        final iconColor = Color.lerp(
                          isDark
                              ? Colors.grey.shade400
                              : Colors.grey.shade600,
                          _C.gold,
                          value,
                        )!;
                        final textColor = Color.lerp(
                          isDark
                              ? Colors.grey.shade500
                              : Colors.grey.shade600,
                          _C.gold,
                          value,
                        )!;
                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // ── Icon ──
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 250),
                              padding: EdgeInsets.symmetric(
                                horizontal: active ? 12 : 6,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: active
                                    ? _C.gold.withValues(alpha: 0.12)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Icon(
                                items[i].icon,
                                color: iconColor,
                                size: lerpDouble(24, 28, value) ?? 26,
                              ),
                            ),
                            const SizedBox(height: 3),
                            // ── Label ──
                            Text(
                              items[i].label,
                              style: _ios(
                                size: active ? 11 : 10,
                                weight: active
                                    ? FontWeight.w800
                                    : FontWeight.w500,
                                color: textColor,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            // ── Active dot ──
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.easeOutCubic,
                              margin: const EdgeInsets.only(top: 4),
                              width: active ? 5 : 0,
                              height: active ? 5 : 0,
                              decoration: BoxDecoration(
                                color: _C.gold,
                                shape: BoxShape.circle,
                                boxShadow: active
                                    ? [
                                        BoxShadow(
                                          color:
                                              _C.gold.withValues(alpha: 0.5),
                                          blurRadius: 6,
                                        )
                                      ]
                                    : [],
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// مكوّنات مشتركة
// ─────────────────────────────────────────────────────────────

/// شريط بحث — حواف دائرية كاملة، نحيف، يعمل صح
Widget _searchBar(
    BuildContext context, String hint, ValueChanged<String> onChanged) {
  return Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20),
    child: TextField(
      onChanged: onChanged,
      style: _ios(size: 13, color: _C.txt(context)),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: _ios(size: 13, color: Colors.grey),
        prefixIcon:
            const Icon(Icons.search_rounded, color: Colors.grey, size: 18),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        filled: true,
        fillColor: _C.surf(context).withValues(alpha: 0.8),
        isDense: true,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(100),
          borderSide:
              BorderSide(color: _C.gold.withValues(alpha: 0.35), width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(100),
          borderSide:
              BorderSide(color: _C.gold.withValues(alpha: 0.35), width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(100),
          borderSide:
              BorderSide(color: _C.gold.withValues(alpha: 0.7), width: 1.5),
        ),
      ),
    ),
  );
}

/// شرائح التصفية
Widget _chips(BuildContext context, List<String> labels, int sel,
    ValueChanged<int> onSel) {
  return SizedBox(
    height: 36,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      itemCount: labels.length,
      separatorBuilder: (_, __) => const SizedBox(width: 8),
      itemBuilder: (ctx, i) {
        final active = i == sel;
        return GestureDetector(
          onTap: () => onSel(i),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 18),
            decoration: BoxDecoration(
              color: active ? _C.gold : _C.card(ctx),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: active ? _C.gold : _C.border(ctx)),
            ),
            child: Center(
              child: Text(labels[i],
                  style: _ios(
                      size: 12,
                      weight: FontWeight.w600,
                      color: active ? Colors.black87 : Colors.grey)),
            ),
          ),
        );
      },
    ),
  );
}

/// حالة فارغة
Widget _empty(BuildContext ctx, IconData icon, String msg) => Center(
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(icon, size: 52, color: Colors.grey.withValues(alpha: 0.4)),
        const SizedBox(height: 12),
        Text(msg,
            style: _ios(size: 14, color: Colors.grey.withValues(alpha: 0.6))),
      ]),
    );

/// بطاقة إحصائية
Widget _statCard(BuildContext ctx, String label, String value, IconData icon,
        Color color,
        {String? subtitle}) =>
    Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _C.card(ctx),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.25)),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.06),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, color: color, size: 18),
            ),
            // نبضة حيّة للنشط
            if (color == Colors.green)
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(color: color.withOpacity(0.5), blurRadius: 4)
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Text(value,
            style: _ios(size: 28, weight: FontWeight.w800, color: _C.txt(ctx))),
        const SizedBox(height: 2),
        Text(label,
            style: _ios(size: 12, weight: FontWeight.w700, color: color),
            maxLines: 1,
            overflow: TextOverflow.ellipsis),
        if (subtitle != null) ...[
          const SizedBox(height: 2),
          Text(subtitle,
              style: _ios(size: 10, color: Colors.grey),
              maxLines: 1,
              overflow: TextOverflow.ellipsis),
        ],
      ]),
    );

// ─────────────────────────────────────────────────────────────
// 1. لوحة التحكم
// ─────────────────────────────────────────────────────────────
class _DashboardView extends StatelessWidget {
  final void Function(int) onNavigate;
  const _DashboardView({required this.onNavigate, super.key});

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        // ── عنوان لوحة التحكم ──
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 6),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        _C.gold.withValues(alpha: 0.2),
                        _C.gold.withValues(alpha: 0.08),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _C.gold.withValues(alpha: 0.2)),
                  ),
                  child: const Icon(Icons.dashboard_rounded,
                      color: _C.gold, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(AppLocalizations.of(context)!.adminDashboard,
                          style: _ios(
                              size: 22,
                              weight: FontWeight.w800,
                              color: _C.txt(context))),
                      Text(AppLocalizations.of(context)!.welcomeDashboard,
                          style: _ios(size: 12, color: Colors.grey)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 140),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              // ── إحصائيات حقيقية من Firestore ──────────────
              StreamBuilder<List<AppUser>>(
                stream: AuthService().allUsers(),
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const SizedBox(
                        height: 80,
                        child: Center(
                            child: CircularProgressIndicator(color: _C.gold)));
                  }
                  final all = snap.data ?? [];
                  final now = DateTime.now();

                  // ─ المستخدمون العاديون (role == client)
                  final clients =
                      all.where((u) => u.role == UserRole.client).toList();
                  // نشط = متصل بالإنترنت (آخر نشاط خلال 5 دقائق)
                  final onlineClients = clients
                      .where((u) =>
                          u.lastActiveAt != null &&
                          now.difference(u.lastActiveAt!).inMinutes < 5)
                      .length;
                  final offlineClients = clients.length - onlineClients;

                  // ─ الموردون (role == supplier)
                  final suppliers =
                      all.where((u) => u.role == UserRole.supplier).toList();
                  // نشط = متصل بالإنترنت (آخر نشاط خلال 5 دقائق)
                  final onlineSuppliers = suppliers
                      .where((u) =>
                          u.lastActiveAt != null &&
                          now.difference(u.lastActiveAt!).inMinutes < 5)
                      .length;
                  final offlineSuppliers = suppliers.length - onlineSuppliers;

                  // ─ إجماليات
                  final totalClients = clients.length;
                  final totalSuppliers = suppliers.length;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ─── المستخدمون ───────────────────────
                      Row(children: [
                        const Icon(Icons.people_alt_rounded,
                            size: 14, color: Colors.grey),
                        const SizedBox(width: 6),
                        Text(AppLocalizations.of(context)!.clients,
                            style: _ios(size: 12, color: Colors.grey)),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: _C.gold.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: _C.gold.withOpacity(0.3)),
                          ),
                          child: Text(
                              AppLocalizations.of(context)!
                                  .totalLabel(totalClients.toString()),
                              style: _ios(
                                  size: 11,
                                  weight: FontWeight.w700,
                                  color: _C.gold)),
                        ),
                      ]),
                      const SizedBox(height: 10),
                      Row(children: [
                        Expanded(
                            child: _statCard(
                                context,
                                AppLocalizations.of(context)!.active,
                                onlineClients.toString(),
                                Icons.wifi_rounded,
                                Colors.green,
                                subtitle:
                                    AppLocalizations.of(context)!.onlineNow)),
                        const SizedBox(width: 10),
                        Expanded(
                            child: _statCard(
                                context,
                                AppLocalizations.of(context)!.inactive,
                                offlineClients.toString(),
                                Icons.wifi_off_rounded,
                                Colors.grey,
                                subtitle:
                                    AppLocalizations.of(context)!.offlineNow)),
                      ]),
                      const SizedBox(height: 18),

                      // ─── الموردون ───────────────────────
                      Row(children: [
                        const Icon(Icons.storefront_rounded,
                            size: 14, color: Colors.grey),
                        const SizedBox(width: 6),
                        Text(AppLocalizations.of(context)!.suppliers,
                            style: _ios(size: 12, color: Colors.grey)),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: _C.gold.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: _C.gold.withOpacity(0.3)),
                          ),
                          child: Text(
                              AppLocalizations.of(context)!
                                  .totalLabel(totalSuppliers.toString()),
                              style: _ios(
                                  size: 11,
                                  weight: FontWeight.w700,
                                  color: _C.gold)),
                        ),
                      ]),
                      const SizedBox(height: 10),
                      Row(children: [
                        Expanded(
                            child: _statCard(
                                context,
                                AppLocalizations.of(context)!.active,
                                onlineSuppliers.toString(),
                                Icons.wifi_rounded,
                                Colors.green,
                                subtitle:
                                    AppLocalizations.of(context)!.onlineNow)),
                        const SizedBox(width: 10),
                        Expanded(
                            child: _statCard(
                                context,
                                AppLocalizations.of(context)!.inactive,
                                offlineSuppliers.toString(),
                                Icons.wifi_off_rounded,
                                Colors.grey,
                                subtitle:
                                    AppLocalizations.of(context)!.offlineNow)),
                      ]),
                    ],
                  );
                },
              ),

              // ─── إحصائيات حالة الموردين ───────────────────
              const SizedBox(height: 18),
              Row(children: [
                const Icon(Icons.assignment_ind_rounded,
                    size: 14, color: Colors.grey),
                const SizedBox(width: 6),
                Text(AppLocalizations.of(context)!.supplierStatuses,
                    style: _ios(size: 12, color: Colors.grey)),
              ]),
              const SizedBox(height: 10),
              StreamBuilder<List<AppUser>>(
                stream: AuthService().allUsers(),
                builder: (context, snap) {
                  final all = snap.data ?? [];
                  final suppliers =
                      all.where((u) => u.role == UserRole.supplier).toList();
                  final pending = suppliers
                      .where((u) => u.supplierStatus == SupplierStatus.pending)
                      .length;
                  final active = suppliers
                      .where((u) => u.supplierStatus == SupplierStatus.active)
                      .length;
                  final rejected = suppliers
                      .where((u) => u.supplierStatus == SupplierStatus.rejected)
                      .length;
                  final suspended = suppliers
                      .where(
                          (u) => u.supplierStatus == SupplierStatus.suspended)
                      .length;
                  return Row(children: [
                    Expanded(
                        child: _statCard(
                            context,
                            AppLocalizations.of(context)!.pendingStatus,
                            pending.toString(),
                            Icons.hourglass_top_rounded,
                            Colors.orange,
                            subtitle:
                                AppLocalizations.of(context)!.joinRequests)),
                    const SizedBox(width: 8),
                    Expanded(
                        child: _statCard(
                            context,
                            AppLocalizations.of(context)!.approvedStatus,
                            active.toString(),
                            Icons.verified_rounded,
                            Colors.green,
                            subtitle: AppLocalizations.of(context)!
                                .activeSupplierSub)),
                    const SizedBox(width: 8),
                    Expanded(
                        child: _statCard(
                            context,
                            AppLocalizations.of(context)!.rejectedStatus,
                            rejected.toString(),
                            Icons.cancel_rounded,
                            Colors.red,
                            subtitle:
                                AppLocalizations.of(context)!.rejectedRequest)),
                    const SizedBox(width: 8),
                    Expanded(
                        child: _statCard(
                            context,
                            AppLocalizations.of(context)!.suspendedStatus,
                            suspended.toString(),
                            Icons.block_rounded,
                            Colors.grey,
                            subtitle: AppLocalizations.of(context)!
                                .suspendedAccount)),
                  ]);
                },
              ),

              // ─── متابعة التقييمات والشكاوى ───────────────
              const SizedBox(height: 22),
              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('supplier_reviews')
                    .orderBy('createdAt', descending: true)
                    .limit(20)
                    .snapshots(),
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const SizedBox(
                        height: 60,
                        child: Center(
                            child: CircularProgressIndicator(
                                color: _C.gold, strokeWidth: 2)));
                  }
                  final docs = snap.data?.docs ?? [];
                  if (docs.isEmpty) {
                    return Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: _C.card(context),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: _C.border(context)),
                      ),
                      child: Column(children: [
                        Icon(Icons.rate_review_outlined,
                            size: 32,
                            color: Colors.grey.withValues(alpha: 0.4)),
                        const SizedBox(height: 8),
                        Text(AppLocalizations.of(context)!.noReviewsYet,
                            style: _ios(
                                size: 12,
                                color: Colors.grey.withValues(alpha: 0.6))),
                      ]),
                    );
                  }

                  final allReviews = docs
                      .map((d) => SupplierReview.fromFirestore(d))
                      .toList();

                  // ── فصل التقييمات عن الشكاوى ──
                  final reviews =
                      allReviews.where((r) => r.overallScore >= 3).toList();
                  final complaints =
                      allReviews.where((r) => r.overallScore < 3).toList();

                  final l10n = AppLocalizations.of(context)!;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ════════ قسم التقييمات ════════
                      Row(children: [
                        const Icon(Icons.star_rounded,
                            size: 16, color: Colors.amber),
                        const SizedBox(width: 6),
                        Text(l10n.reviewsSection,
                            style: _ios(
                                size: 13,
                                weight: FontWeight.w700,
                                color: _C.txt(context))),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.amber.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text('${reviews.length}',
                              style: _ios(
                                  size: 11,
                                  weight: FontWeight.w700,
                                  color: Colors.amber.shade700)),
                        ),
                      ]),
                      const SizedBox(height: 10),
                      if (reviews.isEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: _C.card(context),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: _C.border(context)),
                          ),
                          child: Center(
                            child: Text(l10n.noReviewsYet,
                                style: _ios(size: 12, color: Colors.grey)),
                          ),
                        )
                      else
                        ...reviews.take(5).map((r) =>
                            _buildReviewCard(context, r, isComplaint: false)),

                      // ════════ قسم الشكاوى ════════
                      const SizedBox(height: 20),
                      Row(children: [
                        const Icon(Icons.warning_amber_rounded,
                            size: 16, color: Colors.red),
                        const SizedBox(width: 6),
                        Text(l10n.complaintsSection,
                            style: _ios(
                                size: 13,
                                weight: FontWeight.w700,
                                color: _C.txt(context))),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.red.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text('${complaints.length}',
                              style: _ios(
                                  size: 11,
                                  weight: FontWeight.w700,
                                  color: Colors.red)),
                        ),
                      ]),
                      const SizedBox(height: 10),
                      if (complaints.isEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: _C.card(context),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: _C.border(context)),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.check_circle_outline_rounded,
                                  size: 18,
                                  color: Colors.green.withValues(alpha: 0.6)),
                              const SizedBox(width: 8),
                              Text(l10n.noComplaintsYet,
                                  style: _ios(
                                      size: 12,
                                      color:
                                          Colors.green.withValues(alpha: 0.7))),
                            ],
                          ),
                        )
                      else
                        ...complaints.take(5).map((r) =>
                            _buildReviewCard(context, r, isComplaint: true)),
                    ],
                  );
                },
              ),

              // ════════ شكاوى المستخدمين (من نموذج الدعم) ════════
              const SizedBox(height: 20),
              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('complaints')
                    .orderBy('createdAt', descending: true)
                    .limit(10)
                    .snapshots(),
                builder: (context, snap) {
                  final l10n = AppLocalizations.of(context)!;
                  final docs = snap.data?.docs ?? [];
                  if (docs.isEmpty) return const SizedBox.shrink();

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        const Icon(Icons.feedback_outlined,
                            size: 16, color: Colors.orange),
                        const SizedBox(width: 6),
                        Text(l10n.userComplaints,
                            style: _ios(
                                size: 13,
                                weight: FontWeight.w700,
                                color: _C.txt(context))),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.orange.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text('${docs.length}',
                              style: _ios(
                                  size: 11,
                                  weight: FontWeight.w700,
                                  color: Colors.orange)),
                        ),
                      ]),
                      const SizedBox(height: 10),
                      ...docs.map((doc) {
                        final data = doc.data() as Map<String, dynamic>;
                        final userName =
                            data['userName'] as String? ?? l10n.unknownUser;
                        final userEmail =
                            data['userEmail'] as String? ?? '';
                        final message =
                            data['message'] as String? ?? '';
                        final status =
                            data['status'] as String? ?? 'new';

                        return Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: _C.card(context),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                                color: status == 'new'
                                    ? Colors.orange.withOpacity(0.3)
                                    : _C.border(context)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(children: [
                                Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: Colors.orange.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Icon(
                                      Icons.person_outline_rounded,
                                      size: 14,
                                      color: Colors.orange),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(userName,
                                          style: _ios(
                                              size: 12,
                                              weight: FontWeight.w700,
                                              color: _C.txt(context))),
                                      if (userEmail.isNotEmpty)
                                        Text(userEmail,
                                            style: _ios(
                                                size: 10,
                                                color: Colors.grey)),
                                    ],
                                  ),
                                ),
                                if (status == 'new')
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: Colors.orange.withOpacity(0.15),
                                      borderRadius:
                                          BorderRadius.circular(8),
                                    ),
                                    child: Text(l10n.newLabel,
                                        style: _ios(
                                            size: 9,
                                            weight: FontWeight.w700,
                                            color: Colors.orange)),
                                  ),
                              ]),
                              const SizedBox(height: 8),
                              Text(message,
                                  style: _ios(
                                      size: 12,
                                      color: _C.txt(context)
                                          .withOpacity(0.8)),
                                  maxLines: 4,
                                  overflow: TextOverflow.ellipsis),
                            ],
                          ),
                        );
                      }),
                    ],
                  );
                },
              ),

              const SizedBox(height: 22),
              Text(AppLocalizations.of(context)!.appManagement,
                  style: _ios(size: 12, color: Colors.grey)),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                    child: _actionCard(
                        context,
                        AppLocalizations.of(context)!.clients,
                        Icons.people_alt_rounded,
                        () => onNavigate(2))),
                const SizedBox(width: 10),
                Expanded(
                    child: _actionCard(
                        context,
                        AppLocalizations.of(context)!.suppliers,
                        Icons.storefront_rounded,
                        () => onNavigate(1))),
              ]),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                    child: _actionCard(
                        context,
                        AppLocalizations.of(context)!.orders,
                        Icons.receipt_long_rounded,
                        () => onNavigate(3))),
                const SizedBox(width: 10),
                Expanded(
                    child: _actionCard(
                        context,
                        AppLocalizations.of(context)!.settings,
                        Icons.settings_rounded,
                        () => onNavigate(5))),
              ]),
            ]),
          ),
        ),
      ],
    );
  }

  Widget _actionCard(
          BuildContext c, String title, IconData icon, VoidCallback onTap) =>
      Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            height: 88,
            decoration: BoxDecoration(
              color: _C.card(c),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _C.gold.withValues(alpha: 0.15)),
            ),
            child:
                Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(icon, color: _C.gold, size: 26),
              const SizedBox(height: 8),
              Text(title,
                  style: _ios(
                      size: 12, weight: FontWeight.w600, color: _C.txt(c))),
            ]),
          ),
        ),
      );

  // ── بطاقة تقييم / شكوى ──────────────────────────────────
  Widget _buildReviewCard(BuildContext context, SupplierReview r,
      {required bool isComplaint}) {
    final stars = r.overallScore;
    final starColor = isComplaint ? Colors.red : Colors.amber;
    final l10n = AppLocalizations.of(context)!;
    final displayUserName =
        r.userName.isNotEmpty ? r.userName : l10n.unknownUser;
    final displaySupplierName =
        r.supplierName.isNotEmpty ? r.supplierName : l10n.unknownSupplier;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _C.card(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: isComplaint
                ? Colors.red.withValues(alpha: 0.3)
                : _C.border(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: (isComplaint ? Colors.red : _C.gold)
                  .withValues(alpha: 0.1),
              child: Text(
                  displayUserName[0].toUpperCase(),
                  style: _ios(
                      size: 12,
                      weight: FontWeight.w700,
                      color: isComplaint ? Colors.red : _C.gold)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(displayUserName,
                      style: _ios(
                          size: 12,
                          weight: FontWeight.w600,
                          color: _C.txt(context)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  Row(children: [
                    Icon(Icons.storefront_rounded,
                        size: 10,
                        color: Colors.grey.withValues(alpha: 0.6)),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(displaySupplierName,
                          style: _ios(size: 10, color: Colors.grey),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                    ),
                  ]),
                ],
              ),
            ),
            // النجوم
            Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(5, (i) {
                return Icon(
                  i < stars.round()
                      ? Icons.star_rounded
                      : Icons.star_outline_rounded,
                  size: 14,
                  color: starColor,
                );
              }),
            ),
            const SizedBox(width: 4),
            Text(stars.toStringAsFixed(1),
                style: _ios(
                    size: 11,
                    weight: FontWeight.w700,
                    color: isComplaint ? Colors.red : Colors.amber.shade700)),
          ]),
          // التاريخ
          Padding(
            padding: const EdgeInsets.only(top: 4, right: 42, left: 42),
            child: Text(
              '${r.createdAt.day}/${r.createdAt.month}/${r.createdAt.year}',
              style: _ios(size: 9, color: Colors.grey),
            ),
          ),
          // التعليق
          if (r.comment != null && r.comment!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isComplaint
                    ? Colors.red.withValues(alpha: 0.05)
                    : _C.bg(context),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    isComplaint
                        ? Icons.warning_amber_rounded
                        : Icons.format_quote_rounded,
                    size: 14,
                    color: isComplaint ? Colors.red : Colors.grey,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(r.comment!,
                        style: _ios(size: 11, color: _C.txt(context)),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis),
                  ),
                ],
              ),
            ),
          ],
          // تحذير الشكوى
          if (isComplaint) ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.info_outline, size: 12, color: Colors.red),
                  const SizedBox(width: 4),
                  Text(l10n.complaintWarning,
                      style: _ios(
                          size: 10,
                          weight: FontWeight.w600,
                          color: Colors.red)),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// شعار ذهبي
class _BrandText extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerRight,
      child: ShaderMask(
        shaderCallback: (b) => const LinearGradient(
          colors: [
            Color(0xFFB8860B),
            Color(0xFFEDD57A),
            Color(0xFFD4AF37),
            Color(0xFFEDD57A),
            Color(0xFFB8860B)
          ],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ).createShader(b),
        child: Text(AppLocalizations.of(context)!.appName,
            style: _ios(
                size: 20,
                weight: FontWeight.w800,
                color: Colors.white,
                letterSpacing: 0.5)),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// 2. إدارة المستخدمين
// ─────────────────────────────────────────────────────────────
class _UserCard extends StatefulWidget {
  final AppUser user;
  const _UserCard({super.key, required this.user});
  @override
  State<_UserCard> createState() => _UserCardState();
}

class _UserCardState extends State<_UserCard> {
  late bool _isActive;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _isActive = widget.user.isActive;
  }

  @override
  void didUpdateWidget(_UserCard old) {
    super.didUpdateWidget(old);
    if (old.user.isActive != widget.user.isActive) {
      _isActive = widget.user.isActive;
    }
  }

  Future<void> _toggleActive() async {
    final newVal = !_isActive;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: _C.surf(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          newVal
              ? AppLocalizations.of(context)!.activateAccountAction
              : AppLocalizations.of(context)!.deactivateAccountAction,
          style:
              _ios(size: 17, weight: FontWeight.w700, color: _C.txt(context)),
        ),
        content: Text(
          newVal
              ? AppLocalizations.of(context)!
                  .activateAccountConfirm(widget.user.fullName)
              : AppLocalizations.of(context)!
                  .deactivateAccountConfirm(widget.user.fullName),
          style: _ios(size: 13, color: _C.dim(context)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(AppLocalizations.of(context)!.cancel,
                style: _ios(color: Colors.grey)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
                newVal
                    ? AppLocalizations.of(context)!.activate
                    : AppLocalizations.of(context)!.deactivate,
                style: _ios(
                    color: newVal ? Colors.green : Colors.red,
                    weight: FontWeight.w700)),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    setState(() => _loading = true);
    try {
      await AuthService().updateUserActiveStatus(widget.user.uid, newVal);
      setState(() => _isActive = newVal);
    } catch (_) {}
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final isOnline = widget.user.lastActiveAt != null &&
        DateTime.now().difference(widget.user.lastActiveAt!).inMinutes < 5;
    final c = isOnline ? Colors.green : Colors.grey;
    final accountColor = _isActive ? Colors.green : Colors.red;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _C.card(context),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
            color: !_isActive
                ? Colors.red.withValues(alpha: 0.25)
                : isOnline
                    ? Colors.green.withValues(alpha: 0.25)
                    : _C.border(context)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(children: [
        Row(children: [
          Stack(children: [
            CircleAvatar(
                radius: 26,
                backgroundColor: _isActive
                    ? _C.gold.withValues(alpha: 0.1)
                    : Colors.red.withValues(alpha: 0.08),
                child: Text(
                    widget.user.fullName.isNotEmpty
                        ? widget.user.fullName[0].toUpperCase()
                        : '؟',
                    style: _ios(
                        size: 20,
                        weight: FontWeight.w700,
                        color: _isActive ? _C.gold : Colors.red))),
            Positioned(
                bottom: 0,
                right: 0,
                child: Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                        color: c,
                        shape: BoxShape.circle,
                        border: Border.all(color: _C.card(context), width: 2.5),
                        boxShadow: isOnline
                            ? [
                                BoxShadow(
                                    color: Colors.green.withValues(alpha: 0.4),
                                    blurRadius: 4)
                              ]
                            : []))),
          ]),
          const SizedBox(width: 14),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(widget.user.fullName,
                    style: _ios(
                        size: 15,
                        weight: FontWeight.w700,
                        color: _C.txt(context)),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                const SizedBox(height: 3),
                Row(children: [
                  Icon(Icons.email_outlined,
                      size: 12, color: Colors.grey.withValues(alpha: 0.6)),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(widget.user.email,
                        style: _ios(size: 11, color: Colors.grey),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                  ),
                ]),
                if (widget.user.phoneNumber != null &&
                    widget.user.phoneNumber!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Row(children: [
                    Icon(Icons.phone_outlined,
                        size: 12, color: Colors.grey.withValues(alpha: 0.6)),
                    const SizedBox(width: 4),
                    Text(widget.user.phoneNumber!,
                        style: _ios(size: 11, color: Colors.grey)),
                  ]),
                ],
              ])),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
                color: c.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: c.withValues(alpha: 0.3))),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: c,
                    shape: BoxShape.circle,
                    boxShadow: isOnline
                        ? [
                            BoxShadow(
                                color: c.withValues(alpha: 0.5), blurRadius: 4)
                          ]
                        : [],
                  )),
              const SizedBox(width: 6),
              Text(
                  isOnline
                      ? AppLocalizations.of(context)!.online
                      : AppLocalizations.of(context)!.offline,
                  style: _ios(size: 11, weight: FontWeight.w600, color: c)),
            ]),
          ),
        ]),
        // ── زر تعطيل/تفعيل الحساب ──
        const SizedBox(height: 10),
        GestureDetector(
          onTap: _loading ? null : _toggleActive,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: accountColor.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: accountColor.withValues(alpha: 0.25)),
            ),
            child: _loading
                ? const SizedBox(
                    height: 16,
                    child: Center(
                        child: SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: _C.gold))))
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        _isActive
                            ? Icons.block_rounded
                            : Icons.check_circle_outline_rounded,
                        size: 15,
                        color: accountColor,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _isActive
                            ? AppLocalizations.of(context)!
                                .deactivateAccountAction
                            : AppLocalizations.of(context)!
                                .activateAccountAction,
                        style: _ios(
                            size: 12,
                            weight: FontWeight.w600,
                            color: accountColor),
                      ),
                    ],
                  ),
          ),
        ),
      ]),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// 3. إدارة الموردين
// ─────────────────────────────────────────────────────────────
class _SupplierCard extends StatelessWidget {
  final AppUser user;
  const _SupplierCard({required this.user});
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isOnline = user.lastActiveAt != null &&
        DateTime.now().difference(user.lastActiveAt!).inMinutes < 5;
    final onlineColor = isOnline ? Colors.green : Colors.grey;

    final (Color sc, String sl) = switch (user.supplierStatus) {
      SupplierStatus.pending => (Colors.orange, l10n.pending),
      SupplierStatus.rejected => (Colors.red, l10n.rejected),
      SupplierStatus.suspended => (Colors.grey, l10n.inactive),
      SupplierStatus.active =>
        isOnline ? (Colors.green, l10n.active) : (Colors.grey, l10n.inactive),
      null => (Colors.grey, l10n.undetermined),
    };

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _C.card(context),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
            color: user.supplierStatus == SupplierStatus.pending
                ? Colors.orange.withValues(alpha: 0.3)
                : _C.border(context)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // ── الصف العلوي: الصورة + الاسم + الحالة ──
        Row(children: [
          Stack(children: [
            CircleAvatar(
                radius: 26,
                backgroundColor: _C.gold.withValues(alpha: 0.1),
                child: Text(
                    user.fullName.isNotEmpty
                        ? user.fullName[0].toUpperCase()
                        : '؟',
                    style: _ios(
                        size: 20, weight: FontWeight.w700, color: _C.gold))),
            Positioned(
                bottom: 0,
                right: 0,
                child: Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                        color: onlineColor,
                        shape: BoxShape.circle,
                        border: Border.all(color: _C.card(context), width: 2.5),
                        boxShadow: isOnline
                            ? [
                                BoxShadow(
                                    color: Colors.green.withValues(alpha: 0.4),
                                    blurRadius: 4)
                              ]
                            : []))),
          ]),
          const SizedBox(width: 14),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(user.fullName,
                    style: _ios(
                        size: 15,
                        weight: FontWeight.w700,
                        color: _C.txt(context)),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                const SizedBox(height: 3),
                Row(children: [
                  Icon(Icons.email_outlined,
                      size: 12, color: Colors.grey.withValues(alpha: 0.6)),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(user.email,
                        style: _ios(size: 11, color: Colors.grey),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                  ),
                ]),
              ])),
          // حالة الحساب
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
                color: sc.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: sc.withValues(alpha: 0.3))),
            child: Text(sl,
                style: _ios(size: 11, weight: FontWeight.w700, color: sc)),
          ),
        ]),
        // ── معلومات إضافية ──
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Row(children: [
            if (user.phoneNumber != null && user.phoneNumber!.isNotEmpty) ...[
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                    color: Colors.blue.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(20)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.phone_outlined,
                      size: 11, color: Colors.blue.withValues(alpha: 0.7)),
                  const SizedBox(width: 4),
                  Text(user.phoneNumber!,
                      style: _ios(
                          size: 10, color: Colors.blue.withValues(alpha: 0.8))),
                ]),
              ),
            ],
          ]),
        ),
        // ── أزرار الموافقة/الرفض ──
        if (user.supplierStatus == SupplierStatus.pending) ...[
          const SizedBox(height: 14),
          Row(children: [
            Expanded(
                child: _Btn(
                    AppLocalizations.of(context)!.approve,
                    Icons.check_rounded,
                    Colors.green,
                    () => AuthService().updateSupplierStatus(
                        user.uid, SupplierStatus.active))),
            const SizedBox(width: 10),
            Expanded(
                child: _Btn(
                    AppLocalizations.of(context)!.reject,
                    Icons.close_rounded,
                    Colors.red,
                    () => AuthService().updateSupplierStatus(
                        user.uid, SupplierStatus.rejected))),
          ]),
        ],
      ]),
    );
  }
}

class _Btn extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _Btn(this.label, this.icon, this.color, this.onTap);
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: color.withValues(alpha: 0.35))),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, color: color, size: 14),
            const SizedBox(width: 5),
            Text(label,
                style: _ios(size: 12, weight: FontWeight.w600, color: color)),
          ]),
        ),
      );
}

// ─────────────────────────────────────────────────────────────
// 4. سجل الطلبات
// ─────────────────────────────────────────────────────────────
class _OrderCard extends StatelessWidget {
  final ServiceRequest request;
  const _OrderCard({required this.request});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final (Color sc, String sl) = switch (request.status) {
      RequestStatus.pending => (Colors.orange, l10n.pending),
      RequestStatus.accepted => (Colors.green, l10n.accepted),
      RequestStatus.rejected => (Colors.red, l10n.rejected),
    };
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: _C.card(context),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _C.border(context))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // صف العنوان
          Row(children: [
            Expanded(
                child: Text(l10n.orderFrom(request.clientName),
                    style: _ios(
                        size: 13,
                        weight: FontWeight.w700,
                        color: _C.txt(context)),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis)),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
              decoration: BoxDecoration(
                  color: sc.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: sc.withValues(alpha: 0.35))),
              child: Text(sl,
                  style: _ios(size: 10, weight: FontWeight.w600, color: sc)),
            ),
          ]),
          const SizedBox(height: 3),
          Text(l10n.supplierLabel(request.supplierName),
              style: _ios(size: 11, color: Colors.grey),
              maxLines: 1,
              overflow: TextOverflow.ellipsis),
          Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Divider(
                  color: Colors.white.withValues(alpha: 0.05), height: 1)),
          Row(children: [
            Icon(Icons.location_on_rounded, color: _C.gold, size: 13),
            const SizedBox(width: 5),
            Expanded(
                child: Text(request.location.address,
                    style: _ios(
                        size: 11,
                        color: _C.txt(context).withValues(alpha: 0.7)),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis)),
          ]),
          if (request.concreteVolume != null) ...[
            const SizedBox(height: 5),
            Row(children: [
              Icon(Icons.view_in_ar_rounded, color: _C.gold, size: 13),
              const SizedBox(width: 5),
              Text(l10n.quantityLabel(request.concreteVolume.toString()),
                  style: _ios(
                      size: 11, color: _C.txt(context).withValues(alpha: 0.7))),
            ]),
          ],
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// 5. الإعدادات
// ─────────────────────────────────────────────────────────────

// ============================================================
// MODIFIED NEW UI WIDGETS
// ============================================================



enum _UserFilter { all, active, inactive }

enum _RequestFilter { all, pending, accepted, rejected, online, offline }

Widget _buildEmptyState(BuildContext context,
    {required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle}) {
  return Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 60, color: iconColor.withOpacity(0.5)),
        const SizedBox(height: 16),
        Text(title,
            style: GoogleFonts.cairo(
                color: _C.txt(context),
                fontSize: 18,
                fontWeight: FontWeight.bold)),
        if (subtitle.isNotEmpty)
          Text(subtitle,
              style: GoogleFonts.cairo(color: Colors.grey, fontSize: 14)),
      ],
    ),
  );
}

class _ThemeToggleSmall extends StatelessWidget {
  const _ThemeToggleSmall();
  @override
  Widget build(BuildContext context) {
    final tp = Provider.of<ThemeProvider>(context);
    return Switch.adaptive(
      value: tp.isDark,
      activeColor: Colors.black,
      activeTrackColor: AppTheme.accent,
      onChanged: (_) => tp.toggle(),
    );
  }
}

Widget _buildModernAppBar(BuildContext context) {
  return AppBar(
    backgroundColor: Colors.transparent,
    elevation: 0,
    automaticallyImplyLeading: false,
  );
}

Widget _buildModernPageTitle(BuildContext context, String title) {
  return Padding(
    padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
    child: Align(
      alignment: AlignmentDirectional.centerStart,
      child: Text(
        title,
        style: GoogleFonts.cairo(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: _C.txt(context),
        ),
      ),
    ),
  );
}

/// Search bar matching Projects screen style — pill-shaped, thin
Widget _buildModernSearchBar(
    BuildContext context, String hint, Function(String) onChanged) {
  final theme = Theme.of(context);
  return Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20),
    child: TextField(
      onChanged: onChanged,
      style: GoogleFonts.cairo(fontSize: 13, color: _C.txt(context)),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.cairo(fontSize: 13, color: Colors.grey),
        prefixIcon:
            const Icon(Icons.search_rounded, color: Colors.grey, size: 18),
        filled: true,
        fillColor: theme.cardColor.withOpacity(0.8),
        isDense: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(100),
          borderSide: BorderSide(color: theme.dividerColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(100),
          borderSide: BorderSide(color: theme.dividerColor),
        ),
      ),
    ),
  );
}

Widget _buildModernFilterChip(
    BuildContext context, String label, bool isSelected, VoidCallback onTap) {
  return Padding(
    padding: const EdgeInsets.only(left: 8),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        decoration: BoxDecoration(
          color:
              isSelected ? AppTheme.accent : _C.surf(context),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: GoogleFonts.cairo(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: isSelected
                ? Colors.black
                : _C.dim(context),
          ),
        ),
      ),
    ),
  );
}

// 1. Users Management View
class _UsersManagementView extends StatefulWidget {
  const _UsersManagementView({Key? key}) : super(key: key);
  @override
  State<_UsersManagementView> createState() => _UsersManagementViewState();
}

class _UsersManagementViewState extends State<_UsersManagementView> {
  _UserFilter _currentFilter = _UserFilter.all;
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final locale = Provider.of<LocaleProvider>(context).locale;
    final isRtl = locale.languageCode == 'ar';
    return Directionality(
        textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
        child: Scaffold(
          backgroundColor: _C.bg(context),
          body: Column(
            children: [
              _buildModernPageTitle(context, l10n.userManagement),
              _buildModernSearchBar(context, l10n.searchUsersHint,
                  (v) => setState(() => _searchQuery = v)),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildModernFilterChip(
                          context,
                          l10n.filterAll,
                          _currentFilter == _UserFilter.all,
                          () =>
                              setState(() => _currentFilter = _UserFilter.all)),
                      _buildModernFilterChip(
                          context,
                          l10n.filterActive,
                          _currentFilter == _UserFilter.active,
                          () => setState(
                              () => _currentFilter = _UserFilter.active)),
                      _buildModernFilterChip(
                          context,
                          l10n.filterInactive,
                          _currentFilter == _UserFilter.inactive,
                          () => setState(
                              () => _currentFilter = _UserFilter.inactive)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Expanded(child: _buildUserList()),
            ],
          ),
        ));
  }

  Widget _buildUserList() {
    return StreamBuilder<List<AppUser>>(
      stream: AuthService().allUsers(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting)
          return Center(
              child: CircularProgressIndicator(color: AppTheme.accent));
        var users = snapshot.data ?? [];
        users = users
            .where((u) => u.supplierStatus != SupplierStatus.pending)
            .toList();

        if (_currentFilter == _UserFilter.active) {
          final now = DateTime.now();
          users = users
              .where((u) =>
                  u.lastActiveAt != null &&
                  now.difference(u.lastActiveAt!).inMinutes < 5)
              .toList();
        } else if (_currentFilter == _UserFilter.inactive) {
          final now = DateTime.now();
          users = users
              .where((u) =>
                  u.lastActiveAt == null ||
                  now.difference(u.lastActiveAt!).inMinutes >= 5)
              .toList();
        }

        if (_searchQuery.isNotEmpty) {
          final q = _searchQuery.toLowerCase();
          users = users
              .where((u) =>
                  u.fullName.toLowerCase().contains(q) ||
                  u.email.toLowerCase().contains(q))
              .toList();
        }

        if (users.isEmpty)
          return _buildEmptyState(context,
              icon: Icons.people_outline,
              iconColor: Colors.grey,
              title: AppLocalizations.of(context)!.noResultsFound,
              subtitle: AppLocalizations.of(context)!.tryAnotherSearch);

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 100),
          itemCount: users.length,
          separatorBuilder: (_, __) => const SizedBox(height: 16),
          itemBuilder: (_, i) => _UserCard(user: users[i]),
        );
      },
    );
  }
}

class _SuppliersManagementView extends StatefulWidget {
  const _SuppliersManagementView({Key? key}) : super(key: key);
  @override
  State<_SuppliersManagementView> createState() =>
      _SuppliersManagementViewState();
}

class _SuppliersManagementViewState extends State<_SuppliersManagementView> {
  _RequestFilter _currentFilter = _RequestFilter.pending;
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final locale = Provider.of<LocaleProvider>(context).locale;
    final isRtl = locale.languageCode == 'ar';
    return Directionality(
        textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
        child: Scaffold(
          backgroundColor: _C.bg(context),
          body: Column(
            children: [
              _buildModernPageTitle(context, l10n.supplierManagement),
              _buildModernSearchBar(context, l10n.searchSuppliersHint,
                  (v) => setState(() => _searchQuery = v)),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildModernFilterChip(
                          context,
                          l10n.filterAll,
                          _currentFilter == _RequestFilter.all,
                          () => setState(
                              () => _currentFilter = _RequestFilter.all)),
                      _buildModernFilterChip(
                          context,
                          l10n.filterPending,
                          _currentFilter == _RequestFilter.pending,
                          () => setState(
                              () => _currentFilter = _RequestFilter.pending)),
                      _buildModernFilterChip(
                          context,
                          l10n.filterAccepted,
                          _currentFilter == _RequestFilter.accepted,
                          () => setState(
                              () => _currentFilter = _RequestFilter.accepted)),
                      _buildModernFilterChip(
                          context,
                          l10n.filterOnline,
                          _currentFilter == _RequestFilter.online,
                          () => setState(
                              () => _currentFilter = _RequestFilter.online)),
                      _buildModernFilterChip(
                          context,
                          l10n.filterOffline,
                          _currentFilter == _RequestFilter.offline,
                          () => setState(
                              () => _currentFilter = _RequestFilter.offline)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Expanded(child: _buildRequestList()),
            ],
          ),
        ));
  }

  Widget _buildRequestList() {
    return StreamBuilder<List<AppUser>>(
      stream: AuthService().allUsers(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting)
          return Center(
              child: CircularProgressIndicator(color: AppTheme.accent));
        var users = snapshot.data ?? [];
        users = users
            .where((u) => u.isSupplier && u.supplierStatus != null)
            .toList();

        final now = DateTime.now();

        if (_currentFilter == _RequestFilter.pending)
          users = users
              .where((u) => u.supplierStatus == SupplierStatus.pending)
              .toList();
        else if (_currentFilter == _RequestFilter.accepted)
          users = users
              .where((u) => u.supplierStatus == SupplierStatus.active)
              .toList();
        else if (_currentFilter == _RequestFilter.online)
          users = users
              .where((u) =>
                  u.lastActiveAt != null &&
                  now.difference(u.lastActiveAt!).inMinutes < 5)
              .toList();
        else if (_currentFilter == _RequestFilter.offline)
          users = users
              .where((u) =>
                  u.lastActiveAt == null ||
                  now.difference(u.lastActiveAt!).inMinutes >= 5)
              .toList();

        if (_searchQuery.isNotEmpty) {
          final q = _searchQuery.toLowerCase();
          users = users
              .where((u) =>
                  u.fullName.toLowerCase().contains(q) ||
                  u.email.toLowerCase().contains(q))
              .toList();
        }

        if (users.isEmpty)
          return _buildEmptyState(context,
              icon: Icons.inbox,
              iconColor: Colors.grey,
              title: AppLocalizations.of(context)!.noRequestsFound,
              subtitle: '');

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 100),
          itemCount: users.length,
          separatorBuilder: (_, __) => const SizedBox(height: 16),
          itemBuilder: (_, i) => _SupplierCard(user: users[i]),
        );
      },
    );
  }
}

class _RequestCard extends StatelessWidget {
  final AppUser user;
  const _RequestCard({required this.user});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: _C.card(context),
          borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                    color: AppTheme.accent.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(4)),
                child: Text(user.supplierStatus?.label ?? '',
                    style: GoogleFonts.cairo(
                        fontSize: 11,
                        color: AppTheme.accent,
                        fontWeight: FontWeight.bold)),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(user.fullName,
                        style: GoogleFonts.cairo(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: _C.txt(context))),
                    Text(user.email,
                        style: GoogleFonts.cairo(
                            fontSize: 13, color: Colors.grey)),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              CircleAvatar(
                  backgroundColor: AppTheme.accent,
                  radius: 24,
                  child: Text(user.fullName.isNotEmpty ? user.fullName[0] : '?',
                      style: const TextStyle(
                          color: Colors.black,
                          fontWeight: FontWeight.bold,
                          fontSize: 20))),
            ],
          ),
          const SizedBox(height: 16),
          if (user.supplierStatus == SupplierStatus.pending)
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => AuthService()
                        .updateSupplierStatus(user.uid, SupplierStatus.active),
                    style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30))),
                    child: Text(AppLocalizations.of(context)!.approveAction,
                        style: GoogleFonts.cairo(color: Colors.white)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => AuthService().updateSupplierStatus(
                        user.uid, SupplierStatus.rejected),
                    style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30))),
                    child: Text(AppLocalizations.of(context)!.rejectAction,
                        style: GoogleFonts.cairo(color: Colors.white)),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

// 3. Orders Management View
class _OrdersManagementView extends StatefulWidget {
  const _OrdersManagementView({Key? key}) : super(key: key);
  @override
  State<_OrdersManagementView> createState() => _OrdersManagementViewState();
}

class _OrdersManagementViewState extends State<_OrdersManagementView> {
  _RequestFilter _currentFilter = _RequestFilter.all;
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final locale = Provider.of<LocaleProvider>(context).locale;
    final isRtl = locale.languageCode == 'ar';
    return Directionality(
        textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
        child: Scaffold(
          backgroundColor: _C.bg(context),
          body: Column(
            children: [
              _buildModernPageTitle(context, l10n.orderManagement),
              _buildModernSearchBar(context, l10n.searchOrdersHint,
                  (v) => setState(() => _searchQuery = v)),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildModernFilterChip(
                          context,
                          l10n.filterAll,
                          _currentFilter == _RequestFilter.all,
                          () => setState(
                              () => _currentFilter = _RequestFilter.all)),
                      _buildModernFilterChip(
                          context,
                          l10n.filterPending,
                          _currentFilter == _RequestFilter.pending,
                          () => setState(
                              () => _currentFilter = _RequestFilter.pending)),
                      _buildModernFilterChip(
                          context,
                          l10n.filterAccepted,
                          _currentFilter == _RequestFilter.accepted,
                          () => setState(
                              () => _currentFilter = _RequestFilter.accepted)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Expanded(child: _buildServiceRequestList()),
            ],
          ),
        ));
  }

  Widget _buildServiceRequestList() {
    return StreamBuilder<List<ServiceRequest>>(
      stream: RequestService().getAllRequestsStream(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting)
          return Center(
              child: CircularProgressIndicator(color: AppTheme.accent));
        var requests = snapshot.data ?? [];
        if (_currentFilter == _RequestFilter.pending)
          requests =
              requests.where((r) => r.status == RequestStatus.pending).toList();
        else if (_currentFilter == _RequestFilter.accepted)
          requests = requests
              .where((r) => r.status == RequestStatus.accepted)
              .toList();

        if (requests.isEmpty)
          return _buildEmptyState(context,
              icon: Icons.receipt_long,
              iconColor: Colors.grey,
              title: AppLocalizations.of(context)!.noRequestsFound,
              subtitle: '');

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 100),
          itemCount: requests.length,
          separatorBuilder: (_, __) => const SizedBox(height: 16),
          itemBuilder: (_, i) => _ServiceRequestCard(request: requests[i]),
        );
      },
    );
  }
}

class _ServiceRequestCard extends StatelessWidget {
  final ServiceRequest request;
  const _ServiceRequestCard({required this.request});
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: _C.card(context),
          borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.orderFromClient(request.clientName),
              style: GoogleFonts.cairo(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                  color: _C.txt(context))),
          Text(l10n.toSupplier(request.supplierName),
              style: GoogleFonts.cairo(fontSize: 13, color: Colors.grey)),
          const SizedBox(height: 8),
          Text(l10n.locationLabel(request.location.address),
              style: GoogleFonts.cairo(
                  fontSize: 13, color: _C.txt(context))),
          if (request.concreteVolume != null)
            Text(l10n.quantityM3(request.concreteVolume.toString()),
                style: GoogleFonts.cairo(
                    fontSize: 13, color: _C.txt(context))),
        ],
      ),
    );
  }
}
// ═══════════════════════════════════════════════════════════════
// استبدل class _SettingsView القديمة بهذه الكلاس الجديدة كاملةً
// من السطر 3466 حتى نهاية الملف (قبل آخر })
// ═══════════════════════════════════════════════════════════════

// 4. Settings View - Professional Rebuild
class _SettingsView extends StatefulWidget {
  const _SettingsView({Key? key}) : super(key: key);
  @override
  State<_SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<_SettingsView> {
  // ─── حالة الإشعارات (يمكن لاحقاً ربطها بـ Firestore/SharedPrefs) ───
  bool _notifNewSupplier = true;
  bool _notifPendingOrders = true;

  // ─── بيانات المدير ─────────────────────────────────────────
  AppUser? _admin;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _fetchAdmin();
  }

  Future<void> _fetchAdmin() async {
    try {
      final uid = Provider.of<AuthProvider>(context, listen: false).user?.uid;
      if (uid == null) {
        setState(() => _loading = false);
        return;
      }
      final doc =
          await FirebaseFirestore.instance.collection('admins').doc(uid).get();
      if (doc.exists && mounted) {
        setState(() {
          _admin = AppUser.fromFirestore(doc);
          _loading = false;
        });
      } else {
        if (mounted) setState(() => _loading = false);
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ─── الحروف الأولى من الاسم ─────────────────────────────────
  String get _initials {
    if (_admin == null || _admin!.fullName.isEmpty) return 'M';
    final parts = _admin!.fullName.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return parts[0][0].toUpperCase();
  }

  // ─── مساعد InputDecoration ───────────────────────────────────
  InputDecoration _inp(String label, {Widget? suffixIcon}) => InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.cairo(color: Colors.grey, fontSize: 13),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: _C.surf(context),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppTheme.accent.withOpacity(0.3)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppTheme.accent.withOpacity(0.3)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.accent, width: 1.5),
        ),
      );

  // ═══════════════════════════════════════════════════════════════
  //  BUILD
  // ═══════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final locale = Provider.of<LocaleProvider>(context).locale;
    final isRtl = locale.languageCode == 'ar';
    final l10n = AppLocalizations.of(context)!;
    return Directionality(
        textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
        child: Scaffold(
          backgroundColor: _C.bg(context),
          body: _loading
              ? const Center(
                  child: CircularProgressIndicator(color: AppTheme.accent))
              : ListView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 120),
                  children: [
                    _buildModernPageTitle(context, l10n.settings),

                    // ── بطاقة الملف الشخصي ─────────────────────
                    _buildProfileCard(context, l10n),
                    const SizedBox(height: 20),

                    // ── القسم 1: الملف الشخصي ───────────────────
                    _buildSection(
                      context,
                      title: l10n.profile,
                      icon: Icons.person_rounded,
                      children: [
                        _buildNavTile(
                          context,
                          icon: Icons.badge_rounded,
                          label: l10n.fullName,
                          value: _admin?.fullName ?? '—',
                          onTap: () => _showEditNameDialog(context, l10n),
                        ),
                        _buildSeparator(),
                        _buildNavTile(
                          context,
                          icon: Icons.email_rounded,
                          label: l10n.email,
                          value: _admin?.email ?? '—',
                          onTap: () => _showEmailInfoDialog(context, l10n),
                        ),
                        _buildSeparator(),
                        _buildNavTile(
                          context,
                          icon: Icons.phone_rounded,
                          label: l10n.phoneNumber,
                          value: _admin?.phoneNumber?.isNotEmpty == true
                              ? _admin!.phoneNumber!
                              : l10n.notSpecified,
                          onTap: () => _showEditPhoneDialog(context, l10n),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // ── القسم 2: الأمان ──────────────────────────
                    _buildSection(
                      context,
                      title: l10n.security,
                      icon: Icons.security_rounded,
                      children: [
                        _buildNavTile(
                          context,
                          icon: Icons.lock_reset_rounded,
                          label: l10n.changePasswordTitle,
                          value: '••••••••',
                          onTap: () => Navigator.pushNamed(context, '/change-password'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // ── القسم 3: الإشعارات ───────────────────────
                    _buildSection(
                      context,
                      title: l10n.adminNotifications,
                      icon: Icons.notifications_rounded,
                      children: [
                        _buildToggleTile(
                          context,
                          icon: Icons.store_rounded,
                          label: l10n.newSuppliersTitle,
                          subtitle: l10n.newSuppliersDesc,
                          value: _notifNewSupplier,
                          onChanged: (v) =>
                              setState(() => _notifNewSupplier = v),
                        ),
                        _buildSeparator(),
                        _buildToggleTile(
                          context,
                          icon: Icons.pending_actions_rounded,
                          label: l10n.pendingOrdersTitle,
                          subtitle: l10n.pendingOrdersDesc,
                          value: _notifPendingOrders,
                          onChanged: (v) =>
                              setState(() => _notifPendingOrders = v),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // ── القسم 4: المظهر واللغة ───────────────────
                    _buildSection(
                      context,
                      title: l10n.appearanceAndLanguage,
                      icon: Icons.palette_rounded,
                      children: [
                        _buildNavTile(
                          context,
                          icon: Icons.language_rounded,
                          label: l10n.appLanguage,
                          value: Provider.of<LocaleProvider>(context)
                                      .locale
                                      .languageCode ==
                                  'ar'
                              ? 'العربية'
                              : 'English',
                          onTap: () {
                            final lp = Provider.of<LocaleProvider>(context,
                                listen: false);
                            lp.setLocale(
                              lp.locale.languageCode == 'ar'
                                  ? const Locale('en')
                                  : const Locale('ar'),
                            );
                          },
                        ),
                        _buildSeparator(),
                        _buildToggleTile(
                          context,
                          icon: Icons.dark_mode_rounded,
                          label: l10n.darkMode,
                          subtitle: l10n.darkModeDesc,
                          value: Provider.of<ThemeProvider>(context).isDark,
                          onChanged: (_) =>
                              Provider.of<ThemeProvider>(context, listen: false)
                                  .toggle(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // ── زر الخروج ───────────────────────────────
                    _buildLogoutButton(context, l10n),

                    const SizedBox(height: 32),
                  ],
                ),
        ));
  }

  // ═══════════════════════════════════════════════════════════════
  //  WIDGETS
  // ═══════════════════════════════════════════════════════════════

  // بطاقة الملف الشخصي العلوية
  Widget _buildProfileCard(BuildContext context, AppLocalizations l10n) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.accent.withOpacity(0.18),
            AppTheme.accent.withOpacity(0.05),
          ],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.accent.withOpacity(0.35)),
        boxShadow: [
          BoxShadow(
            color: AppTheme.accent.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          // ── صورة / أحرف المدير ──────────────────────────
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppTheme.accent.withOpacity(0.12),
              border: Border.all(color: AppTheme.accent, width: 2),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.accent.withOpacity(0.25),
                  blurRadius: 12,
                ),
              ],
            ),
            child: Center(
              child: Text(
                _initials,
                style: GoogleFonts.cairo(
                  color: AppTheme.accent,
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),

          // ── معلومات المدير ───────────────────────────────
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _admin?.fullName ?? AppLocalizations.of(context)!.adminLabel,
                  style: GoogleFonts.cairo(
                    color: _C.txt(context),
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  _admin?.email ?? '',
                  style: GoogleFonts.cairo(color: Colors.grey, fontSize: 12),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppTheme.accent.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppTheme.accent.withOpacity(0.4)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.admin_panel_settings_rounded,
                          color: AppTheme.accent, size: 12),
                      const SizedBox(width: 4),
                      Text(
                        l10n.systemAdmin,
                        style: GoogleFonts.cairo(
                          color: AppTheme.accent,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // ── زر تعديل الملف ──────────────────────────────
          GestureDetector(
            onTap: () => _showEditNameDialog(context, l10n),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.accent.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.accent.withOpacity(0.3)),
              ),
              child: const Icon(Icons.edit_rounded,
                  color: AppTheme.accent, size: 18),
            ),
          ),
        ],
      ),
    );
  }

  // حاوية القسم
  Widget _buildSection(
    BuildContext context, {
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: _C.card(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _C.border(context)),
      ),
      child: Column(
        children: [
          // رأس القسم
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  title,
                  style: GoogleFonts.cairo(
                    color: AppTheme.accent,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppTheme.accent.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: AppTheme.accent, size: 15),
                ),
              ],
            ),
          ),
          Divider(color: AppTheme.accent.withOpacity(0.15), height: 1),
          ...children,
        ],
      ),
    );
  }

  Widget _buildSeparator() =>
      Divider(color: Colors.white.withOpacity(0.05), height: 1, indent: 52);

  // عنصر قائمة بسهم
  Widget _buildNavTile(
    BuildContext context, {
    required IconData icon,
    required String label,
    String? value,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: AppTheme.accent.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(icon, color: AppTheme.accent, size: 16),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  textAlign: TextAlign.start,
                  style: GoogleFonts.cairo(
                    color: _C.txt(context),
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              if (value != null) ...[
                Flexible(
                  child: Text(
                    value,
                    style: GoogleFonts.cairo(color: Colors.grey, fontSize: 12),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                ),
                const SizedBox(width: 6),
              ],
              if (onTap != null)
                const Icon(Icons.arrow_forward_ios_rounded,
                    color: Colors.grey, size: 11)
              else
                const Icon(Icons.lock_rounded, color: Colors.grey, size: 11),
            ],
          ),
      ),
    );
  }

  // عنصر قائمة بـ Toggle
  Widget _buildToggleTile(
    BuildContext context, {
    required IconData icon,
    required String label,
    String? subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: AppTheme.accent.withOpacity(0.1),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, color: AppTheme.accent, size: 16),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  textAlign: TextAlign.start,
                  style: GoogleFonts.cairo(
                    color: _C.txt(context),
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle,
                    textAlign: TextAlign.start,
                    style: GoogleFonts.cairo(color: Colors.grey, fontSize: 11),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Switch.adaptive(
            value: value,
            activeColor: Colors.white,
            activeTrackColor: AppTheme.accent,
            inactiveTrackColor: Colors.grey.withOpacity(0.3),
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  // زر الخروج
  Widget _buildLogoutButton(BuildContext context, AppLocalizations l10n) {
    return GestureDetector(
      onTap: () => _showLogoutDialog(context),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: Colors.red.withOpacity(0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.red.withOpacity(0.35)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.logout_rounded, color: Colors.red, size: 20),
            const SizedBox(width: 10),
            Text(
              l10n.secureLogout,
              style: GoogleFonts.cairo(
                color: Colors.red,
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  //  DIALOGS
  // ═══════════════════════════════════════════════════════════════

  // ── تعديل الاسم ─────────────────────────────────────────────
  void _showEditNameDialog(BuildContext context, AppLocalizations l10n) {
    final ctrl = TextEditingController(text: _admin?.fullName ?? '');
    _genericEditDialog(
      context,
      title: l10n.fullName,
      icon: Icons.badge_rounded,
      content: TextField(
        controller: ctrl,
        textAlign: TextAlign.right,
        style: GoogleFonts.cairo(
            color:
                Theme.of(context).textTheme.bodyLarge?.color ?? Colors.white),
        decoration: _inp(l10n.fullName),
      ),
      onSave: () async {
        final name = ctrl.text.trim();
        if (name.isEmpty) return;
        final uid = Provider.of<AuthProvider>(context, listen: false).user?.uid;
        if (uid == null) return;
        await FirebaseFirestore.instance
            .collection('admins')
            .doc(uid)
            .update({'fullName': name});
        await _fetchAdmin();
      },
    );
  }

  // ── تغيير البريد الإلكتروني ───────────────────────────────
  void _showEmailInfoDialog(BuildContext context, AppLocalizations l10n) {
    final emailCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    bool obsPass = true;
    bool saving = false;

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          backgroundColor: Theme.of(context).cardColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: AppTheme.accent.withOpacity(0.3)),
          ),
          title: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(l10n.changeEmail,
                  style: GoogleFonts.cairo(
                      color: Theme.of(context).textTheme.bodyLarge?.color ??
                          Colors.white,
                      fontWeight: FontWeight.bold)),
              const SizedBox(width: 8),
              const Icon(Icons.email_rounded, color: AppTheme.accent),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // البريد الحالي
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: AppTheme.accent.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(12),
                  border:
                      Border.all(color: AppTheme.accent.withOpacity(0.15)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.person_outline,
                        color: Colors.grey, size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _admin?.email ?? '',
                        style: GoogleFonts.cairo(
                            color: Colors.grey, fontSize: 12),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              // البريد الجديد
              TextField(
                controller: emailCtrl,
                keyboardType: TextInputType.emailAddress,
                style: GoogleFonts.cairo(
                    color: Theme.of(ctx).textTheme.bodyLarge?.color ??
                        Colors.white),
                decoration: _inp(l10n.newEmail),
              ),
              const SizedBox(height: 12),
              // كلمة المرور للتأكيد
              TextField(
                controller: passCtrl,
                obscureText: obsPass,
                style: GoogleFonts.cairo(
                    color: Theme.of(ctx).textTheme.bodyLarge?.color ??
                        Colors.white),
                decoration: _inp(
                  l10n.enterPasswordToConfirm,
                  suffixIcon: IconButton(
                    icon: Icon(
                      obsPass ? Icons.visibility_off : Icons.visibility,
                      color: Colors.grey,
                      size: 18,
                    ),
                    onPressed: () => setS(() => obsPass = !obsPass),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(ctx),
              child: Text(l10n.cancelAction,
                  style: GoogleFonts.cairo(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.accent,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: saving
                  ? null
                  : () async {
                      final newEmail = emailCtrl.text.trim();
                      final password = passCtrl.text;

                      if (newEmail.isEmpty || password.isEmpty) {
                        _showSnack(context, l10n.fieldRequired, Colors.orange);
                        return;
                      }
                      if (!newEmail.contains('@') || !newEmail.contains('.')) {
                        _showSnack(context, l10n.emailInvalid, Colors.orange);
                        return;
                      }

                      setS(() => saving = true);
                      try {
                        final user = FirebaseAuth.instance.currentUser;
                        if (user == null || user.email == null) {
                          throw Exception(l10n.notLoggedIn);
                        }

                        // إعادة المصادقة
                        final cred = EmailAuthProvider.credential(
                          email: user.email!,
                          password: password,
                        );
                        await user.reauthenticateWithCredential(cred);

                        // تحديث البريد في Firebase Auth
                        await user.verifyBeforeUpdateEmail(newEmail);

                        // تحديث البريد في Firestore
                        final uid =
                            Provider.of<AuthProvider>(context, listen: false)
                                .user
                                ?.uid;
                        if (uid != null) {
                          await FirebaseFirestore.instance
                              .collection('admins')
                              .doc(uid)
                              .update({'email': newEmail});
                        }

                        await _fetchAdmin();

                        if (ctx.mounted) {
                          Navigator.pop(ctx);
                          _showSnack(
                              context, l10n.emailChangedSuccess, Colors.green);
                        }
                      } catch (e) {
                        setS(() => saving = false);
                        _showSnack(
                            context, l10n.emailChangeError, Colors.red);
                      }
                    },
              child: saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          color: Colors.black, strokeWidth: 2))
                  : Text(l10n.saveAction,
                      style: GoogleFonts.cairo(
                          color: Colors.black, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  // ── تعديل رقم الهاتف ────────────────────────────────────────
  void _showEditPhoneDialog(BuildContext context, AppLocalizations l10n) {
    final ctrl = TextEditingController(text: _admin?.phoneNumber ?? '');
    _genericEditDialog(
      context,
      title: l10n.phoneNumber,
      icon: Icons.phone_rounded,
      content: TextField(
        controller: ctrl,
        textAlign: TextAlign.right,
        keyboardType: TextInputType.phone,
        style: GoogleFonts.cairo(
            color:
                Theme.of(context).textTheme.bodyLarge?.color ?? Colors.white),
        decoration: _inp(l10n.phoneNumber),
      ),
      onSave: () async {
        final uid = Provider.of<AuthProvider>(context, listen: false).user?.uid;
        if (uid == null) return;
        await FirebaseFirestore.instance
            .collection('admins')
            .doc(uid)
            .update({'phoneNumber': ctrl.text.trim()});
        await _fetchAdmin();
      },
    );
  }

  // ── تغيير كلمة المرور ───────────────────────────────────────
  void _showChangePasswordDialog(BuildContext context) {
    final oldCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    bool obs1 = true, obs2 = true, obs3 = true;
    bool saving = false;

    showDialog(
      context: context,
      barrierDismissible: !saving,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          backgroundColor: Theme.of(context).cardColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: AppTheme.accent.withOpacity(0.35)),
          ),
          title: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(AppLocalizations.of(context)!.changePassword,
                  style: GoogleFonts.cairo(
                      color: Theme.of(context).textTheme.bodyLarge?.color ??
                          Colors.white,
                      fontWeight: FontWeight.bold)),
              const SizedBox(width: 8),
              const Icon(Icons.lock_reset_rounded, color: AppTheme.accent),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // كلمة المرور الحالية
              TextField(
                controller: oldCtrl,
                obscureText: obs1,
                style: GoogleFonts.cairo(
                    color: Theme.of(ctx).textTheme.bodyLarge?.color ??
                        Colors.white),
                decoration: _inp(
                  AppLocalizations.of(context)!.currentPasswordLabel,
                  suffixIcon: IconButton(
                    icon: Icon(
                      obs1 ? Icons.visibility_off : Icons.visibility,
                      color: Colors.grey,
                      size: 18,
                    ),
                    onPressed: () => setS(() => obs1 = !obs1),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              // كلمة المرور الجديدة
              TextField(
                controller: newCtrl,
                obscureText: obs2,
                style: GoogleFonts.cairo(
                    color: Theme.of(ctx).textTheme.bodyLarge?.color ??
                        Colors.white),
                decoration: _inp(
                  AppLocalizations.of(context)!.newPasswordLabel,
                  suffixIcon: IconButton(
                    icon: Icon(
                      obs2 ? Icons.visibility_off : Icons.visibility,
                      color: Colors.grey,
                      size: 18,
                    ),
                    onPressed: () => setS(() => obs2 = !obs2),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              // تأكيد كلمة المرور
              TextField(
                controller: confirmCtrl,
                obscureText: obs3,
                style: GoogleFonts.cairo(
                    color: Theme.of(ctx).textTheme.bodyLarge?.color ??
                        Colors.white),
                decoration: _inp(
                  AppLocalizations.of(context)!.confirmPasswordLabel,
                  suffixIcon: IconButton(
                    icon: Icon(
                      obs3 ? Icons.visibility_off : Icons.visibility,
                      color: Colors.grey,
                      size: 18,
                    ),
                    onPressed: () => setS(() => obs3 = !obs3),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(ctx),
              child:
                  Text(AppLocalizations.of(context)!.cancelAction, style: GoogleFonts.cairo(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.accent,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: saving
                  ? null
                  : () async {
                      // ─ تحقق من المدخلات ─────────────────
                      if (newCtrl.text != confirmCtrl.text) {
                        _showSnack(
                            context, AppLocalizations.of(context)!.passwordsDoNotMatch, Colors.red);
                        return;
                      }
                      if (newCtrl.text.length < 6) {
                        _showSnack(context, AppLocalizations.of(context)!.passwordMinLength,
                            Colors.orange);
                        return;
                      }
                      setS(() => saving = true);
                      try {
                        // إعادة المصادقة ثم تحديث كلمة المرور
                        final user = FirebaseAuth.instance.currentUser;
                        if (user == null || user.email == null)
                          throw Exception(AppLocalizations.of(context)!.notLoggedIn);
                        final cred = EmailAuthProvider.credential(
                          email: user.email!,
                          password: oldCtrl.text,
                        );
                        await user.reauthenticateWithCredential(cred);
                        await user.updatePassword(newCtrl.text);
                        if (ctx.mounted) {
                          Navigator.pop(ctx);
                          _showSnack(context, AppLocalizations.of(context)!.passwordChangedSuccess,
                              Colors.green);
                        }
                      } catch (e) {
                        setS(() => saving = false);
                        _showSnack(context, AppLocalizations.of(context)!.passwordChangeError,
                            Colors.red);
                      }
                    },
              child: saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          color: Colors.black, strokeWidth: 2))
                  : Text(AppLocalizations.of(context)!.saveAction,
                      style: GoogleFonts.cairo(
                          color: Colors.black, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  // ── تأكيد الخروج ────────────────────────────────────────────
  void _showLogoutDialog(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: Colors.red.withOpacity(0.35)),
        ),
        title: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text(l10n.confirmLogout,
                style: GoogleFonts.cairo(
                    color: Theme.of(context).textTheme.bodyLarge?.color ??
                        Colors.white,
                    fontWeight: FontWeight.bold)),
            const SizedBox(width: 8),
            const Icon(Icons.warning_amber_rounded, color: Colors.red),
          ],
        ),
        content: Text(
          l10n.logoutConfirmMessage,
          style: GoogleFonts.cairo(color: Colors.grey, fontSize: 13),
          textAlign: TextAlign.start,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.cancelAction, style: GoogleFonts.cairo(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () async {
              Navigator.pop(context);
              await Provider.of<AuthProvider>(context, listen: false).signOut();
              if (context.mounted) {
                Navigator.of(context, rootNavigator: true)
                    .popUntil((r) => r.isFirst);
                Navigator.pushReplacementNamed(context, '/login');
              }
            },
            child: Text(l10n.logoutAction,
                style: GoogleFonts.cairo(
                    color: Theme.of(context).textTheme.bodyLarge?.color ??
                        Colors.white,
                    fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  // ── حوار تعديل عام ──────────────────────────────────────────
  void _genericEditDialog(
    BuildContext context, {
    required String title,
    required IconData icon,
    required Widget content,
    required Future<void> Function() onSave,
  }) {
    final l10n = AppLocalizations.of(context)!;
    bool saving = false;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          backgroundColor: Theme.of(context).cardColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: AppTheme.accent.withOpacity(0.3)),
          ),
          title: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(title,
                  style: GoogleFonts.cairo(
                      color: Theme.of(context).textTheme.bodyLarge?.color ??
                          Colors.white,
                      fontWeight: FontWeight.bold)),
              const SizedBox(width: 8),
              Icon(icon, color: AppTheme.accent),
            ],
          ),
          content: content,
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(ctx),
              child:
                  Text(l10n.cancelAction, style: GoogleFonts.cairo(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.accent,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: saving
                  ? null
                  : () async {
                      setS(() => saving = true);
                      try {
                        await onSave();
                        if (ctx.mounted) Navigator.pop(ctx);
                        _showSnack(context, l10n.savedSuccessfully, Colors.green);
                      } catch (e) {
                        setS(() => saving = false);
                        _showSnack(context, l10n.errorTryAgain, Colors.red);
                      }
                    },
              child: saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          color: Colors.black, strokeWidth: 2))
                  : Text(l10n.saveAction,
                      style: GoogleFonts.cairo(
                          color: Colors.black, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  // ── Snackbar مساعد ───────────────────────────────────────────
  void _showSnack(BuildContext context, String msg, Color color) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: GoogleFonts.cairo()),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
