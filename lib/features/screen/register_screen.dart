import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/utils/app_theme.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/auth_widgets.dart';
import '../../data/models/app_user.dart';
import '../../providers/auth_provider.dart';
import '../../data/services/notification_service.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen>
    with SingleTickerProviderStateMixin {
  final _formKey     = GlobalKey<FormState>();
  final _nameCtrl    = TextEditingController();
  final _emailCtrl   = TextEditingController();
  final _phoneCtrl   = TextEditingController();
  final _passCtrl    = TextEditingController();
  final _confirmCtrl = TextEditingController();

  UserRole _selectedRole = UserRole.client;

  bool _loading = false;
  bool _success = false;
  String? _error;

  late final AnimationController _animCtrl;
  late final Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _fadeAnim = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _animCtrl.forward();
    _passCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    final auth = Provider.of<AuthProvider>(context, listen: false);

    final success = await auth.signUp(
      fullName: _nameCtrl.text,
      email: _emailCtrl.text,
      password: _passCtrl.text,
      role: _selectedRole,
      phoneNumber: _phoneCtrl.text.trim().isEmpty
          ? null
          : _phoneCtrl.text,
    );

    if (!mounted) return;

    setState(() => _loading = false);

    if (success) {
      setState(() => _success = true);
      // إطلاق إشعار محلي
      if (_selectedRole == UserRole.client) {
        NotificationService().showAuthEmailNotification(
          title: '📧 تأكيد الحساب',
          body: 'تم إرسال رابط التحقق إلى إيميلك. يرجى تفعيله.',
        );
      }
    } else {
      setState(() => _error = auth.errorMessage);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
        backgroundColor: const Color(0xFF0D1117),
        appBar: AppBar(
          backgroundColor: const Color(0xFF161B22),
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
          centerTitle: true,
          title: Text(
            l10n.createNewAccount,
            style: GoogleFonts.cairo(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        body: FadeTransition(
          opacity: _fadeAnim,
          child: _success ? _buildSuccessState(l10n) : _buildForm(l10n),
        ),
      );
  }

  Widget _buildSuccessState(AppLocalizations l10n) {
    final isSupplier = _selectedRole == UserRole.supplier;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              isSupplier ? '⏳' : '📩',
              style: const TextStyle(fontSize: 64),
            ),
            const SizedBox(height: 24),
            Text(
              isSupplier
                  ? l10n.supplierReviewPending
                  : l10n.checkYourEmail,
              style: GoogleFonts.cairo(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              isSupplier
                  ? l10n.supplierReviewDesc
                  : '${l10n.verificationSentTo}\n${_emailCtrl.text}\n\n${l10n.pleaseConfirmToLogin}',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            // تنبيه بخصوص الـ Spam
            if (!isSupplier)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.amber.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.warning_amber_rounded, color: Colors.amber, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'هام: قد تصل الرسالة في مجلد "البريد العشوائي" (Spam)، يرجى التحقق منه.',
                        style: GoogleFonts.cairo(
                          color: Colors.amber.shade200,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 40),
            if (!isSupplier)
              TextButton(
                onPressed: () async {
                  final auth = Provider.of<AuthProvider>(context, listen: false);
                  await auth.resendVerificationEmail();
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(l10n.verificationResent)),
                  );
                  // إطلاق إشعار محلي عند الإعادة
                  NotificationService().showAuthEmailNotification(
                    title: '📧 إعادة إرسال الرابط',
                    body: 'تم إرسال رابط تحقق جديد إلى بريدك الإلكتروني.',
                  );
                },
                child: Text(
                  l10n.resendVerification,
                  style: GoogleFonts.cairo(color: AppTheme.accent, fontWeight: FontWeight.bold),
                ),
              ),
            const SizedBox(height: 20),
            PrimaryButton(
              label: l10n.goToLogin,
              onPressed: () => Navigator.pushReplacementNamed(context, '/login'),
              icon: Icons.login_rounded,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildForm(AppLocalizations l10n) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.accountType,
              style: GoogleFonts.cairo(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                _buildRoleCard(
                  role: UserRole.client,
                  label: l10n.user,
                  description: l10n.userDesc,
                  icon: Icons.person_rounded,
                  selected: _selectedRole == UserRole.client,
                  onTap: () => setState(() => _selectedRole = UserRole.client),
                ),
                const SizedBox(width: 14),
                _buildRoleCard(
                  role: UserRole.supplier,
                  label: l10n.supplier,
                  description: l10n.supplierDesc,
                  icon: Icons.engineering_rounded,
                  selected: _selectedRole == UserRole.supplier,
                  onTap: () => setState(() => _selectedRole = UserRole.supplier),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_selectedRole == UserRole.supplier) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF161B22),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
                ),
                child: Row(
                  children: [
                    const Text('⏳', style: TextStyle(fontSize: 22)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        l10n.adminReviewNote,
                        style: GoogleFonts.cairo(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.white.withValues(alpha: 0.8),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],
            if (_error != null) ...[
              ErrorBanner(message: _error!),
              const SizedBox(height: 20),
            ],
            AppTextField(
              controller: _nameCtrl,
              label: l10n.fullName,
              prefixIcon: Icons.person_outline_rounded,
              validator: Validators.fullName,
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: _emailCtrl,
              label: l10n.email,
              prefixIcon: Icons.email_outlined,
              keyboardType: TextInputType.emailAddress,
              validator: Validators.email,
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: _phoneCtrl,
              label: '${l10n.phoneNumber} (${l10n.optional})',
              prefixIcon: Icons.phone_android_rounded,
              keyboardType: TextInputType.phone,
              validator: Validators.phone,
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: _passCtrl,
              label: l10n.password,
              prefixIcon: Icons.lock_outline_rounded,
              obscure: true,
              validator: Validators.password,
            ),
            PasswordStrengthBar(password: _passCtrl.text),
            const SizedBox(height: 16),
            AppTextField(
              controller: _confirmCtrl,
              label: l10n.confirmNewPassword,
              prefixIcon: Icons.lock_reset_rounded,
              obscure: true,
              validator: Validators.confirmPassword(_passCtrl.text),
              onFieldSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 32),
            PrimaryButton(
              label: l10n.createNewAccount,
              onPressed: _loading ? null : _submit,
              loading: _loading,
              icon: Icons.person_add_rounded,
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  l10n.alreadyHaveAccount,
                  style: GoogleFonts.cairo(
                    color: Colors.white.withValues(alpha: 0.6),
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 6),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Text(
                    l10n.login,
                    style: GoogleFonts.cairo(
                      color: AppTheme.accent,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildRoleCard({
    required UserRole role,
    required String label,
    required String description,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFF161B22),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? AppTheme.accent : Colors.white.withValues(alpha: 0.05),
              width: selected ? 2 : 1,
            ),
            boxShadow: selected ? [
              BoxShadow(
                color: AppTheme.accent.withValues(alpha: 0.1),
                blurRadius: 15,
                offset: const Offset(0, 8),
              )
            ] : [],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Icon(
                    icon,
                    size: 32,
                    color: selected ? AppTheme.accent : Colors.white.withValues(alpha: 0.3),
                  ),
                  if (selected)
                    Container(
                      padding: const EdgeInsets.all(2),
                      decoration: const BoxDecoration(
                        color: AppTheme.accent,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.check, size: 14, color: Colors.black),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                label,
                style: GoogleFonts.cairo(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                description,
                style: GoogleFonts.cairo(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.white.withValues(alpha: 0.5),
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}