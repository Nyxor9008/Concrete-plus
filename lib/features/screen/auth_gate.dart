// ============================================================
// auth_gate.dart
// Reference:
//   - Firebase auth state: https://firebase.flutter.dev/docs/auth/usage
// ============================================================

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tiez/features/home/home_screen.dart';
import 'package:tiez/features/supplier/supplier_dashboard_screen.dart';
import '../../core/utils/app_theme.dart';
import '../../core/widgets/auth_widgets.dart';
import '../../data/models/app_user.dart';
import '../../data/services/auth_service.dart';

import 'login_screen.dart';
import 'admin_users_screen.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AppUser?>(
      stream: AuthService().authStateChanges,
      builder: (context, snapshot) {
        // ── جاري التحميل ─────────────────────────────────────
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const _SplashScreen();
        }

        final user = snapshot.data;

        // ── غير مسجل دخول ────────────────────────────────────
        if (user == null) return const LoginScreen();

        // ── تحقق من حالة المورد أولاً ────────────────────────
        if (user.isSupplier) {
          switch (user.supplierStatus) {
            case SupplierStatus.pending:
            case null:
              return _SupplierPendingScreen(userName: user.fullName);
            case SupplierStatus.rejected:
              return _SupplierRejectedScreen(userName: user.fullName);
            case SupplierStatus.suspended:
              return _SuspendedScreen(userName: user.fullName);
            case SupplierStatus.active:
              // ✅ مورد نشط — يكمل للأسفل
              break;
          }
        }

        // ── حساب موقوف ───────────────────────────────────────
        if (!user.isActive && !user.isSupplier) {
          return _SuspendedScreen(userName: user.fullName);
        }

        // ── توجيه حسب الدور ──────────────────────────────────
        switch (user.role) {
          case UserRole.admin:
            return const AdminUsersScreen();
          case UserRole.supplier:
            // ✅ المورد المفعّل يُوجَّه إلى لوحة التحكم الخاصة به
            return const SupplierDashboardScreen();
          case UserRole.client:
            // TODO: استبدل بشاشة المستخدم الحقيقية في Sprint 2
            return HomeScreen();
        }
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Splash
// ─────────────────────────────────────────────────────────────
class _SplashScreen extends StatelessWidget {
  const _SplashScreen();
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surface,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AppLogo(size: 80),
            const SizedBox(height: 32),
            const CircularProgressIndicator(color: AppTheme.primary),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Supplier Pending — ينتظر موافقة المدير
// ─────────────────────────────────────────────────────────────
class _SupplierPendingScreen extends StatelessWidget {
  final String userName;
  const _SupplierPendingScreen({required this.userName});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppTheme.surface,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // أيقونة الانتظار
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    color: Colors.amber.shade50,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.amber.shade300, width: 2),
                  ),
                  child: const Center(
                    child: Text('⏳', style: TextStyle(fontSize: 48)),
                  ),
                ),
                const SizedBox(height: 32),

                Text(
                  'مرحباً $userName',
                  style: GoogleFonts.cairo(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),

                Text(
                  'طلبك قيد المراجعة',
                  style: GoogleFonts.cairo(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Colors.amber.shade800,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),

                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade50,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.amber.shade200),
                  ),
                  child: Text(
                    'تم استلام طلب تسجيلك كمورد بنجاح.\n'
                    'سيقوم المدير بمراجعة طلبك والموافقة عليه قريباً.\n'
                    'سيتم إشعارك فور تفعيل حسابك.',
                    style: GoogleFonts.cairo(
                      fontSize: 14,
                      color: Colors.amber.shade900,
                      height: 1.8,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 40),

                // SecondaryButton(
                //   label: 'تسجيل الخروج',
                //   onPressed: () => AuthService().signOut(),
                //   color: AppTheme.textSecondary,
                // ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Supplier Rejected — تم رفض الطلب
// ─────────────────────────────────────────────────────────────
class _SupplierRejectedScreen extends StatelessWidget {
  final String userName;
  const _SupplierRejectedScreen({required this.userName});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppTheme.surface,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    color: AppTheme.error.withOpacity(0.08),
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: AppTheme.error.withOpacity(0.3), width: 2),
                  ),
                  child: const Center(
                    child: Text('❌', style: TextStyle(fontSize: 48)),
                  ),
                ),
                const SizedBox(height: 32),
                Text(
                  'عذراً $userName',
                  style: GoogleFonts.cairo(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  'تم رفض طلبك',
                  style: GoogleFonts.cairo(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.error,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.error.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.error.withOpacity(0.2)),
                  ),
                  child: Text(
                    'للأسف تم رفض طلب تسجيلك كمورد.\n'
                    'للاستفسار تواصل مع الإدارة.',
                    style: GoogleFonts.cairo(
                      fontSize: 14,
                      color: AppTheme.error.withOpacity(0.8),
                      height: 1.8,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 40),
                SecondaryButton(
                  label: 'تسجيل الخروج',
                  onPressed: () => AuthService().signOut(),
                  color: AppTheme.error,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Suspended — حساب موقوف
// ─────────────────────────────────────────────────────────────
class _SuspendedScreen extends StatelessWidget {
  final String userName;
  const _SuspendedScreen({required this.userName});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppTheme.surface,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.grey.shade300, width: 2),
                  ),
                  child: const Center(
                    child: Text('🚫', style: TextStyle(fontSize: 48)),
                  ),
                ),
                const SizedBox(height: 32),
                Text(
                  'تم إيقاف حسابك',
                  style: GoogleFonts.cairo(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  'تواصل مع الإدارة للمزيد من المعلومات.',
                  style: GoogleFonts.cairo(
                    fontSize: 14,
                    color: AppTheme.textSecondary,
                    height: 1.8,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 40),
                SecondaryButton(
                  label: 'تسجيل الخروج',
                  onPressed: () => AuthService().signOut(),
                  color: AppTheme.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

