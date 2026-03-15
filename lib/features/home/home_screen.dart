//الشاشة الرئيسية
// ============================================================
// home_screen.dart
// Main home screen for clients — dark industrial theme
// ============================================================

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:tiez/data/models/concrete_grade.dart';
import 'package:tiez/data/models/structural_element.dart';
import '../../core/utils/app_theme.dart';
import '../../data/models/calculation_result.dart';
import '../../data/services/auth_service.dart';
import '../../data/services/notification_service_db.dart'; // ✅ جديد
import '../../data/services/project_service.dart';
import '../../providers/auth_provider.dart';
import '../calculator/calc_screen.dart';
import '../calculator/result_screen.dart';
import '../orders/client_orders_screen.dart';
import 'notification_screen.dart';

// ✅ تحويل إلى StatefulWidget لمراقبة عدد الإشعارات
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // عدد الإشعارات غير المقروءة
  int _unreadCount = 0;
  StreamSubscription? _notifSub;

  @override
  void initState() {
    super.initState();
    _listenToUnreadCount();
  }

  // ✅ الاستماع لعدد الإشعارات غير المقروءة بشكل مستمر
  void _listenToUnreadCount() {
    final userId = Provider.of<AuthProvider>(context, listen: false)
        .user?.uid ?? '';
    if (userId.isEmpty) return;
    _notifSub = NotificationServiceDB()
        .unreadCountStream(userId)
        .listen((count) {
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
    if (user == null) {
      return const Scaffold(
        backgroundColor: Color(0xFF0D1117),
        body: Center(
            child: CircularProgressIndicator(color: Color(0xFFE8A020))),
      );
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFF0D1117),
        body: SafeArea(
          child: Column(
            children: [
              _buildTopBar(context, user.fullName),
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildHeroCard(context),
                      _buildQuickStats(user.uid),
                      _buildOrdersCard(context), // نظام الطلبات
                      _buildProjectsList(user.uid, context),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        floatingActionButton: _buildFAB(context),
      ),
    );
  }

  // ── Top Bar ───────────────────────────────────────────────────
  Widget _buildTopBar(BuildContext context, String name) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('مرحباً،',
                  style: GoogleFonts.cairo(
                    color: Colors.white.withOpacity(0.5),
                    fontSize: 13,
                  )),
              Text(name,
                  style: GoogleFonts.cairo(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  )),
            ],
          ),
          const Spacer(),
          // ✅ أيقونة الإشعارات مع Badge عدد غير المقروء
          GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => const NotificationScreen()),
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.07),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: const Icon(Icons.notifications_outlined,
                      color: Colors.white, size: 20),
                ),
                // ✅ Badge — يظهر فقط إذا كان هناك إشعارات غير مقروءة
                if (_unreadCount > 0)
                  Positioned(
                    top: -4,
                    left: -4,
                    child: Container(
                      constraints: const BoxConstraints(
                          minWidth: 18, minHeight: 18),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 4, vertical: 1),
                      decoration: BoxDecoration(
                        color: AppTheme.error,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color: const Color(0xFF0D1117), width: 1.5),
                      ),
                      child: Text(
                        _unreadCount > 99 ? '99+' : '$_unreadCount',
                        style: GoogleFonts.cairo(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          // Avatar / logout
          // GestureDetector(
          //   onTap: () => AuthService().signOut(),
          //   child: Container(
          //     width: 42, height: 42,
          //     decoration: BoxDecoration(
          //       gradient: const LinearGradient(
          //         colors: [AppTheme.primary, AppTheme.primaryLight],
          //       ),
          //       borderRadius: BorderRadius.circular(13),
          //     ),
          //     child: const Icon(Icons.logout_rounded,
          //         color: Colors.white, size: 18),
          //   ),
          // ),
          GestureDetector(
            onTap: () async {
              await AuthService().signOut();
              if (context.mounted) {
                Navigator.pushNamedAndRemoveUntil(
                    context, '/login', (_) => false);
              }
            },
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [AppTheme.primary,AppTheme.primaryLight]),
                borderRadius: BorderRadius.circular(13),

              ),
              child: const Icon(Icons.logout_rounded,
                  color: Colors.white, size: 18),
            ),
          )
        ],
      ),
    );
  }

  // ── Hero Card ─────────────────────────────────────────────────
  Widget _buildHeroCard(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: GestureDetector(
        onTap: () => Navigator.push(
            context, MaterialPageRoute(builder: (_) => const CalcScreen())),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF1A3A5C), Color(0xFF0D2137)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
            border:
                Border.all(color: AppTheme.accent.withOpacity(0.4), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primary.withOpacity(0.5),
                blurRadius: 40,
                offset: const Offset(0, 12),
              ),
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
                      color: AppTheme.accent.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.calculate_rounded,
                        color: AppTheme.accent, size: 24),
                  ),
                  const Spacer(),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppTheme.accent.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(20),
                      border:
                          Border.all(color: AppTheme.accent.withOpacity(0.4)),
                    ),
                    child: Text('ACI 211.1',
                        style: GoogleFonts.cairo(
                          color: AppTheme.accent,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        )),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Text('حاسبة الخرسانة',
                  style: GoogleFonts.cairo(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                  )),
              const SizedBox(height: 6),
              Text(
                  'احسب الكميات الدقيقة لأي عنصر إنشائي\nوقارن أسعار الموردين فوراً',
                  style: GoogleFonts.cairo(
                    color: Colors.white.withOpacity(0.5),
                    fontSize: 13,
                    height: 1.5,
                  )),
              const SizedBox(height: 20),
              Row(
                children: [
                  _HeroChip(label: '18 عنصر إنشائي'),
                  const SizedBox(width: 8),
                  _HeroChip(label: 'C15 → C50'),
                  const SizedBox(width: 8),
                  _HeroChip(label: 'ACI 318'),
                ],
              ),
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppTheme.accent, Color(0xFFFFB347)],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.accent.withOpacity(0.4),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Center(
                  child: Text('ابدأ الحساب الآن ←',
                      style: GoogleFonts.cairo(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      )),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Quick Stats ───────────────────────────────────────────────
  Widget _buildQuickStats(String userId) {
    return StreamBuilder<List<CalculationResult>>(
      stream: ProjectService().userProjectsStream(userId),
      builder: (context, snapshot) {
        final count = snapshot.data?.length ?? 0;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              _StatCard(
                icon: '📁',
                value: '$count',
                label: 'مشروع محفوظ',
                color: AppTheme.accent,
              ),
              const SizedBox(width: 12),
              _StatCard(
                icon: '🏗️',
                value: '18',
                label: 'عنصر إنشائي',
                color: AppTheme.primaryLight,
              ),
              const SizedBox(width: 12),
              _StatCard(
                icon: '📐',
                value: '8',
                label: 'درجة خرسانة',
                color: const Color(0xFF2E7D32),
              ),
            ],
          ),
        );
      },
    );
  }

  // ── Projects List ─────────────────────────────────────────────
  Widget _buildProjectsList(String userId, BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('مشاريعي الأخيرة',
                  style: GoogleFonts.cairo(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  )),
              const Spacer(),
              Text('عرض الكل',
                  style: GoogleFonts.cairo(
                    color: AppTheme.accent,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  )),
            ],
          ),
          const SizedBox(height: 16),
          StreamBuilder<List<CalculationResult>>(
            stream: ProjectService().userProjectsStream(userId),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                    child: CircularProgressIndicator(
                        color: AppTheme.accent, strokeWidth: 2));
              }
              final projects = snapshot.data ?? [];
              if (projects.isEmpty) {
                return _buildEmptyProjects(context);
              }
              return ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: projects.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (_, i) => _ProjectCard(result: projects[i]),
              );
            },
          ),
        ],
      ),
    );
  }

  // ── بطاقة الوصول السريع لنظام الطلبات ────────────────────
  Widget _buildOrdersCard(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: GestureDetector(
        onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => const ClientOrdersScreen())),
        child: Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 20),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                const Color(0xFF2E7D32).withOpacity(0.2),
                const Color(0xFF1B5E20).withOpacity(0.1),
              ],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
                color: const Color(0xFF2E7D32).withOpacity(0.3)),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFF2E7D32).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.assignment_outlined,
                    color: Color(0xFF66BB6A), size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('طلباتي',
                        style: GoogleFonts.cairo(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        )),
                    Text('تتبع طلبات المقاولات والخلاطة',
                        style: GoogleFonts.cairo(
                          color: Colors.white.withOpacity(0.4),
                          fontSize: 11,
                        )),
                  ],
                ),
              ),
              Icon(Icons.arrow_back_ios_rounded,
                  color: Colors.white.withOpacity(0.3), size: 14),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyProjects(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.03),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: Colors.white.withOpacity(0.06), style: BorderStyle.solid),
      ),
      child: Column(
        children: [
          Text('📋', style: const TextStyle(fontSize: 48)),
          const SizedBox(height: 12),
          Text('لا توجد مشاريع بعد',
              style: GoogleFonts.cairo(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              )),
          const SizedBox(height: 6),
          Text('ابدأ أول حساب لك الآن',
              style: GoogleFonts.cairo(
                color: Colors.white.withOpacity(0.4),
                fontSize: 13,
              )),
          const SizedBox(height: 16),
          GestureDetector(
            onTap: () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => const CalcScreen())),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              decoration: BoxDecoration(
                color: AppTheme.accent.withOpacity(0.15),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.accent.withOpacity(0.4)),
              ),
              child: Text('ابدأ الحساب ←',
                  style: GoogleFonts.cairo(
                    color: AppTheme.accent,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  )),
            ),
          ),
        ],
      ),
    );
  }

  // ── FAB ───────────────────────────────────────────────────────
  Widget _buildFAB(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(
          context, MaterialPageRoute(builder: (_) => const CalcScreen())),
      child: Container(
        width: 60,
        height: 60,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppTheme.accent, Color(0xFFFFB347)],
          ),
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: AppTheme.accent.withOpacity(0.5),
              blurRadius: 20,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: const Icon(Icons.add_rounded, color: Colors.white, size: 30),
      ),
    );
  }
}

