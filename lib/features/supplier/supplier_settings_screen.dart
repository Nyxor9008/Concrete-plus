// ============================================================
// supplier_settings_screen.dart
// شاشة إعدادات المورد وتحديث الملف الشخصي
// ============================================================

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/utils/app_theme.dart';
import '../../data/services/auth_service.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';

class SupplierSettingsScreen extends StatefulWidget {
  const SupplierSettingsScreen({super.key});

  @override
  State<SupplierSettingsScreen> createState() => _SupplierSettingsScreenState();
}

class _SupplierSettingsScreenState extends State<SupplierSettingsScreen> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primaryColor = theme.textTheme.bodyLarge?.color ?? Colors.black;
    final authProvider = Provider.of<AuthProvider>(context);
    final user = authProvider.user;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.appBarTheme.backgroundColor ?? theme.scaffoldBackgroundColor,
        elevation: 0,
        title: Text(
          'الإعدادات والملف الشخصي',
          style: GoogleFonts.cairo(
            color: primaryColor,
            fontWeight: FontWeight.w700,
          ),
        ),
        iconTheme: IconThemeData(color: primaryColor),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── بطاقة الملف الشخصي ───────────────────────
            _buildProfileCard(user, theme, primaryColor, isDark),
            const SizedBox(height: 32),

            // ── قسم إعدادات التطبيق ───────────────────────
            Text(
              'إعدادات التطبيق',
              style: GoogleFonts.cairo(
                color: primaryColor.withOpacity(0.6),
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            _buildSettingsCard(
              theme: theme,
              isDark: isDark,
              children: [
                _buildThemeToggle(theme, primaryColor, isDark),
              ],
            ),
            const SizedBox(height: 32),

            // ── قسم الدعم والمساعدة ───────────────────────
            Text(
              'الدعم والمساعدة',
              style: GoogleFonts.cairo(
                color: primaryColor.withOpacity(0.6),
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            _buildSettingsCard(
              theme: theme,
              isDark: isDark,
              children: [
                _buildSettingsTile(
                  icon: Icons.headset_mic_rounded,
                  title: 'تواصل مع الدعم',
                  primaryColor: primaryColor,
                  isDark: isDark,
                  onTap: () {
                    showDialog(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        backgroundColor: theme.cardColor,
                        title: Text('تواصل مع الدعم', style: GoogleFonts.cairo(color: primaryColor, fontWeight: FontWeight.bold)),
                        content: Text('للتواصل مع الدعم الفني، يرجى إرسال بريد إلكتروني إلى:\nsupport@concreteplus.com\n\nأو الاتصال على: 0500000000', style: GoogleFonts.cairo(color: primaryColor.withOpacity(0.8))),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: Text('إغلاق', style: GoogleFonts.cairo(color: primaryColor)),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                _buildDivider(theme, isDark),
                _buildSettingsTile(
                  icon: Icons.info_outline_rounded,
                  title: 'عن التطبيق',
                  subtitle: 'إصدار 1.0.0',
                  primaryColor: primaryColor,
                  isDark: isDark,
                  onTap: () {
                    showAboutDialog(
                      context: context,
                      applicationName: 'خرسانة بلس',
                      applicationVersion: '1.0.0',
                      applicationIcon: const Icon(Icons.business_rounded, size: 40, color: AppTheme.accent),
                      children: [
                        Text('تطبيق إدارة موارد وطلبات الخرسانة. جميع الحقوق محفوظة.', style: GoogleFonts.cairo(color: primaryColor)),
                      ],
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 32),

            // ── قسم الخروج ───────────────────────
            _buildSettingsCard(
              theme: theme,
              isDark: isDark,
              children: [
                _buildSettingsTile(
                  icon: Icons.logout_rounded,
                  title: 'تسجيل الخروج',
                  primaryColor: AppTheme.error,
                  iconColor: AppTheme.error,
                  isDark: isDark,
                  onTap: () async {
                    await AuthService().signOut();
                    if (context.mounted) {
                      Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  // ── بطاقة الملف الشخصي ─────────────────────────────────
  Widget _buildProfileCard(user, ThemeData theme, Color primaryColor, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF112235) : AppTheme.surfaceLight,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isDark ? const Color(0xFF1A3050) : AppTheme.borderLight),
        boxShadow: isDark
            ? []
            : [
                BoxShadow(
                  color: Colors.black.withOpacity(0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                )
              ],
      ),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppTheme.accent.withOpacity(0.15),
              shape: BoxShape.circle,
              border: Border.all(color: AppTheme.accent.withOpacity(0.5)),
            ),
            child: const Center(
              child: Icon(Icons.business_rounded, color: AppTheme.accent, size: 32),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user?.fullName ?? 'اسم المورد',
                  style: GoogleFonts.cairo(
                    color: primaryColor,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  user?.phoneNumber ?? 'رقم الجوال',
                  style: GoogleFonts.cairo(
                    color: primaryColor.withOpacity(0.6),
                    fontSize: 13,
                  ),
                  textDirection: TextDirection.ltr,
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.success.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'حساب نشط',
                    style: GoogleFonts.cairo(
                      color: AppTheme.success,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                )
              ],
            ),
          ),
          IconButton(
            onPressed: () {
              if (user != null) {
                _showEditProfileSheet(context, user);
              }
            },
            icon: const Icon(Icons.edit_rounded, color: AppTheme.accent),
            tooltip: 'تعديل البيانات',
          ),
        ],
      ),
    );
  }

  // ── نموذج تعديل الملف الشخصي ───────────────────────────
  void _showEditProfileSheet(BuildContext context, user) {
    final nameCtrl = TextEditingController(text: user.fullName);
    final phoneCtrl = TextEditingController(text: user.phoneNumber ?? '');
    final formKey = GlobalKey<FormState>();
    bool saving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setSt) {
          final theme = Theme.of(context);
          final primaryColor = theme.textTheme.bodyLarge?.color ?? Colors.black;
          return Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
            child: Container(
              decoration: BoxDecoration(
                color: theme.scaffoldBackgroundColor,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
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
                          color: theme.dividerColor,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text('تعديل البيانات',
                        style: GoogleFonts.cairo(
                            color: primaryColor,
                            fontSize: 18,
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: nameCtrl,
                      style: GoogleFonts.cairo(color: primaryColor),
                      decoration: InputDecoration(
                        labelText: 'الاسم الكامل',
                        labelStyle: GoogleFonts.cairo(color: primaryColor.withOpacity(0.5)),
                        prefixIcon: Icon(Icons.person_outline, color: primaryColor.withOpacity(0.5)),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      validator: (v) => v == null || v.trim().isEmpty ? 'مطلوب' : null,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: phoneCtrl,
                      keyboardType: TextInputType.phone,
                      style: GoogleFonts.cairo(color: primaryColor),
                      decoration: InputDecoration(
                        labelText: 'رقم الجوال',
                        labelStyle: GoogleFonts.cairo(color: primaryColor.withOpacity(0.5)),
                        prefixIcon: Icon(Icons.phone_outlined, color: primaryColor.withOpacity(0.5)),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(ctx),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            child: Text('إلغاء', style: GoogleFonts.cairo(color: primaryColor)),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: saving
                                ? null
                                : () async {
                                    if (!formKey.currentState!.validate()) return;
                                    setSt(() => saving = true);
                                    final auth = Provider.of<AuthProvider>(context, listen: false);
                                    final ok = await auth.updateProfile(
                                      fullName: nameCtrl.text.trim(),
                                      phoneNumber: phoneCtrl.text.trim().isEmpty ? null : phoneCtrl.text.trim(),
                                    );
                                    setSt(() => saving = false);
                                    if (ctx.mounted) {
                                      Navigator.pop(ctx);
                                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                        content: Text(ok ? 'تم الحفظ بنجاح' : 'حدث خطأ', style: GoogleFonts.cairo()),
                                        backgroundColor: ok ? AppTheme.success : AppTheme.error,
                                      ));
                                    }
                                  },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.accent,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            child: Text(saving ? 'جاري الحفظ...' : 'حفظ التعديلات',
                                style: GoogleFonts.cairo(color: Colors.white, fontWeight: FontWeight.bold)),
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

  // ── بطاقة الإعدادات (حاوية العناصر) ─────────────────────
  Widget _buildSettingsCard({required ThemeData theme, required bool isDark, required List<Widget> children}) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF112235) : AppTheme.surfaceLight,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isDark ? const Color(0xFF1A3050) : AppTheme.borderLight),
        boxShadow: isDark
            ? []
            : [
                BoxShadow(
                  color: Colors.black.withOpacity(0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                )
              ],
      ),
      child: Column(
        children: children,
      ),
    );
  }

  // ── عنصر تبديل الوضع (Dark/Light) ───────────────────────
  Widget _buildThemeToggle(ThemeData theme, Color primaryColor, bool isDark) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, child) {
        return ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          leading: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: isDark ? Colors.white.withOpacity(0.05) : AppTheme.bgLight,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
              color: isDark ? Colors.white : AppTheme.primary,
            ),
          ),
          title: Text(
            'الوضع الداكن',
            style: GoogleFonts.cairo(
              color: primaryColor,
              fontWeight: FontWeight.w600,
              fontSize: 15,
            ),
          ),
          trailing: Switch(
            value: themeProvider.isDark,
            activeColor: AppTheme.accent,
            onChanged: (value) {
              themeProvider.toggle();
            },
          ),
        );
      },
    );
  }

  // ── عنصر إعدادات عام ────────────────────────────────────
  Widget _buildSettingsTile({
    required IconData icon,
    required String title,
    String? subtitle,
    required Color primaryColor,
    Color? iconColor,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      onTap: onTap,
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: isDark ? Colors.white.withOpacity(0.05) : AppTheme.bgLight,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(
          icon,
          color: iconColor ?? (isDark ? Colors.white : AppTheme.primary),
        ),
      ),
      title: Text(
        title,
        style: GoogleFonts.cairo(
          color: primaryColor,
          fontWeight: FontWeight.w600,
          fontSize: 15,
        ),
      ),
      subtitle: subtitle != null
          ? Text(
              subtitle,
              style: GoogleFonts.cairo(
                color: primaryColor.withOpacity(0.5),
                fontSize: 12,
              ),
            )
          : null,
      trailing: Icon(
        Icons.arrow_forward_ios_rounded,
        color: primaryColor.withOpacity(0.3),
        size: 16,
      ),
    );
  }

  // ── خط فاصل ─────────────────────────────────────────────
  Widget _buildDivider(ThemeData theme, bool isDark) {
    return Divider(
      height: 1,
      thickness: 1,
      indent: 64,
      color: isDark ? const Color(0xFF1A3050) : AppTheme.dividerLight,
    );
  }
}
