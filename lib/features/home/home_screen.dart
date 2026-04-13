// ============================================================
// home_screen.dart  ✅ ألوان محسّنة — بدون FAB
// ============================================================
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/utils/app_theme.dart';
import '../../data/models/calculation_result.dart';
import '../../data/services/notification_service_db.dart';
import '../../data/services/project_service.dart';
import '../../providers/auth_provider.dart';
import '../calculator/calc_screen.dart';
import '../calculator/result_screen.dart';
import '../orders/client_orders_screen.dart';
import 'notification_screen.dart';
import '../profile/profile_screen.dart';
import 'package:tiez/data/models/concrete_grade.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _unreadCount = 0;
  StreamSubscription? _notifSub;

  @override
  void initState() {
    super.initState();
    _listenToUnreadCount();
  }

  void _listenToUnreadCount() {
    final userId = Provider.of<AuthProvider>(context, listen: false).user?.uid ?? '';
    if (userId.isEmpty) return;
    _notifSub = NotificationServiceDB().unreadCountStream(userId).listen((count) {
      if (mounted) setState(() => _unreadCount = count);
    });
  }

  @override
  void dispose() {
    _notifSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = Provider.of<AuthProvider>(context).user;
    final theme = Theme.of(context);
    final primaryColor = theme.textTheme.bodyLarge?.color ?? Colors.white;

    if (user == null) {
      return Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        body: const Center(child: CircularProgressIndicator(color: AppTheme.accent)),
      );
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        body: SafeArea(
          child: Column(children: [
            _buildTopBar(context, user, theme, primaryColor),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  _buildWelcomeBanner(context, user),
                  _buildQuickStats(user.uid, primaryColor),
                  const SizedBox(height: 20),
                  _buildSectionTitle('الوصول السريع', primaryColor),
                  _buildQuickAccess(context, primaryColor),
                  const SizedBox(height: 20),
                  _buildSectionTitle('مشاريعي الأخيرة', primaryColor),
                  _buildProjectsList(user.uid, context, theme, primaryColor),
                  const SizedBox(height: 20),
                ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  // ── Top Bar ───────────────────────────────────────────────────
  Widget _buildTopBar(BuildContext context, user, ThemeData theme, Color primaryColor) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
      child: Row(children: [
        GestureDetector(
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen())),
          child: Row(children: [
            Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(colors: [
                  AppTheme.accent.withOpacity(0.8),
                  AppTheme.primary,
                ]),
                boxShadow: [BoxShadow(color: AppTheme.accent.withOpacity(0.3), blurRadius: 10)],
              ),
              child: user.photoUrl != null
                  ? ClipOval(child: Image.network(user.photoUrl!, fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _avatarLetter(user.fullName)))
                  : _avatarLetter(user.fullName),
            ),
            const SizedBox(width: 10),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('أهلاً،', style: GoogleFonts.cairo(color: primaryColor.withOpacity(0.5), fontSize: 11)),
              Text(user.fullName.split(' ').first,
                  style: GoogleFonts.cairo(color: primaryColor, fontSize: 15, fontWeight: FontWeight.w700)),
            ]),
          ]),
        ),
        const Spacer(),
        GestureDetector(
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationScreen())),
          child: Stack(clipBehavior: Clip.none, children: [
            Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                color: theme.cardColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: theme.dividerColor),
              ),
              child: Icon(Icons.notifications_outlined, color: primaryColor.withOpacity(0.7), size: 20),
            ),
            if (_unreadCount > 0)
              Positioned(
                top: -3, left: -3,
                child: Container(
                  width: 18, height: 18,
                  decoration: const BoxDecoration(color: AppTheme.error, shape: BoxShape.circle),
                  child: Center(child: Text('$_unreadCount',
                      style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold))),
                ),
              ),
          ]),
        ),
      ]),
    );
  }

  Widget _avatarLetter(String name) => Center(child: Text(
    name.isNotEmpty ? name[0].toUpperCase() : '؟',
    style: GoogleFonts.cairo(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)));

  // ── Welcome Banner ────────────────────────────────────────────
  Widget _buildWelcomeBanner(BuildContext context, user) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: GestureDetector(
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CalcScreen())),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: LinearGradient(
              colors: Theme.of(context).brightness == Brightness.dark
                  ? [const Color(0xFF161B22), const Color(0xFF0D1117)]
                  : [AppTheme.primary, AppTheme.primaryLight],
              begin: Alignment.topRight, end: Alignment.bottomLeft,
            ),
            border: Border.all(
              color: Theme.of(context).brightness == Brightness.dark
                  ? const Color(0xFF161B22)
                  : AppTheme.primaryLight.withOpacity(0.5),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(Theme.of(context).brightness == Brightness.dark ? 0.4 : 0.1),
                blurRadius: 24,
                offset: const Offset(0, 8),
              )
            ],
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.accent.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.accent.withOpacity(0.3)),
                ),
                child: const Icon(Icons.calculate_rounded, color: AppTheme.accent, size: 22),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? const Color(0xFF0D1117).withOpacity(0.5)
                      : Colors.white.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppTheme.accent.withOpacity(0.25)),
                ),
                child: Text('ACI 211.1', style: GoogleFonts.cairo(color: AppTheme.accent, fontSize: 10, fontWeight: FontWeight.w700)),
              ),
            ]),
            const SizedBox(height: 18),
            Text('حاسبة الخرسانة', style: GoogleFonts.cairo(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text('احسب الكميات الدقيقة وقارن أسعار الموردين فوراً',
                style: GoogleFonts.cairo(color: Colors.white.withOpacity(0.7), fontSize: 12, height: 1.5)),
            const SizedBox(height: 16),
            Row(children: [
              _chip('18 عنصر'),
              const SizedBox(width: 8),
              _chip('C15 → C50'),
              const SizedBox(width: 8),
              _chip('ACI 318'),
            ]),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 13),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [AppTheme.accent, Color(0xFFF5A623)]),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [BoxShadow(color: AppTheme.accent.withOpacity(0.35), blurRadius: 12, offset: const Offset(0, 4))],
              ),
              child: Center(child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.calculate_rounded, color: Colors.white, size: 18),
                const SizedBox(width: 8),
                Text('ابدأ الحساب الآن', style: GoogleFonts.cairo(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700)),
              ])),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _chip(String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: Colors.white.withOpacity(0.06),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: Colors.white.withOpacity(0.1)),
    ),
    child: Text(label, style: GoogleFonts.cairo(color: Colors.white54, fontSize: 10)),
  );

  // ── Quick Stats ───────────────────────────────────────────────
  Widget _buildQuickStats(String userId, Color primaryColor) {
    return StreamBuilder<List<CalculationResult>>(
      stream: ProjectService().userProjectsStream(userId),
      builder: (context, snapshot) {
        final count = snapshot.data?.length ?? 0;
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
          child: Row(children: [
            _statTile('📁', '$count', 'مشروع', const Color(0xFFE8A020), primaryColor),
            const SizedBox(width: 10),
            _statTile('🏗️', '18', 'عنصر إنشائي', const Color(0xFF4A9EFF), primaryColor),
            const SizedBox(width: 10),
            _statTile('📐', '8', 'درجة خرسانة', const Color(0xFF4CAF50), primaryColor),
          ]),
        );
      },
    );
  }

  Widget _statTile(String icon, String value, String label, Color color, Color primaryColor) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        color: color.withOpacity(0.07),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.18)),
      ),
      child: Column(children: [
        Text(icon, style: const TextStyle(fontSize: 20)),
        const SizedBox(height: 5),
        Text(value, style: GoogleFonts.cairo(color: color, fontSize: 19, fontWeight: FontWeight.w800)),
        Text(label, style: GoogleFonts.cairo(color: primaryColor.withOpacity(0.5), fontSize: 9), textAlign: TextAlign.center),
      ]),
    ),
  );

  Widget _buildSectionTitle(String title, Color primaryColor) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
    child: Text(title, style: GoogleFonts.cairo(color: primaryColor, fontSize: 16, fontWeight: FontWeight.w700)),
  );

  // ── Quick Access ──────────────────────────────────────────────
  Widget _buildQuickAccess(BuildContext context, Color primaryColor) {
    final cards = [
      _QuickCard(icon: Icons.assignment_outlined, label: 'طلباتي',
          color: const Color(0xFF2E7D32), onTap: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const ClientOrdersScreen()))),
      _QuickCard(icon: Icons.store_outlined, label: 'الموردون',
          color: const Color(0xFF1565C0), onTap: () {}),
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(children: cards.map((c) => Expanded(child: _buildQuickCard(c, context, primaryColor))).toList()
          .expand((e) => [e, const SizedBox(width: 12)]).toList()..removeLast()),
    );
  }

  Widget _buildQuickCard(_QuickCard c, BuildContext context, Color primaryColor) {
    return GestureDetector(
      onTap: c.onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: c.color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: c.color.withOpacity(0.25)),
        ),
        child: Row(children: [
          Container(
            width: 38, height: 38,
            decoration: BoxDecoration(color: c.color.withOpacity(0.15), borderRadius: BorderRadius.circular(10)),
            child: Icon(c.icon, color: c.color, size: 20),
          ),
          const SizedBox(width: 12),
          Text(c.label, style: GoogleFonts.cairo(color: primaryColor, fontSize: 13, fontWeight: FontWeight.w700)),
        ]),
      ),
    );
  }

  // ── Projects List ─────────────────────────────────────────────
  Widget _buildProjectsList(String userId, BuildContext context, ThemeData theme, Color primaryColor) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: StreamBuilder<List<CalculationResult>>(
        stream: ProjectService().userProjectsStream(userId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: AppTheme.accent, strokeWidth: 2));
          }
          final projects = snapshot.data ?? [];
          if (projects.isEmpty) return _buildEmpty(context, theme, primaryColor);
          final shown = projects.length > 5 ? projects.sublist(0, 5) : projects;
          return Column(children: shown.map((p) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _ProjectCard(result: p, theme: theme, primaryColor: primaryColor),
          )).toList());
        },
      ),
    );
  }

  Widget _buildEmpty(BuildContext context, ThemeData theme, Color primaryColor) => Container(
    padding: const EdgeInsets.all(32),
    decoration: BoxDecoration(
      color: theme.cardColor,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: theme.dividerColor),
    ),
    child: Column(children: [
      const Text('📋', style: TextStyle(fontSize: 44)),
      const SizedBox(height: 10),
      Text('لا توجد مشاريع بعد', style: GoogleFonts.cairo(color: primaryColor, fontSize: 15, fontWeight: FontWeight.w600)),
      const SizedBox(height: 4),
      Text('اضغط زر الحاسبة 🧮 للبدء', style: GoogleFonts.cairo(color: primaryColor.withOpacity(0.5), fontSize: 12)),
    ]),
  );
}

