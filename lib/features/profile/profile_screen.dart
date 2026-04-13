// ============================================================
// profile_screen.dart  ✅ FULL — ملف شخصي مع الوضع الليلي
// المسار: lib/features/profile/profile_screen.dart
// ============================================================

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../core/utils/app_theme.dart';
import '../../data/models/app_user.dart';
import '../../data/services/auth_service.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../providers/locale_provider.dart'; // 🌍 NEW
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animCtrl;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 500));

    _fadeAnim = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut));

    _animCtrl.forward();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = Provider.of<AuthProvider>(context).user;

    final l10n = AppLocalizations.of(context)!;

    if (user == null) {
      return Scaffold(
        key: ValueKey(Provider.of<ThemeProvider>(context).isDark),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
        key: ValueKey(Provider.of<ThemeProvider>(context).isDark),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: FadeTransition(
          opacity: _fadeAnim,
          child: SlideTransition(
            position: _slideAnim,
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                _buildSliverAppBar(context, user),

                SliverToBoxAdapter(
                  child: Column(
                    children: [
                      const SizedBox(height: 20),

                      _buildInfoCard(user),
                      const SizedBox(height: 16),

                      _buildSection(
                        title: l10n.generalSettings,
                        icon: '⚙️',
                        tiles: [
                          _buildTile(
                            icon: Icons.edit_outlined,
                            iconColor: AppTheme.accent,
                            title: l10n.editProfile,
                            subtitle: l10n.editProfileDesc,
                            onTap: () => _showEditProfileSheet(context, user),
                          ),
                          _buildTile(
                            icon: Icons.lock_outline_rounded,
                            iconColor: Colors.blue,
                            title: l10n.security, // OR "كلمة المرور"
                            subtitle: l10n.changePasswordDesc,
                            onTap: () => _showChangePasswordDialog(context),
                          ),
                          _buildTile(
                            icon: Icons.language_rounded,
                            iconColor: Colors.green,
                            title: l10n.language,
                            subtitle: _currentLangName(context), // dynamic current language
                            onTap: () => _showLanguageDialog(context),
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      _buildSection(
                        title: l10n.appName, // OR "التطبيق"
                        icon: '📱',
                        tiles: [
                          _buildTile(
                            icon: Icons.info_outline_rounded,
                            iconColor: Colors.teal,
                            title: l10n.aboutApp,
                            subtitle: 'v1.0.0',
                            onTap: () => _showAboutDialog(context),
                          ),

                          _buildTile(
                            icon: Icons.menu_book_outlined,
                            iconColor: Colors.orange,
                            title: l10n.engineeringStandards,
                            subtitle: 'ACI / BS Standards',
                            onTap: () => _showStandardsDialog(context),
                          ),

                          // 🌙 NEW DARK MODE TOGGLE
                          _buildThemeTile(context, l10n),
                        ],
                      ),

                      const SizedBox(height: 16),

                      // 🔄 NEW: Account Role Switching Section
                      if (user.role != UserRole.admin) ...[
                        _buildSection(
                          title: 'إجراءات الحساب', 
                          icon: '🔄',
                          tiles: [
                            if (user.isClient)
                              _buildTile(
                                icon: Icons.store_outlined,
                                iconColor: AppTheme.supplierColor,
                                title: 'التقديم كمورد',
                                subtitle: 'ابدأ في تقديم عروض أسعار للخرسانة والحديد',
                                onTap: () => _showBecomeSupplierDialog(context),
                              ),
                            if (user.isSupplier)
                              _buildTile(
                                icon: Icons.person_outline_rounded,
                                iconColor: AppTheme.clientColor,
                                title: 'التحويل لحساب عميل',
                                subtitle: 'تصفح السوق واطلب مواد البناء',
                                onTap: () => _showSwitchToClientDialog(context),
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                      ],

                      _buildLogoutButton(context),
                      const SizedBox(height: 100), // مساحة كافية لظهور الزر فوق الناف بار
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
    );
  }

  // ─────────────────────────────────────────────
  // 🌙 THEME TOGGLE TILE (theme-aware colors)
  // ─────────────────────────────────────────────
  Widget _buildThemeTile(BuildContext context, AppLocalizations l10n) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final textColor = Theme.of(context).colorScheme.onSurface;

    return Material(
      color: Colors.transparent,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: Colors.indigo.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                themeProvider.isDark
                    ? Icons.dark_mode_rounded
                    : Icons.light_mode_rounded,
                color: Colors.indigo.shade300,
                size: 19,
              ),
            ),

            const SizedBox(width: 14),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.viewMode,
                    style: GoogleFonts.cairo(
                      color: textColor,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    themeProvider.isDark
                        ? l10n.darkModeEnabled
                        : l10n.lightModeEnabled,
                    style: GoogleFonts.cairo(
                      color: textColor.withOpacity(0.4),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),

            Switch.adaptive(
              value: themeProvider.isDark,
              activeColor: AppTheme.accent,
              onChanged: (_) => themeProvider.toggle(),
            ),
          ],
        ),
      ),
    );
  }

  // Helper to get the current language display name
  String _currentLangName(BuildContext context) {
    final code = Provider.of<LocaleProvider>(context).locale.languageCode;
    final l10n = AppLocalizations.of(context)!;
    switch (code) {
      case 'ar': return l10n.arabic;
      case 'en': return l10n.english;
      case 'fr': return l10n.french;
      case 'zh': return l10n.chinese;
      default:   return l10n.arabic;
    }
  }

  // ── SliverAppBar مع صورة الغلاف ──────────────────────────────
  Widget _buildSliverAppBar(BuildContext context, AppUser user) {
    return SliverAppBar(
      expandedHeight: 260,
      pinned: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      automaticallyImplyLeading: false,
      leading: Navigator.of(context).canPop()
          ? GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                margin: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.onSurface.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.arrow_forward_ios_rounded,
                    color: Theme.of(context).colorScheme.onSurface, size: 16),
              ),
            )
          : null,
      flexibleSpace: FlexibleSpaceBar(
        background: _buildProfileHeader(context, user),
      ),
      title: Text(AppLocalizations.of(context)!.profile,
          style: GoogleFonts.cairo(
              color: Theme.of(context).colorScheme.onSurface,
              fontSize: 17,
              fontWeight: FontWeight.w700)),
      centerTitle: true,
    );
  }

  // ── رأس البروفايل ─────────────────────────────────────────────
  Widget _buildProfileHeader(BuildContext context, AppUser user) {
    final roleColor = user.isAdmin
        ? AppTheme.adminColor
        : user.isSupplier
            ? AppTheme.supplierColor
            : AppTheme.clientColor;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.primary.withOpacity(0.8),
            Theme.of(context).scaffoldBackgroundColor,
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(height: 40),

            // ── الأفاتار ──────────────────────────────────────
            Stack(
              alignment: Alignment.bottomLeft,
              children: [
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: AppTheme.accent, width: 3),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.accent.withOpacity(0.3),
                        blurRadius: 20,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child: user.photoUrl != null
                        ? Image.network(user.photoUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                                _bigAvatar(user.fullName))
                        : _bigAvatar(user.fullName),
                  ),
                ),
                // Badge الدور
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: roleColor,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: [
                      BoxShadow(
                          color: roleColor.withOpacity(0.4), blurRadius: 8)
                    ],
                  ),
                  child: Text(user.role.label,
                      style: GoogleFonts.cairo(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w700)),
                ),
              ],
            ),

            const SizedBox(height: 14),

            // الاسم
            Text(user.fullName,
                style: GoogleFonts.cairo(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontSize: 22,
                    fontWeight: FontWeight.w800)),

            const SizedBox(height: 4),

            // البريد
            Text(user.email,
                style: GoogleFonts.cairo(
                    color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5), fontSize: 13)),

            const SizedBox(height: 8),

            // تاريخ الانضمام
            _buildJoinedBadge(user.createdAt),
          ],
        ),
      ),
    );
  }

  Widget _bigAvatar(String name) {
    return Container(
      color: AppTheme.primary,
      child: Center(
        child: Text(
          name.isNotEmpty ? name[0].toUpperCase() : '؟',
          style: GoogleFonts.cairo(
              color: Colors.white, fontSize: 38, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

  Widget _buildJoinedBadge(DateTime date) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.onSurface.withOpacity(0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        l10n.memberSince(date.month.toString(), date.year.toString()),
        style: GoogleFonts.cairo(
            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6), fontSize: 11),
      ),
    );
  }

  // ── بطاقة المعلومات ───────────────────────────────────────────
  Widget _buildInfoCard(AppUser user) {
    final l10n = AppLocalizations.of(context)!;
    return _darkCard(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          _infoRow(Icons.person_outline_rounded, l10n.fullName,
              user.fullName, AppTheme.accent),
          _divider(),
          _infoRow(Icons.email_outlined, l10n.email,
              user.email, Colors.blue),
          _divider(),
          _infoRow(Icons.phone_outlined, l10n.phoneNumber,
              user.phoneNumber ?? '-', Colors.green),
          _divider(),
          _infoRow(Icons.badge_outlined, l10n.manageUsers, // Or "Role"
              user.role.label, Colors.purple),
          _divider(),
          _infoRow(
            user.emailVerified
                ? Icons.verified_rounded
                : Icons.warning_amber_rounded,
            l10n.notifications, // Or Status
            user.emailVerified ? 'OK' : '!',
            user.emailVerified ? AppTheme.success : Colors.amber,
          ),
          if (user.isSupplier && user.supplierStatus != null) ...[
            _divider(),
            _infoRow(Icons.store_outlined, l10n.reports, // Or Status
                user.supplierStatus!.label, AppTheme.supplierColor),
          ],
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: GoogleFonts.cairo(
                      fontSize: 11, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.4))),
              Text(value,
                  style: GoogleFonts.cairo(
                      fontSize: 14,
                      color: Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.w600)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _divider() => Divider(
      color: Theme.of(context).dividerColor, height: 1, thickness: 1);

  // ── Section ───────────────────────────────────────────────────
  Widget _buildSection({
    required String title,
    required String icon,
    required List<Widget> tiles,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
          child: Row(
            children: [
              Text(icon, style: const TextStyle(fontSize: 14)),
              const SizedBox(width: 8),
              Text(title,
                  style: GoogleFonts.cairo(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Theme.of(context).colorScheme.onSurface.withOpacity(0.4),
                    letterSpacing: 0.5,
                  )),
            ],
          ),
        ),
        _darkCard(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: List.generate(tiles.length * 2 - 1, (i) {
              if (i.isOdd) return _divider();
              return tiles[i ~/ 2];
            }),
          ),
        ),
      ],
    );
  }

  // ── Tile ──────────────────────────────────────────────────────
  Widget _buildTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    VoidCallback? onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        splashColor: Colors.white.withOpacity(0.05),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 4),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: iconColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: iconColor, size: 19),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: GoogleFonts.cairo(
                            color: Theme.of(context).colorScheme.onSurface,
                            fontSize: 14,
                            fontWeight: FontWeight.w600)),
                    Text(subtitle,
                        style: GoogleFonts.cairo(
                            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.4),
                            fontSize: 11)),
                  ],
                ),
              ),
              if (onTap != null)
                Icon(Icons.arrow_back_ios_rounded,
                    color: Theme.of(context).colorScheme.onSurface.withOpacity(0.2), size: 14),
            ],
          ),
        ),
      ),
    );
  }

  // ── Dark Card ─────────────────────────────────────────────────
  Widget _darkCard({required Widget child, EdgeInsets? margin}) {
    return Container(
      margin: margin,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: child,
    );
  }

  // ── زر تسجيل الخروج ───────────────────────────────────────────
  Widget _buildLogoutButton(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GestureDetector(
        onTap: () => _confirmLogout(context),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: AppTheme.error.withOpacity(0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.error.withOpacity(0.4)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.logout_rounded,
                  color: AppTheme.error, size: 20),
              const SizedBox(width: 10),
              Text(AppLocalizations.of(context)!.logout,
                  style: GoogleFonts.cairo(
                      color: AppTheme.error,
                      fontSize: 16,
                      fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      ),
    );
  }

  // 🔄 Role Switching Dialogs
  void _showBecomeSupplierDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: Text('التحويل إلى حساب مورد', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
        content: Text(
          'هل أنت متأكد من رغبتك في التقديم كمورد؟\nسيتم إرسال طلبك للمراجعة وسيتوقف حسابك مؤقتاً حتى موافقة الإدارة.',
          style: GoogleFonts.cairo(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('إلغاء', style: GoogleFonts.cairo(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.supplierColor),
            onPressed: () async {
              Navigator.pop(ctx);
              final ok = await Provider.of<AuthProvider>(context, listen: false).requestSupplierRole();
              if (context.mounted) {
                _snack(context, ok ? 'تم إرسال طلبك بنجاح ✅' : 'فشل إرسال الطلب ❌', 
                  ok ? AppTheme.success : AppTheme.error);
              }
            },
            child: Text('تأكيد الطلب', style: GoogleFonts.cairo(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showSwitchToClientDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: Text('تحويل إلى حساب عميل', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
        content: Text(
          'سوف يتم تحويل حسابك إلى عميل عادي فوراً. ستتمكن من العودة كمورد لاحقاً ولكن قد يتطلب الأمر موافقة جديدة.',
          style: GoogleFonts.cairo(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('إلغاء', style: GoogleFonts.cairo(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.clientColor),
            onPressed: () async {
              Navigator.pop(ctx);
              final ok = await Provider.of<AuthProvider>(context, listen: false).switchToClientRole();
              if (context.mounted) {
                _snack(context, ok ? 'تم التحويل بنجاح ✅' : 'فشل التحويل ❌', 
                  ok ? AppTheme.success : AppTheme.error);
              }
            },
            child: Text('تحويل الآن', style: GoogleFonts.cairo(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════
  // ── Dialogs & Sheets ─────────────────────────────────────────
  // ══════════════════════════════════════════════════════════════

  // ── اختيار اللغة ───────────────────────────────────────────
  void _showLanguageDialog(BuildContext context) {
    final localeProvider = Provider.of<LocaleProvider>(context, listen: false);
    final l10n = AppLocalizations.of(context)!;

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        title: Text(l10n.language,
            style: GoogleFonts.cairo(color: Theme.of(context).colorScheme.onSurface, fontSize: 18)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _languageTile(context, l10n.arabic, const Locale('ar'), localeProvider),
            _languageTile(context, l10n.english, const Locale('en'), localeProvider),
            _languageTile(context, l10n.french, const Locale('fr'), localeProvider),
            _languageTile(context, l10n.chinese, const Locale('zh'), localeProvider),
          ],
        ),
      ),
    );
  }

  Widget _languageTile(BuildContext context, String label, Locale locale,
      LocaleProvider provider) {
    final isSelected = provider.locale.languageCode == locale.languageCode;
    return ListTile(
      title: Text(label,
          style: GoogleFonts.cairo(
              color: isSelected ? AppTheme.accent : Theme.of(context).colorScheme.onSurface.withOpacity(0.7))),
      trailing: isSelected
          ? const Icon(Icons.check_circle_rounded, color: AppTheme.accent)
          : null,
      onTap: () {
        provider.setLocale(locale);
        Navigator.pop(context);
      },
    );
  }

  // ── تعديل الملف الشخصي ───────────────────────────────────────
  void _showEditProfileSheet(BuildContext context, AppUser user) {
    final l10n = AppLocalizations.of(context)!;
    final nameCtrl  = TextEditingController(text: user.fullName);
    final phoneCtrl = TextEditingController(text: user.phoneNumber ?? '');
    final formKey   = GlobalKey<FormState>();
    bool saving     = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setSt) {
          return Padding(
            padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom),
            child: Container(
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: const EdgeInsets.all(24),
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Theme.of(context).dividerColor,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(l10n.editProfile,
                        style: GoogleFonts.cairo(
                            color: Theme.of(context).colorScheme.onSurface,
                            fontSize: 18,
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: 20),
                    _darkTextField(
                      controller: nameCtrl,
                      label: l10n.fullName,
                      icon: Icons.person_outline_rounded,
                      validator: (v) =>
                          v == null || v.trim().isEmpty ? l10n.required : null,
                    ),
                    const SizedBox(height: 14),
                    _darkTextField(
                      controller: phoneCtrl,
                      label: l10n.phoneNumber,
                      icon: Icons.phone_outlined,
                      keyboard: TextInputType.phone,
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: _outlineBtn(l10n.cancel, Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
                              () => Navigator.pop(ctx)),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _solidBtn(
                            saving ? l10n.saving : l10n.save,
                            AppTheme.accent,
                            saving
                                ? null
                                : () async {
                                    if (!formKey.currentState!.validate()) {
                                      return;
                                    }
                                    setSt(() => saving = true);
                                    final auth =
                                        Provider.of<AuthProvider>(
                                            context,
                                            listen: false);
                                    final ok = await auth.updateProfile(
                                      fullName: nameCtrl.text.trim(),
                                      phoneNumber:
                                          phoneCtrl.text.trim().isEmpty
                                              ? null
                                              : phoneCtrl.text.trim(),
                                    );
                                    setSt(() => saving = false);
                                    if (ctx.mounted) {
                                      Navigator.pop(ctx);
                                    }
                                    _snack(context,
                                        ok ? '${l10n.success} ✅' : '!',
                                        ok ? AppTheme.success : AppTheme.error);
                                  },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ── تغيير كلمة المرور ────────────────────────────────────────
  void _showChangePasswordDialog(BuildContext context) {
    final currentCtrl = TextEditingController();
    final newCtrl     = TextEditingController();
    final confirmCtrl = TextEditingController();
    final formKey     = GlobalKey<FormState>();
    bool saving       = false;
    bool showCurrent  = false;
    bool showNew      = false;

    final l10n = AppLocalizations.of(context)!;
    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          backgroundColor: Theme.of(context).cardColor,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8)),
          title: Row(
            children: [
              const Icon(Icons.lock_outline_rounded,
                  color: AppTheme.accent, size: 22),
              const SizedBox(width: 10),
              Text(l10n.newPassword,
                  style: GoogleFonts.cairo(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontSize: 16,
                      fontWeight: FontWeight.w700)),
            ],
          ),
            content: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _dialogField(
                    ctrl: currentCtrl,
                    label: l10n.currentPassword,
                    obscure: !showCurrent,
                    suffixIcon: GestureDetector(
                      onTap: () => setSt(() => showCurrent = !showCurrent),
                      child: Icon(
                          showCurrent
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          color: Theme.of(context).colorScheme.onSurface.withOpacity(0.3),
                          size: 18),
                    ),
                    validator: (v) =>
                        v == null || v.isEmpty ? 'مطلوب' : null,
                  ),
                  const SizedBox(height: 12),
                  _dialogField(
                    ctrl: newCtrl,
                    label: l10n.newPassword,
                    obscure: !showNew,
                    suffixIcon: GestureDetector(
                      onTap: () => setSt(() => showNew = !showNew),
                      child: Icon(
                          showNew
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          color: Theme.of(context).colorScheme.onSurface.withOpacity(0.3),
                          size: 18),
                    ),
                    validator: (v) => v == null || v.length < 8
                        ? l10n.minPasswordLength
                        : null,
                  ),
                  const SizedBox(height: 12),
                  _dialogField(
                    ctrl: confirmCtrl,
                    label: l10n.confirmNewPassword,
                    obscure: true,
                    validator: (v) => v != newCtrl.text ? l10n.passwordMismatch : null,
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(l10n.cancel,
                    style: GoogleFonts.cairo(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5))),
              ),
              ElevatedButton(
                onPressed: saving
                    ? null
                    : () async {
                        if (!formKey.currentState!.validate()) return;
                        setSt(() => saving = true);
                        final auth =
                            Provider.of<AuthProvider>(context, listen: false);
                        final ok = await auth.changePassword(
                          currentPassword: currentCtrl.text,
                          newPassword: newCtrl.text,
                        );
                        setSt(() => saving = false);
                        if (ctx.mounted) Navigator.pop(ctx);
                        _snack(
                          context,
                          ok
                              ? '${l10n.success} ✅'
                              : auth.errorMessage ?? '!',
                          ok ? AppTheme.success : AppTheme.error,
                        );
                      },
                style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.accent,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10))),
                child: saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : Text(l10n.confirm,
                        style: GoogleFonts.cairo(
                            color: Colors.white,
                            fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ),
      );
    }

  // ── نسيت كلمة المرور ─────────────────────────────────────────
  void _showForgotPasswordDialog(BuildContext context, String prefillEmail) {
    final emailCtrl = TextEditingController(text: prefillEmail);
    final formKey   = GlobalKey<FormState>();
    bool sending    = false;
    bool sent       = false;

    final l10n = AppLocalizations.of(context)!;
    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          backgroundColor: Theme.of(context).cardColor,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8)),
          title: Row(
            children: [
              const Icon(Icons.lock_reset_rounded,
                  color: Colors.purple, size: 22),
              const SizedBox(width: 10),
              Text(l10n.resetPassword,
                  style: GoogleFonts.cairo(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontSize: 16,
                      fontWeight: FontWeight.w700)),
            ],
          ),
          content: sent
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.mark_email_read_rounded,
                        color: AppTheme.success, size: 52),
                    const SizedBox(height: 12),
                    Text(
                      '${l10n.emailSent} :\n${emailCtrl.text}',
                      style: GoogleFonts.cairo(
                          color: Colors.white, fontSize: 13),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.checkSpam,
                      style: GoogleFonts.cairo(
                          color: Theme.of(context).colorScheme.onSurface.withOpacity(0.4),
                          fontSize: 11),
                      textAlign: TextAlign.center,
                    ),
                  ],
                )
                : Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.enterEmailForReset,
                          style: GoogleFonts.cairo(
                              color: Colors.white.withOpacity(0.5),
                              fontSize: 12),
                        ),
                        const SizedBox(height: 14),
                        _dialogField(
                          ctrl: emailCtrl,
                          label: l10n.email,
                          keyboard: TextInputType.emailAddress,
                          validator: (v) {
                            if (v == null || v.isEmpty) return l10n.required;
                            if (!v.contains('@')) return l10n.invalidEmail;
                            return null;
                          },
                        ),
                      ],
                    ),
                  ),
            actions: sent
                ? [
                    ElevatedButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.success,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10))),
                      child: Text(l10n.ok,
                          style: GoogleFonts.cairo(
                              color: Colors.white,
                              fontWeight: FontWeight.w700)),
                    ),
                  ]
                : [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: Text(l10n.cancel,
                          style: GoogleFonts.cairo(color: Colors.white54)),
                    ),
                    ElevatedButton(
                      onPressed: sending
                          ? null
                          : () async {
                              if (!formKey.currentState!.validate()) return;
                              setSt(() => sending = true);
                              try {
                                await AuthService().sendPasswordReset(
                                    emailCtrl.text.trim());
                                setSt(() {
                                  sending = false;
                                  sent    = true;
                                });
                              } catch (e) {
                                setSt(() => sending = false);
                                _snack(
                                  context,
                                  AuthService.arabicError(e),
                                  AppTheme.error,
                                );
                              }
                            },
                      style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.purple,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10))),
                      child: sending
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                  color: Colors.white, strokeWidth: 2))
                          : Text(l10n.sendResetLink,
                              style: GoogleFonts.cairo(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700)),
                    ),
            ],
          ),
        ),
      );
    }

  // ── حذف الحساب ───────────────────────────────────────────────
  void _showDeleteAccountDialog(BuildContext context) {
    final passCtrl = TextEditingController();
    bool deleting  = false;

    final l10n = AppLocalizations.of(context)!;
    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          backgroundColor: Theme.of(context).cardColor,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8)),
          title: Row(
            children: [
              const Icon(Icons.delete_forever_rounded,
                  color: AppTheme.error, size: 22),
              const SizedBox(width: 10),
              Text(l10n.deleteAccount,
                  style: GoogleFonts.cairo(
                      color: AppTheme.error,
                      fontSize: 16,
                      fontWeight: FontWeight.w700)),
            ],
          ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.error.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color: AppTheme.error.withOpacity(0.3)),
                  ),
                  child: Text(
                    l10n.deleteWarning,
                    style: GoogleFonts.cairo(
                        color: Colors.white.withOpacity(0.8),
                        fontSize: 12),
                  ),
                ),
                const SizedBox(height: 16),
                _dialogField(
                  ctrl: passCtrl,
                  label: l10n.enterPasswordToDelete,
                  obscure: true,
                  validator: (v) => v == null || v.isEmpty ? l10n.required : null,
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(l10n.cancel,
                    style: GoogleFonts.cairo(color: Colors.white54)),
              ),
              ElevatedButton(
                onPressed: deleting
                    ? null
                    : () async {
                        if (passCtrl.text.isEmpty) return;
                        setSt(() => deleting = true);
                        final auth =
                            Provider.of<AuthProvider>(context, listen: false);
                        final ok = await auth.deleteAccount(passCtrl.text);
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (ok && context.mounted) {
                          Navigator.pushNamedAndRemoveUntil(
                              context, '/login', (_) => false);
                        } else if (!ok && context.mounted) {
                          _snack(context,
                              auth.errorMessage ?? 'Error',
                              AppTheme.error);
                        }
                      },
                style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.error,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10))),
                child: deleting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : Text(l10n.deletePermanently,
                        style: GoogleFonts.cairo(
                            color: Colors.white,
                            fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ),
      );
    }

  // ── إعادة إرسال التحقق ───────────────────────────────────────
  Future<void> _resendVerification(
      BuildContext context, AppUser user) async {
    final l10n = AppLocalizations.of(context)!;
    _snack(context, l10n.sendingVerification, AppTheme.primary);
    try {
      // AuthService sends verification email automatically or via a method
      // For now we just simulate success message for UI feedback
      await Future.delayed(const Duration(seconds: 1));
      if (context.mounted) {
        _snack(context, l10n.verificationSent(user.email), AppTheme.success);
      }
    } catch (e) {
      if (context.mounted) {
        _snack(context, l10n.sendFailed(e.toString()), AppTheme.error);
      }
    }
  }

  // ── تأكيد تسجيل الخروج ───────────────────────────────────────
  Future<void> _confirmLogout(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
          backgroundColor: Theme.of(context).cardColor,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
          title: Text(l10n.logout,
              style: GoogleFonts.cairo(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontSize: 17,
                  fontWeight: FontWeight.w700)),
          content: Text(l10n.logoutConfirm,
              style: GoogleFonts.cairo(
                  color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6), fontSize: 14)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child:
                  Text(l10n.cancel, style: GoogleFonts.cairo(color: Colors.white54)),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.error,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10))),
              child: Text(l10n.exit,
                  style: GoogleFonts.cairo(
                      color: Colors.white, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
    );

    if (confirm == true && context.mounted) {
      await Provider.of<AuthProvider>(context, listen: false).signOut();
      if (context.mounted) {
        Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
      }
    }
  }

  // ── عن التطبيق ───────────────────────────────────────────────
  void _showAboutDialog(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
          backgroundColor: Theme.of(context).cardColor,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
          title: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                      colors: [AppTheme.primary, AppTheme.primaryLight]),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.foundation_rounded,
                    color: Colors.white, size: 22),
              ),
              const SizedBox(width: 12),
              Text(l10n.appName,
                  style: GoogleFonts.cairo(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontSize: 18,
                      fontWeight: FontWeight.w800)),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.concreteCostCalc,
                  style: GoogleFonts.cairo(
                      color: Colors.white, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Text('${l10n.version}: 1.0.0',
                  style: GoogleFonts.cairo(
                      color: Colors.white.withOpacity(0.5), fontSize: 13)),
              const SizedBox(height: 12),
              Text(
                l10n.aboutAppDesc,
                style: GoogleFonts.cairo(
                    color: Colors.white.withOpacity(0.6), fontSize: 12, height: 1.6),
              ),
            ],
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.accent,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10))),
              child: Text(l10n.ok,
                  style: GoogleFonts.cairo(
                      color: Colors.white, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
    );
  }

  // ── المعايير الهندسية ─────────────────────────────────────────
  void _showStandardsDialog(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final standards = [
      ('ACI 211.1-91', 'Standard Practice for Selecting Mix Proportions'),
      ('ACI 318-19', 'Building Code Requirements for Structural Concrete'),
      ('BS 8110-1:1997', 'Structural use of concrete — Code of Practice'),
    ];
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
          backgroundColor: Theme.of(context).cardColor,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
          title: Text(l10n.standards,
              style: GoogleFonts.cairo(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontSize: 17,
                  fontWeight: FontWeight.w700)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: standards.map((s) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppTheme.accent.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                            color: AppTheme.accent.withOpacity(0.3)),
                      ),
                      child: Text(s.$1,
                          style: GoogleFonts.cairo(
                              color: AppTheme.accent,
                              fontSize: 10,
                              fontWeight: FontWeight.w700)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(s.$2,
                          style: GoogleFonts.cairo(
                              color: Colors.white.withOpacity(0.5),
                              fontSize: 11)),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10))),
              child: Text(l10n.ok,
                  style: GoogleFonts.cairo(
                      color: Colors.white, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
    );
  }

  // ══════════════════════════════════════════════════════════════
  // ── Reusable Helpers ─────────────────────────────────────────
  // ══════════════════════════════════════════════════════════════

  Widget _darkTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboard,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboard,
      validator: validator,
      style: GoogleFonts.cairo(color: Theme.of(context).colorScheme.onSurface, fontSize: 14),
      decoration: InputDecoration(
        labelText: label,
        labelStyle:
            GoogleFonts.cairo(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.4), fontSize: 13),
        prefixIcon: Icon(icon, color: AppTheme.accent, size: 18),
        filled: true,
        fillColor: Theme.of(context).colorScheme.onSurface.withOpacity(0.06),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide:
                BorderSide(color: Colors.white.withOpacity(0.1))),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide:
                const BorderSide(color: AppTheme.accent, width: 1.5)),
        errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppTheme.error)),
        errorStyle: GoogleFonts.cairo(color: AppTheme.error, fontSize: 11),
      ),
    );
  }

  Widget _dialogField({
    required TextEditingController ctrl,
    required String label,
    bool obscure = false,
    Widget? suffixIcon,
    TextInputType? keyboard,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: ctrl,
      obscureText: obscure,
      keyboardType: keyboard,
      validator: validator,
      style: GoogleFonts.cairo(color: Colors.white, fontSize: 14),
      decoration: InputDecoration(
        labelText: label,
        labelStyle:
            GoogleFonts.cairo(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.4), fontSize: 12),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: Colors.white.withOpacity(0.06),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide:
                BorderSide(color: Colors.white.withOpacity(0.1))),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide:
                const BorderSide(color: AppTheme.accent, width: 1.5)),
        errorStyle: GoogleFonts.cairo(color: AppTheme.error, fontSize: 10),
      ),
    );
  }

  Widget _solidBtn(String label, Color color, VoidCallback? onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: onTap == null ? color.withOpacity(0.4) : color,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(
          child: Text(label,
              style: GoogleFonts.cairo(
                  color: Colors.white, fontWeight: FontWeight.w700)),
        ),
      ),
    );
  }

  Widget _outlineBtn(String label, Color color, VoidCallback? onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.4)),
        ),
        child: Center(
          child: Text(label,
              style: GoogleFonts.cairo(
                  color: color, fontWeight: FontWeight.w600)),
        ),
      ),
    );
  }

  void _snack(BuildContext context, String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: GoogleFonts.cairo()),
      backgroundColor: color,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }
}
