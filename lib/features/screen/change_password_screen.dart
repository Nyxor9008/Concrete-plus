import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

import '../../core/utils/app_theme.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/auth_widgets.dart';
import '../../providers/auth_provider.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _formKey     = GlobalKey<FormState>();
  final _currentCtrl = TextEditingController();
  final _newCtrl     = TextEditingController();
  final _confirmCtrl = TextEditingController();

  bool _loading = false;
  bool _done    = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _newCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _currentCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _loading = true; _error = null; });

    final auth = Provider.of<AuthProvider>(context, listen: false);

    final success = await auth.changePassword(
      currentPassword: _currentCtrl.text,
      newPassword: _newCtrl.text,
    );

    if (!mounted) return;
    setState(() => _loading = false);

    if (success) {
      setState(() => _done = true);
    } else {
      setState(() => _error = auth.errorMessage);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(
          title: Text(
            l10n.changePasswordTitle, 
            style: GoogleFonts.cairo(
              color: Theme.of(context).colorScheme.onSurface,
              fontWeight: FontWeight.w700,
            )
          ),
          backgroundColor: Theme.of(context).cardColor,
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.arrow_back_ios_new_rounded, color: AppTheme.accent),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.all(24),
          child: _done ? _buildSuccess(l10n) : _buildForm(l10n, isDark),
        ),
    );
  }

  Widget _buildSuccess(AppLocalizations l10n) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const SizedBox(height: 60),
        TweenAnimationBuilder<double>(
          duration: const Duration(milliseconds: 600),
          tween: Tween(begin: 0, end: 1),
          curve: Curves.elasticOut,
          builder: (context, val, child) => Transform.scale(
            scale: val,
            child: child,
          ),
          child: Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: AppTheme.success.withOpacity(0.15),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.check_circle_rounded,
                color: AppTheme.success, size: 50),
          ),
        ),
        const SizedBox(height: 32),
        Text(l10n.changePasswordSuccess,
            style: GoogleFonts.cairo(
              color: Theme.of(context).colorScheme.onSurface,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
            textAlign: TextAlign.center),
        const SizedBox(height: 16),
        Text(l10n.changePasswordSuccessDesc,
            style: GoogleFonts.cairo(
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
              fontSize: 15,
              height: 1.5,
            ),
            textAlign: TextAlign.center),
        const SizedBox(height: 48),
        PrimaryButton(
          label: l10n.backBtn,
          onPressed: () => Navigator.pop(context),
          icon: Icons.arrow_back_rounded,
        ),
      ],
    );
  }

  Widget _buildForm(AppLocalizations l10n, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ── Header Box ──────────────────────────────────────
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: isDark ? AppTheme.accent.withOpacity(0.1) : const Color(0xFFF0F5FF),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.accent.withOpacity(0.2)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.accent.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.shield_rounded,
                    color: AppTheme.accent, size: 24),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.security,
                      style: GoogleFonts.cairo(
                        color: AppTheme.accent,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.changePasswordDesc,
                      style: GoogleFonts.cairo(
                        fontSize: 13, 
                        color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 32),

        if (_error != null) ...[
          ErrorBanner(message: _error!),
          const SizedBox(height: 24),
        ],

        Form(
          key: _formKey,
          child: Column(
            children: [
              AppTextField(
                controller: _currentCtrl,
                label: l10n.currentPassword,
                prefixIcon: Icons.lock_outline_rounded,
                obscure: true,
                validator: (v) => v == null || v.isEmpty
                    ? '${l10n.currentPassword} مطلوبة'
                    : null,
              ),
              const SizedBox(height: 20),
              AppTextField(
                controller: _newCtrl,
                label: l10n.newPassword,
                prefixIcon: Icons.lock_reset_rounded,
                obscure: true,
                validator: Validators.password,
              ),
              if (_newCtrl.text.isNotEmpty) ...[
                const SizedBox(height: 8),
                PasswordStrengthBar(password: _newCtrl.text),
              ],
              const SizedBox(height: 20),
              AppTextField(
                controller: _confirmCtrl,
                label: l10n.confirmNewPassword,
                prefixIcon: Icons.lock_clock_rounded,
                obscure: true,
                validator: Validators.confirmPassword(_newCtrl.text),
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _submit(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 40),

        PrimaryButton(
          label: l10n.changePasswordBtn,
          onPressed: _loading ? null : _submit,
          loading: _loading,
          icon: Icons.check_circle_outline_rounded,
        ),
      ],
    );
  }
}