class _QuickCard {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _QuickCard({required this.icon, required this.label, required this.color, required this.onTap});
}

class _ProjectCard extends StatelessWidget {
  final CalculationResult result;
  final ThemeData theme;
  final Color primaryColor;
  const _ProjectCard({required this.result, required this.theme, required this.primaryColor});
  @override
  Widget build(BuildContext context) {
    final grade = result.concreteGrade;
    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ResultScreen(result: result))),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: theme.dividerColor),
        ),
        child: Row(children: [
          Container(
            width: 42, height: 42,
            decoration: BoxDecoration(color: grade.color.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
            child: Center(child: Text(grade.label,
                style: GoogleFonts.cairo(color: grade.color, fontSize: 10, fontWeight: FontWeight.w800))),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(result.projectName,
                style: GoogleFonts.cairo(color: primaryColor, fontSize: 13, fontWeight: FontWeight.w600)),
            Text('${result.quantities.concreteWithWaste} م³ • ${result.quantities.cementBags.ceil()} كيس • ${result.quantities.steelTons} طن',
                style: GoogleFonts.cairo(color: primaryColor.withOpacity(0.5), fontSize: 11)),
          ])),
          Icon(Icons.arrow_back_ios_rounded, color: primaryColor.withOpacity(0.3), size: 13),
        ]),
      ),
    );
  }
}