// ── Hero Chip ─────────────────────────────────────────────────
class _HeroChip extends StatelessWidget {
  final String label;
  const _HeroChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.08),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(label,
          style: GoogleFonts.cairo(
            color: Colors.white.withOpacity(0.7),
            fontSize: 10,
          )),
    );
  }
}

// ── Stat Card ─────────────────────────────────────────────────
class _StatCard extends StatelessWidget {
  final String icon, value, label;
  final Color color;
  const _StatCard(
      {required this.icon,
      required this.value,
      required this.label,
      required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Column(
          children: [
            Text(icon, style: const TextStyle(fontSize: 20)),
            const SizedBox(height: 6),
            Text(value,
                style: GoogleFonts.cairo(
                  color: color,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                )),
            Text(label,
                style: GoogleFonts.cairo(
                  color: Colors.white.withOpacity(0.5),
                  fontSize: 10,
                ),
                textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

// ── Project Card ──────────────────────────────────────────────
class _ProjectCard extends StatelessWidget {
  final CalculationResult result;
  const _ProjectCard({required this.result});

  @override
  Widget build(BuildContext context) {
    final grade = result.concreteGrade;
    return GestureDetector(
      onTap: () => Navigator.push(context,
          MaterialPageRoute(builder: (_) => ResultScreen(result: result))),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.04),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withOpacity(0.08)),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: grade.color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Text(grade.label,
                    style: GoogleFonts.cairo(
                      color: grade.color,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    )),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(result.elementType.label,
                      style: GoogleFonts.cairo(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      )),
                  Text(
                    '${result.quantities.concreteWithWaste} م³ • '
                    '${result.quantities.cementBags.ceil()} كيس • '
                    '${result.quantities.steelTons} طن حديد',
                    style: GoogleFonts.cairo(
                      color: Colors.white.withOpacity(0.4),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_back_ios_rounded,
                color: Colors.white38, size: 14),
          ],
        ),
      ),
    );
  }
}
