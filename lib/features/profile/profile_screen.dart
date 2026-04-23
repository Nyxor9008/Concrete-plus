// ============================================================
// profile_screen.dart  ✅ FULL — ملف شخصي مع الوضع الليلي
// المسار: lib/features/profile/profile_screen.dart
// ============================================================

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../core/utils/app_theme.dart';
import '../../data/models/app_user.dart';
import '../../data/services/auth_service.dart';
import '../../data/services/storage_service.dart';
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
  bool _notificationsEnabled = true;
  late AnimationController _animCtrl;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;
  late Color localAcc;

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
    final isDark = Provider.of<ThemeProvider>(context).isDark;
    localAcc = isDark ? Colors.white70 : const Color(0xFF0D47A1); // Strict Blue in Light Mode
    
    // Local colors for "Black and Light Black" look
    final localBg   = isDark ? const Color(0xFF060D1A) : const Color(0xFFF0F4FA); // Soft clean white-blue background
    final localSurf = isDark ? const Color(0xFF112235) : Colors.white;

    if (user == null) {
      return Scaffold(
        key: ValueKey(isDark),
        backgroundColor: localBg,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Theme(
      data: Theme.of(context).copyWith(
        scaffoldBackgroundColor: localBg,
        cardColor: localSurf,
      ),
      child: Builder(
        builder: (context) {
          return Scaffold(
              key: ValueKey(isDark),
              backgroundColor: localBg,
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
                      const SizedBox(height: 10),

                      _buildSection(
                        title: l10n.generalSettings, // General Settings
                        iconData: Icons.settings,
                        tiles: [
                          _buildThemeTile(context, l10n),
                          _divider(),
                          _buildTile(
                            icon: Icons.language_rounded,
                            iconColor: localAcc,
                            title: l10n.language,
                            subtitle: _currentLangName(context),
                            onTap: () => _showLanguageDialog(context),
                          ),
                          _divider(),
                          _buildNotificationTile(context, l10n),
                          _divider(),
                          _buildTile(
                            icon: Icons.lock_outline_rounded,
                            iconColor: localAcc,
                            title: l10n.security,
                            subtitle: '',
                            onTap: () => Navigator.pushNamed(context, '/change-password'),
                          ),
                        ],
                      ),

                      // (Account Actions removed per user request)

                      _buildSection(
                        title: l10n.legalAndSupport,
                        iconData: Icons.support_agent_rounded,
                        tiles: [
                          _buildTile(
                            icon: Icons.headset_mic_rounded,
                            iconColor: localAcc,
                            title: l10n.supportAndHelp,
                            subtitle: '',
                            onTap: () => _showSupportDialog(context),
                          ),
                          _divider(),
                          _buildTile(
                            icon: Icons.privacy_tip_outlined,
                            iconColor: localAcc,
                            title: l10n.privacyPolicy,
                            subtitle: '',
                            onTap: () => _showPrivacyPolicyDialog(context),
                          ),
                          _divider(),
                          _buildTile(
                            icon: Icons.menu_book_outlined,
                            iconColor: localAcc,
                            title: l10n.engineeringStandards,
                            subtitle: '',
                            onTap: () => _showStandardsDialog(context),
                          ),
                          _divider(),
                          _buildTile(
                            icon: Icons.delete_forever_rounded,
                            iconColor: AppTheme.error,
                            title: l10n.deleteAccount,
                            subtitle: '',
                            onTap: () => Navigator.pushNamed(context, '/delete-account'),
                          ),
                          _divider(),
                          _buildTile(
                            icon: Icons.logout_rounded,
                            iconColor: AppTheme.error,
                            title: l10n.logout,
                            subtitle: '',
                            onTap: () => _confirmLogout(context),
                          ),
                        ]
                      ),

                      const SizedBox(height: 100),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }),
    );
  }

  // ─────────────────────────────────────────────
  // 🌙 THEME TOGGLE TILE (theme-aware colors)
  // ─────────────────────────────────────────────
  Widget _buildThemeTile(BuildContext context, AppLocalizations l10n) {
    final themeProvider = Provider.of<ThemeProvider>(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Icon(Icons.nightlight_round, color: localAcc, size: 20),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              l10n.darkMode,
              style: GoogleFonts.cairo(
                color: Theme.of(context).colorScheme.onSurface,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Text(
            themeProvider.isDark ? 'On' : 'Off',
            style: GoogleFonts.cairo(
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.4),
              fontSize: 14,
            ),
          ),
          const SizedBox(width: 8),
          Switch.adaptive(
            value: themeProvider.isDark,
            activeColor: AppTheme.surface,
            activeTrackColor: localAcc,
            onChanged: (_) => themeProvider.toggle(),
          ),
        ],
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
      default:   return l10n.arabic;
    }
  }

  // ── SliverAppBar مع الهوية البصرية المطورة ────────────────────────────
  Widget _buildSliverAppBar(BuildContext context, AppUser user) {
    return SliverAppBar(
      expandedHeight: 180,
      pinned: true,
      backgroundColor: Colors.transparent,
      automaticallyImplyLeading: false,
      leading: Navigator.of(context).canPop()
          ? IconButton(
              icon: Icon(Icons.arrow_back_ios_new_rounded, color: localAcc),
              onPressed: () => Navigator.pop(context),
            )
          : null,
      title: Text(AppLocalizations.of(context)!.profile,
          style: GoogleFonts.cairo(
              color: localAcc,
              fontSize: 22,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.5)),
      centerTitle: true,
      flexibleSpace: FlexibleSpaceBar(
        background: _buildProfileHeader(context, user),
      ),
    );
  }

  // ── رأس البروفايل المبسط النصي بالكامل ─────────────────────────────────
  Widget _buildProfileHeader(BuildContext context, AppUser user) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(user.fullName,
                  style: GoogleFonts.cairo(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.5)),
              const SizedBox(width: 8),
              Icon(Icons.verified_rounded, color: localAcc, size: 24),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                decoration: BoxDecoration(
                  color: localAcc.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.phone_rounded, color: localAcc, size: 16),
                    const SizedBox(width: 8),
                    Text(
                      (user.phoneNumber != null && user.phoneNumber!.isNotEmpty) 
                          ? user.phoneNumber! 
                          : 'لا يوجد رقم',
                      style: GoogleFonts.cairo(
                          color: localAcc,
                          fontSize: 13,
                          fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                decoration: BoxDecoration(
                  color: localAcc.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.email_rounded, color: localAcc, size: 16),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        user.email,
                        style: GoogleFonts.cairo(
                            color: localAcc,
                            fontSize: 13,
                            fontWeight: FontWeight.w700),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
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
      color: Theme.of(context).colorScheme.onSurface.withOpacity(0.1), height: 1, thickness: 1);

  // ── Section المحدثة ───────────────────────────────────────────────────
  Widget _buildSection({
    required String title,
    required IconData iconData,
    required List<Widget> tiles,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 28, right: 28, bottom: 8),
          child: Text(
            title.toUpperCase(),
            style: GoogleFonts.cairo(
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                 color: Colors.black.withOpacity(isDark ? 0.3 : 0.03),
                 blurRadius: 15,
                 offset: const Offset(0, 4),
              )
            ]
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: tiles
          )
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
    Widget? trailing,
  }) {
    return InkWell(
       onTap: onTap,
       child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
             children: [
                Icon(icon, color: iconColor == AppTheme.accent ? localAcc : iconColor, size: 20),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(title, style: GoogleFonts.cairo(color: Theme.of(context).colorScheme.onSurface, fontSize: 15, fontWeight: FontWeight.w600))
                ),
                if (trailing != null) trailing
                else if (subtitle.isNotEmpty) ...[
                  Text(subtitle, style: GoogleFonts.cairo(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5))),
                  const SizedBox(width: 8),
                  Icon(Icons.arrow_forward_ios_rounded, color: localAcc, size: 14),
                ] else
                  Icon(Icons.arrow_forward_ios_rounded, color: localAcc, size: 14),
             ]
          )
       )
    );
  }

  // ── Action Button inside Card ─────────────────────────────────
  Widget _buildActionBtn({
    required String title,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: localAcc.withOpacity(0.6), width: 1.5),
        borderRadius: BorderRadius.circular(10),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: localAcc, size: 22),
              const SizedBox(width: 10),
              Text(title, style: GoogleFonts.cairo(color: localAcc, fontSize: 16, fontWeight: FontWeight.w700)),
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
        title: Text(AppLocalizations.of(context)!.becomeSupplier, style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
        content: Text(
          AppLocalizations.of(context)!.becomeSupplierConfirm,
          style: GoogleFonts.cairo(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(AppLocalizations.of(context)!.cancel, style: GoogleFonts.cairo(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.supplierColor),
            onPressed: () async {
              Navigator.pop(ctx);
              final ok = await Provider.of<AuthProvider>(context, listen: false).requestSupplierRole();
              if (context.mounted) {
                _snack(context, ok ? AppLocalizations.of(context)!.requestSentSuccess : AppLocalizations.of(context)!.requestSentFailed, 
                  ok ? AppTheme.success : AppTheme.error);
              }
            },
            child: Text(AppLocalizations.of(context)!.confirmRequest, style: GoogleFonts.cairo(color: Colors.white)),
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
        title: Text(AppLocalizations.of(context)!.switchToClient, style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
        content: Text(
          AppLocalizations.of(context)!.switchToClientConfirm,
          style: GoogleFonts.cairo(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(AppLocalizations.of(context)!.cancel, style: GoogleFonts.cairo(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.clientColor),
            onPressed: () async {
              Navigator.pop(ctx);
              final ok = await Provider.of<AuthProvider>(context, listen: false).switchToClientRole();
              if (context.mounted) {
                _snack(context, ok ? AppLocalizations.of(context)!.switchSuccess : AppLocalizations.of(context)!.switchFailed, 
                  ok ? AppTheme.success : AppTheme.error);
              }
            },
            child: Text(AppLocalizations.of(context)!.switchNow, style: GoogleFonts.cairo(color: Colors.white)),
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
              color: isSelected ? localAcc : Theme.of(context).colorScheme.onSurface.withOpacity(0.7))),
      trailing: isSelected
          ? Icon(Icons.check_circle_rounded, color: localAcc)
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
                            localAcc,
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
              Icon(Icons.lock_outline_rounded,
                  color: localAcc, size: 22),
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
                    backgroundColor: localAcc,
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
                  backgroundColor: localAcc,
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
                        color: localAcc.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                            color: localAcc.withOpacity(0.3)),
                      ),
                      child: Text(s.$1,
                          style: GoogleFonts.cairo(
                              color: localAcc,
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
        prefixIcon: Icon(icon, color: localAcc, size: 18),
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
                BorderSide(color: localAcc, width: 1.5)),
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
                BorderSide(color: localAcc, width: 1.5)),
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

  // ── Notification Toggle Tile ─────────────────────────────────
  Widget _buildNotificationTile(BuildContext context, AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Icon(Icons.notifications_active_outlined, color: localAcc, size: 20),
          const SizedBox(width: 14),
          Expanded(
            child: Text(l10n.accountNotifications,
                style: GoogleFonts.cairo(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontSize: 15,
                    fontWeight: FontWeight.w600)),
          ),
          Text(
            _notificationsEnabled ? l10n.enabled : l10n.disabled,
            style: GoogleFonts.cairo(
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.4),
              fontSize: 14,
            ),
          ),
          const SizedBox(width: 8),
          Switch.adaptive(
            value: _notificationsEnabled,
            activeColor: AppTheme.surface,
            activeTrackColor: localAcc,
            onChanged: (val) => setState(() => _notificationsEnabled = val),
          ),
        ],
      ),
    );
  }

  // ── الدعم والمساعدة ─────────────────────────────────────────
  void _showSupportDialog(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final complaintCtrl = TextEditingController();
    bool sending = false;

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
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40, height: 4,
                      decoration: BoxDecoration(
                        color: Theme.of(context).dividerColor,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(l10n.supportAndHelp,
                      style: GoogleFonts.cairo(
                          color: Theme.of(context).colorScheme.onSurface,
                          fontSize: 18,
                          fontWeight: FontWeight.w700)),
                  const SizedBox(height: 20),

                  // ── معلومات التواصل ──
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: localAcc.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: localAcc.withOpacity(0.2)),
                    ),
                    child: Column(
                      children: [
                        Row(children: [
                          Icon(Icons.phone_rounded, color: localAcc, size: 18),
                          const SizedBox(width: 12),
                          Expanded(
                            child: SelectableText(
                              '+967 781 529 821',
                              style: GoogleFonts.cairo(
                                  color: Theme.of(context).colorScheme.onSurface,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600),
                            ),
                          ),
                        ]),
                        const SizedBox(height: 12),
                        Row(children: [
                          Icon(Icons.email_rounded, color: localAcc, size: 18),
                          const SizedBox(width: 12),
                          Expanded(
                            child: SelectableText(
                              'muthannaalmaarashi@gmail.com',
                              style: GoogleFonts.cairo(
                                  color: Theme.of(context).colorScheme.onSurface,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600),
                            ),
                          ),
                        ]),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // ── مربع الشكاوى ──
                  Text(l10n.complaintsSection,
                      style: GoogleFonts.cairo(
                          color: Theme.of(context).colorScheme.onSurface,
                          fontSize: 14,
                          fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: complaintCtrl,
                    maxLines: 4,
                    style: GoogleFonts.cairo(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontSize: 13),
                    decoration: InputDecoration(
                      hintText: l10n.writeYourComplaint,
                      hintStyle: GoogleFonts.cairo(
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withOpacity(0.3),
                          fontSize: 13),
                      filled: true,
                      fillColor: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withOpacity(0.06),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none),
                      enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withOpacity(0.1))),
                      focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide:
                              BorderSide(color: localAcc, width: 1.5)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: sending
                          ? null
                          : () async {
                              final text = complaintCtrl.text.trim();
                              if (text.isEmpty) return;
                              setSt(() => sending = true);
                              try {
                                final user = Provider.of<AuthProvider>(
                                    context,
                                    listen: false)
                                    .user;
                                await FirebaseFirestore.instance
                                    .collection('complaints')
                                    .add({
                                  'userId': user?.uid ?? '',
                                  'userName': user?.fullName ?? '',
                                  'userEmail': user?.email ?? '',
                                  'message': text,
                                  'createdAt': FieldValue.serverTimestamp(),
                                  'status': 'new',
                                });
                                setSt(() => sending = false);
                                complaintCtrl.clear();
                                if (ctx.mounted) Navigator.pop(ctx);
                                if (context.mounted) {
                                  _snack(context, l10n.complaintSent,
                                      AppTheme.success);
                                }
                              } catch (e) {
                                setSt(() => sending = false);
                                if (context.mounted) {
                                  _snack(context, e.toString(),
                                      AppTheme.error);
                                }
                              }
                            },
                      icon: sending
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                  color: Colors.white, strokeWidth: 2))
                          : const Icon(Icons.send_rounded,
                              color: Colors.white, size: 18),
                      label: Text(l10n.send,
                          style: GoogleFonts.cairo(
                              color: Colors.white,
                              fontWeight: FontWeight.w700)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: localAcc,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ── سياسة الخصوصية ─────────────────────────────────────────
  void _showPrivacyPolicyDialog(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.privacy_tip_outlined, color: localAcc, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Text(l10n.privacyPolicy,
                  style: GoogleFonts.cairo(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontSize: 16,
                      fontWeight: FontWeight.w700)),
            ),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          height: 400,
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Text(
              l10n.privacyPolicyContent,
              style: GoogleFonts.cairo(
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withOpacity(0.7),
                  fontSize: 12,
                  height: 1.8),
            ),
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
                backgroundColor: localAcc,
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

  void _snack(BuildContext context, String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: GoogleFonts.cairo()),
      backgroundColor: color,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }
}
