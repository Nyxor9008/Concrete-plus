// ============================================================
// home_screen.dart — Premium Staggered Animated Dashboard
// ============================================================

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../data/models/calculation_result.dart';
import '../../data/services/notification_listener_service.dart';
import '../../data/services/notification_service_db.dart';
import '../../data/services/project_service.dart';
import '../../data/services/supplier_service.dart';
import '../../providers/auth_provider.dart';
import '../calculator/calc_screen.dart';
import '../calculator/result_screen.dart';
import '../orders/client_orders_screen.dart';
import '../marketplace/marketplace_screen.dart';
import 'notification_screen.dart';
import '../profile/profile_screen.dart';
import 'package:tiez/data/models/concrete_grade.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

// ── Theme Constants ─────────────────────────────────────
const _darkBlue = Color(0xFF0D47A1);
const _mediumBlue = Color(0xFF1565C0);
const _lightBlue = Color(0xFF42A5F5);

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  int _unreadCount = 0;
  StreamSubscription? _notifSub;

  late AnimationController _animCtrl;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1400));
    _animCtrl.forward();
    _listenToUnreadCount();
    _startNotificationListener();
  }

  void _listenToUnreadCount() {
    final userId =
        Provider.of<AuthProvider>(context, listen: false).user?.uid ?? '';
    if (userId.isEmpty) return;
    _notifSub =
        NotificationServiceDB().unreadCountStream(userId).listen(
      (count) {
        if (mounted) setState(() => _unreadCount = count);
      },
      onError: (error) {
        // إذا فشل الاستعلام (مثل: عدم وجود composite index)
        // نستخدم طريقة بديلة — نحسب يدوياً من streamForUser
        _listenToUnreadCountFallback(userId);
      },
    );
  }

  // طريقة بديلة لحساب الإشعارات غير المقروءة
  void _listenToUnreadCountFallback(String userId) {
    _notifSub?.cancel();
    _notifSub = NotificationServiceDB().streamForUser(userId).listen(
      (notifications) {
        final unread = notifications.where((n) => !n.isRead).length;
        if (mounted) setState(() => _unreadCount = unread);
      },
      onError: (_) {},
    );
  }

  // ── بدء الاستماع للإشعارات الجديدة وعرضها كإشعارات محلية ──
  void _startNotificationListener() {
    final userId =
        Provider.of<AuthProvider>(context, listen: false).user?.uid ?? '';
    if (userId.isEmpty) return;
    NotificationListenerService().startListening(userId);
  }

  @override
  void dispose() {
    _notifSub?.cancel();
    _animCtrl.dispose();
    super.dispose();
  }

  // Generate staggered animation sequence based on index
  Animation<double> _fadeAnim(int index) {
    double start = (index * 0.1).clamp(0.0, 1.0);
    double end = (start + 0.4).clamp(0.0, 1.0);
    return CurvedAnimation(
        parent: _animCtrl, curve: Interval(start, end, curve: Curves.easeIn));
  }

  Animation<Offset> _slideAnim(int index) {
    double start = (index * 0.1).clamp(0.0, 1.0);
    double end = (start + 0.5).clamp(0.0, 1.0);
    return Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero)
        .animate(CurvedAnimation(
            parent: _animCtrl,
            curve: Interval(start, end, curve: Curves.easeOutCubic)));
  }

  Widget _staggeredWidget(int index, Widget child) {
    return FadeTransition(
      opacity: _fadeAnim(index),
      child: SlideTransition(position: _slideAnim(index), child: child),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = Provider.of<AuthProvider>(context).user;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final bgColor = isDark ? const Color(0xFF0A0E1A) : const Color(0xFFF0F4FA);
    final cardColor = isDark ? const Color(0xFF111827) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF1A2332);
    final textSecondary =
        isDark ? const Color(0xFF8899AA) : const Color(0xFF5D6B7A);

    if (user == null) {
      return Scaffold(
        backgroundColor: bgColor,
        body: Center(
            child: CircularProgressIndicator(color: _lightBlue)),
      );
    }

    return Scaffold(
        backgroundColor: bgColor,
        body: SafeArea(
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              // Dynamic Premium Header
              SliverToBoxAdapter(
                child: _staggeredWidget(0,
                    _buildTopBar(context, user, cardColor, textColor, isDark)),
              ),

              // Content Body
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    const SizedBox(height: 10),
                    _staggeredWidget(
                        1, _buildWelcomeBanner(context, user, isDark)),
                    _staggeredWidget(
                        2, _buildQuickStats(user.uid, textColor, cardColor, isDark)),
                    const SizedBox(height: 24),
                    _staggeredWidget(
                        3, _buildSectionTitle(AppLocalizations.of(context)!.quickAccess, textColor)),
                    _staggeredWidget(
                        4, _buildQuickAccess(context, textColor, cardColor, isDark)),
                    const SizedBox(height: 24),
                    _staggeredWidget(
                        5, _buildSectionTitle(AppLocalizations.of(context)!.myRecentProjects, textColor)),
                    _staggeredWidget(
                        6,
                        _buildProjectsList(
                            user.uid, context, cardColor, textColor, textSecondary, isDark)),
                    const SizedBox(height: 100), // Padding for navbar
                  ]),
                ),
              ),
            ],
          ),
        ),
    );
  }

  // ── Top Bar (No Avatar, Pure Branding) ───────────────────────
  Widget _buildTopBar(BuildContext context, user, Color cardColor,
      Color textColor, bool isDark) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Text(
              AppLocalizations.of(context)!.appBrandName,
              style: GoogleFonts.cairo(
                  color: _darkBlue,
                  fontSize: 26,
                  height: 1.2,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5),
            ),
          ),
          GestureDetector(
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const NotificationScreen())),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isDark
                          ? const Color(0xFF1E3A5F)
                          : const Color(0xFFD0DCE8),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _darkBlue.withOpacity(isDark ? 0.2 : 0.05),
                        blurRadius: 15,
                        offset: const Offset(0, 4),
                      )
                    ],
                  ),
                  child: Icon(Icons.notifications_outlined,
                      color: textColor.withOpacity(0.8),
                      size: 24),
                ),
                if (_unreadCount > 0)
                  Positioned(
                    top: -6,
                    left: -6,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0.0, end: 1.0),
                      duration: const Duration(milliseconds: 500),
                      curve: Curves.elasticOut,
                      builder: (_, scale, child) =>
                          Transform.scale(scale: scale, child: child),
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        constraints: const BoxConstraints(
                          minWidth: 22,
                          minHeight: 22,
                        ),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFFF1744), Color(0xFFFF5252)],
                          ),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: cardColor,
                            width: 2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFFF1744).withOpacity(0.4),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Text(
                            _unreadCount > 9 ? '9+' : '$_unreadCount',
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w900),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Welcome Banner ───────────────────────────────────────────
  Widget _buildWelcomeBanner(BuildContext context, user, bool isDark) {
    return GestureDetector(
      onTap: () => Navigator.push(
          context, MaterialPageRoute(builder: (_) => const CalcScreen())),
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: 10),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: const LinearGradient(
            colors: [_darkBlue, _mediumBlue, _lightBlue],
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
          ),
          boxShadow: [
            BoxShadow(
              color: _darkBlue.withOpacity(0.35),
              blurRadius: 20,
              offset: const Offset(0, 10),
            )
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.calculate_rounded,
                      color: Colors.white, size: 22),
                ),
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.white.withOpacity(0.3)),
                  ),
                  child: Text('ACI 211.1',
                      style: GoogleFonts.cairo(
                          color: Colors.white,
                          fontSize: 11,
                          letterSpacing: 0.5,
                          fontWeight: FontWeight.w800)),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(AppLocalizations.of(context)!.concreteCalculatorTitle,
                style: GoogleFonts.cairo(
                    color: Colors.white,
                    fontSize: 26,
                    height: 1.2,
                    fontWeight: FontWeight.w900)),
            const SizedBox(height: 8),
            Text(AppLocalizations.of(context)!.calculateDesc,
                style: GoogleFonts.cairo(
                    color: Colors.white.withOpacity(0.8),
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    height: 1.5)),
            const SizedBox(height: 20),
            Row(
              children: [
                _chip('18 ${AppLocalizations.of(context)!.elementsLabel}'),
                const SizedBox(width: 8),
                _chip('C15 → C50'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip(String label) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.15),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(label,
            style: GoogleFonts.cairo(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w600)),
      );

  // ── Stats Row ───────────────────────────────────────────────
  Widget _buildQuickStats(
      String userId, Color textColor, Color cardColor, bool isDark) {
    return StreamBuilder<List<CalculationResult>>(
      stream: ProjectService().userProjectsStream(userId),
      builder: (context, snapshot) {
        final count = snapshot.data?.length ?? 0;
        return Padding(
          padding: const EdgeInsets.only(top: 20),
          child: Row(
            children: [
              _statTile(AppLocalizations.of(context)!.projectsLabel, '$count', Icons.folder_rounded, cardColor,
                  textColor, isDark),
              const SizedBox(width: 12),
              _statTile(AppLocalizations.of(context)!.elementsCount, '18', Icons.layers_rounded, cardColor,
                  textColor, isDark),
              const SizedBox(width: 12),
              _statTile(AppLocalizations.of(context)!.gradesCount, '8', Icons.bar_chart_rounded, cardColor,
                  textColor, isDark),
            ],
          ),
        );
      },
    );
  }

  Widget _statTile(String label, String value, IconData icon, Color cardColor,
      Color textColor, bool isDark) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color: isDark ? const Color(0xFF1E3A5F) : const Color(0xFFD0DCE8)),
        ),
        child: Column(
          children: [
            Icon(icon, color: _lightBlue, size: 22),
            const SizedBox(height: 8),
            Text(value,
                style: GoogleFonts.cairo(
                    color: textColor,
                    fontSize: 20,
                    fontWeight: FontWeight.w900)),
            Text(label,
                style: GoogleFonts.cairo(
                    color: textColor.withOpacity(0.6),
                    fontSize: 12,
                    fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  // ── Sections & Quick Access ──────────────────────────────────
  Widget _buildSectionTitle(String title, Color textColor) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(title,
            style: GoogleFonts.cairo(
                color: textColor, fontSize: 18, fontWeight: FontWeight.w800)),
      );

  Widget _buildQuickAccess(
      BuildContext context, Color textColor, Color cardColor, bool isDark) {
    final cards = [
      _QuickCard(
          icon: Icons.assignment_rounded,
          label: AppLocalizations.of(context)!.myOrders,
          color: const Color(0xFF00BFA5), // Teal
          onTap: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const ClientOrdersScreen()))),
      _QuickCard(
          icon: Icons.storefront_rounded,
          label: AppLocalizations.of(context)!.suppliers,
          color: const Color(0xFF651FFF), // Deep Purple
          onTap: () {
            _showSuppliersSheet(context, isDark, cardColor, textColor);
          }),
      _QuickCard(
          icon: Icons.price_change_rounded,
          label: AppLocalizations.of(context)!.supplierPrices,
          color: const Color(0xFFFF6D00), // Orange
          onTap: () {
            // كميات افتراضية لعرض الأسعار بدون حاسبة
            const defaultQ = MaterialQuantities(
              concreteVolume: 1, concreteWithWaste: 1.05,
              cementKg: 380, cementBags: 7.6,
              sandKg: 700, sandM3: 0.45,
              gravelKg: 1100, gravelM3: 0.67,
              waterLitres: 228, steelKg: 120, steelTons: 0.12,
            );
            Navigator.push(context,
                MaterialPageRoute(builder: (_) => MarketplaceScreen(quantities: defaultQ)));
          }),
    ];
    return Column(
      children: [
        Row(
          children: [
            Expanded(child: _buildQuickCard(cards[0], context, cardColor, textColor, isDark)),
            const SizedBox(width: 12),
            Expanded(child: _buildQuickCard(cards[1], context, cardColor, textColor, isDark)),
          ],
        ),
        const SizedBox(height: 12),
        _buildQuickCard(cards[2], context, cardColor, textColor, isDark),
      ],
    );
  }

  Widget _buildQuickCard(_QuickCard c, BuildContext context, Color cardColor,
      Color textColor, bool isDark) {
    return GestureDetector(
      onTap: c.onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: c.color.withOpacity(isDark ? 0.15 : 0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: c.color.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            Icon(c.icon, color: c.color, size: 26),
            const SizedBox(width: 12),
            Text(c.label,
                style: GoogleFonts.cairo(
                    color: textColor,
                    fontSize: 14,
                    fontWeight: FontWeight.w800)),
          ],
        ),
      ),
    );
  }

  // ── Projects List ─────────────────────────────────────────────
  Widget _buildProjectsList(String userId, BuildContext context,
      Color cardColor, Color textColor, Color textSecondary, bool isDark) {
    return StreamBuilder<List<CalculationResult>>(
      stream: ProjectService().userProjectsStream(userId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final projects = snapshot.data ?? [];
        if (projects.isEmpty) {
          return _buildEmpty(context, cardColor, textColor, textSecondary, isDark);
        }
        final shown = projects.length > 5 ? projects.sublist(0, 5) : projects;
        return Column(
          children: shown
              .map((p) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _ProjectCard(
                        result: p,
                        cardColor: cardColor,
                        textColor: textColor,
                        textSecondary: textSecondary,
                        isDark: isDark),
                  ))
              .toList(),
        );
      },
    );
  }

  Widget _buildEmpty(BuildContext context, Color cardColor, Color textColor,
          Color textSecondary, bool isDark) =>
      Container(
        padding: const EdgeInsets.all(32),
        width: double.infinity,
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color: isDark ? const Color(0xFF1E3A5F) : const Color(0xFFD0DCE8)),
        ),
        child: Column(
          children: [
            const Icon(Icons.folder_open_rounded, size: 50, color: _lightBlue),
            const SizedBox(height: 16),
            Text(AppLocalizations.of(context)!.noProjectsYet,
                style: GoogleFonts.cairo(
                    color: textColor,
                    fontSize: 16,
                    fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(AppLocalizations.of(context)!.startCalculation,
                style: GoogleFonts.cairo(
                    color: textSecondary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600)),
          ],
        ),
      );

  // ── عرض قائمة الموردين ──────────────────────────────────────────
  void _showSuppliersSheet(
      BuildContext context, bool isDark, Color cardColor, Color textColor) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF0A0E1A) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: textColor.withOpacity(0.2),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            Text(AppLocalizations.of(context)!.approvedSuppliers,
                style: GoogleFonts.cairo(
                    color: textColor,
                    fontSize: 18,
                    fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            Expanded(
              child: StreamBuilder<List<dynamic>>(
                // Temporarily using generalized casting since AppUser needs model import
                stream: SupplierService().getActiveSuppliersStream(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final suppliers = snapshot.data ?? [];
                  if (suppliers.isEmpty) {
                    return Center(
                      child: Text(AppLocalizations.of(context)!.noActiveSuppliers,
                          style: GoogleFonts.cairo(
                              color: textColor.withOpacity(0.5))),
                    );
                  }
                  return ListView.builder(
                    itemCount: suppliers.length,
                    itemBuilder: (ctx, i) {
                      final s = suppliers[i];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: cardColor,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                              color: isDark
                                  ? const Color(0xFF1E3A5F)
                                  : const Color(0xFFD0DCE8)),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: _lightBlue.withOpacity(0.2),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(Icons.store_rounded,
                                  color: _darkBlue, size: 22),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(s.fullName,
                                  style: GoogleFonts.cairo(
                                      color: textColor,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14)),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickCard {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _QuickCard(
      {required this.icon,
      required this.label,
      required this.color,
      required this.onTap});
}

class _ProjectCard extends StatelessWidget {
  final CalculationResult result;
  final Color cardColor;
  final Color textColor;
  final Color textSecondary;
  final bool isDark;

  const _ProjectCard({
    required this.result,
    required this.cardColor,
    required this.textColor,
    required this.textSecondary,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final grade = result.concreteGrade;
    return GestureDetector(
      onTap: () => Navigator.push(context,
          MaterialPageRoute(builder: (_) => ResultScreen(result: result))),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color: isDark ? const Color(0xFF1E3A5F) : const Color(0xFFD0DCE8)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(isDark ? 0.2 : 0.02),
              blurRadius: 10,
              offset: const Offset(0, 4),
            )
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                  gradient: const LinearGradient(
                      colors: [_darkBlue, _lightBlue],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight),
                  borderRadius: BorderRadius.circular(12)),
              child: Center(
                  child: Text(grade.label,
                      style: GoogleFonts.cairo(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w900))),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(result.projectName,
                      style: GoogleFonts.cairo(
                          color: textColor,
                          fontSize: 15,
                          fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text(
                      '${result.quantities.concreteWithWaste} م³ • ${result.quantities.cementBags.ceil()} كيس • ${result.quantities.steelTons} طن',
                      style: GoogleFonts.cairo(
                          color: textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios_rounded,
                color: textSecondary.withOpacity(0.5), size: 16),
          ],
        ),
      ),
    );
  }
}
