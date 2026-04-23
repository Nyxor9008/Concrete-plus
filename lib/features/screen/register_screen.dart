// ============================================================
// register_screen.dart — Premium Registration UI with Animations
// ============================================================

import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/utils/validators.dart';
import '../../data/models/app_user.dart';
import '../../providers/auth_provider.dart';
import '../../providers/locale_provider.dart';
import '../../data/services/notification_service.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

// ─── Design Tokens (Blue Theme) ────────────────────────────────
const _darkBlue = Color(0xFF0D47A1);
const _mediumBlue = Color(0xFF1565C0);
const _lightBlue = Color(0xFF42A5F5);
const _accentBlue = Color(0xFF64B5F6);
// Dark theme surfaces
const _bgColorDark = Color(0xFF0A0E1A);
const _cardColorDark = Color(0xFF111827);
const _fieldColorDark = Color(0xFF0F1629);
const _borderColorDark = Color(0xFF1E3A5F);

// Light theme surfaces
const _bgColorLight = Color(0xFFF0F4FA);
const _cardColorLight = Colors.white;
const _fieldColorLight = Color(0xFFF5F8FC);
const _borderColorLight = Color(0xFFD0DCE8);

const _textSecondaryLight = Color(0xFF5D6B7A);
const _cardPadding = 24.0;
const _cardRadius = 28.0;
const _fieldGap = 12.0;

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen>
    with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  UserRole _selectedRole = UserRole.client;

  bool _loading = false;
  bool _success = false;
  String? _error;

  // ── Entrance animations ──
  late final AnimationController _animCtrl;
  late final Animation<double> _fadeAnim;
  late final Animation<Offset> _slideAnim;

  // ── Staggered animations ──
  late final AnimationController _staggerCtrl;
  late final Animation<double> _logoFade;
  late final Animation<double> _roleFade;
  late final Animation<Offset> _roleSlide;
  late final Animation<double> _cardFade;
  late final Animation<Offset> _cardSlide;
  late final Animation<double> _bottomFade;

  // ── Button animation ──
  late final AnimationController _btnCtrl;
  late final Animation<double> _btnScale;

  // ── Success animation ──
  late final AnimationController _successCtrl;
  late final Animation<double> _successScale;
  late final Animation<double> _successFade;

  // ── Floating particles ──
  late final AnimationController _particleCtrl;
  final List<_FloatingParticle> _particles = [];

  @override
  void initState() {
    super.initState();

    // Main entrance
    _animCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 800));
    _fadeAnim = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(
            begin: const Offset(0, 0.06), end: Offset.zero)
        .animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOutCubic));

    // Staggered
    _staggerCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1400));
    _logoFade = Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(parent: _staggerCtrl, curve: const Interval(0.0, 0.2, curve: Curves.easeOut)));
    _roleFade = Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(parent: _staggerCtrl, curve: const Interval(0.15, 0.4, curve: Curves.easeOut)));
    _roleSlide = Tween<Offset>(begin: const Offset(0, 20), end: Offset.zero).animate(
        CurvedAnimation(parent: _staggerCtrl, curve: const Interval(0.15, 0.4, curve: Curves.easeOutCubic)));
    _cardFade = Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(parent: _staggerCtrl, curve: const Interval(0.3, 0.65, curve: Curves.easeOut)));
    _cardSlide = Tween<Offset>(begin: const Offset(0, 30), end: Offset.zero).animate(
        CurvedAnimation(parent: _staggerCtrl, curve: const Interval(0.3, 0.65, curve: Curves.easeOutCubic)));
    _bottomFade = Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(parent: _staggerCtrl, curve: const Interval(0.6, 1.0, curve: Curves.easeOut)));

    // Button
    _btnCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 150));
    _btnScale = Tween<double>(begin: 1.0, end: 0.95).animate(
        CurvedAnimation(parent: _btnCtrl, curve: Curves.easeInOut));

    // Success
    _successCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 700));
    _successScale = Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(parent: _successCtrl, curve: Curves.elasticOut));
    _successFade = Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(parent: _successCtrl, curve: const Interval(0.0, 0.4, curve: Curves.easeOut)));

    // Particles
    _particleCtrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 12))
      ..repeat();
    final rng = Random();
    for (int i = 0; i < 12; i++) {
      _particles.add(_FloatingParticle(
        x: rng.nextDouble(),
        y: rng.nextDouble(),
        size: rng.nextDouble() * 3.5 + 1.5,
        speed: rng.nextDouble() * 0.25 + 0.08,
        opacity: rng.nextDouble() * 0.25 + 0.04,
      ));
    }

    _animCtrl.forward();
    _staggerCtrl.forward();
    _passCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _staggerCtrl.dispose();
    _btnCtrl.dispose();
    _successCtrl.dispose();
    _particleCtrl.dispose();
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

    await _btnCtrl.forward();
    _btnCtrl.reverse();

    final auth = Provider.of<AuthProvider>(context, listen: false);
    final l10n = AppLocalizations.of(context)!;

    final success = await auth.signUp(
      fullName: _nameCtrl.text,
      email: _emailCtrl.text,
      password: _passCtrl.text,
      role: _selectedRole,
      phoneNumber: _phoneCtrl.text.trim().isEmpty ? null : _phoneCtrl.text,
    );

    if (!mounted) return;

    setState(() => _loading = false);

    if (success) {
      setState(() => _success = true);
      _successCtrl.forward();
      NotificationService().showAuthEmailNotification(
        title: l10n.verifyAccountTitle,
        body: _selectedRole == UserRole.supplier
            ? l10n.verifySupplierBody
            : l10n.verifyClientBody,
      );
    } else {
      setState(() => _error = auth.errorMessage);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? _bgColorDark : _bgColorLight;
    final cardColor = isDark ? _cardColorDark : _cardColorLight;
    final textColor = isDark ? Colors.white : const Color(0xFF1A2332);
    final textSecondary = isDark ? const Color(0xFF8899AA) : _textSecondaryLight;
    final localeProvider = Provider.of<LocaleProvider>(context);
    final isArabic = localeProvider.locale.languageCode == 'ar';

    return Scaffold(
      backgroundColor: bgColor,
      body: Stack(
        children: [
          // ── Floating particles ──
          AnimatedBuilder(
            animation: _particleCtrl,
            builder: (context, _) => CustomPaint(
              size: MediaQuery.of(context).size,
              painter: _ParticlePainter(
                particles: _particles,
                progress: _particleCtrl.value,
                color: isDark ? _lightBlue : _darkBlue,
              ),
            ),
          ),

          // ── Gradient overlay ──
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [bgColor.withOpacity(0.7), bgColor],
                ),
              ),
            ),
          ),

          // ── Main content ──
          SafeArea(
            child: FadeTransition(
              opacity: _fadeAnim,
              child: SlideTransition(
                position: _slideAnim,
                child: _success
                    ? _buildSuccessState(l10n, isDark, textColor, isArabic)
                    : _buildForm(l10n, isDark, cardColor, textColor, textSecondary, isArabic, localeProvider),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Success State ──────────────────────────────────────────
  Widget _buildSuccessState(AppLocalizations l10n, bool isDark, Color textColor, bool isArabic) {
    final isSupplier = _selectedRole == UserRole.supplier;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
      child: AnimatedBuilder(
        animation: _successCtrl,
        builder: (context, child) => Opacity(
          opacity: _successFade.value,
          child: child,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(height: 20),
            // Animated icon
            ScaleTransition(
              scale: _successScale,
              child: Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isSupplier
                        ? [_darkBlue.withOpacity(0.15), _lightBlue.withOpacity(0.1)]
                        : [Colors.green.withOpacity(0.15), Colors.green.withOpacity(0.08)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isSupplier
                        ? _lightBlue.withOpacity(0.35)
                        : Colors.green.withOpacity(0.35),
                    width: 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: (isSupplier ? _lightBlue : Colors.green).withOpacity(0.2),
                      blurRadius: 20,
                      spreadRadius: 3,
                    ),
                  ],
                ),
                child: Center(
                  child: Text(
                    isSupplier ? '⏳' : '📩',
                    style: const TextStyle(fontSize: 44),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 28),
            Text(
              isSupplier ? l10n.supplierReviewPending : l10n.checkYourEmail,
              style: GoogleFonts.cairo(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: textColor,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              isSupplier
                  ? l10n.supplierReviewBody
                  : '${l10n.verificationSentTo}\n${_emailCtrl.text}\n\n${l10n.pleaseConfirmToLogin}',
              style: GoogleFonts.cairo(
                color: isDark ? const Color(0xFF8899AA) : _textSecondaryLight,
                fontSize: 14,
                height: 1.6,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            // Important note
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _lightBlue.withOpacity(0.08),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _lightBlue.withOpacity(0.3)),
              ),
              child: Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.warning_amber_rounded,
                          color: _lightBlue, size: 18),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          l10n.verificationImportant(_emailCtrl.text),
                          style: GoogleFonts.cairo(
                            color: _lightBlue,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (isSupplier) ...[
                    const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.info_outline_rounded,
                            color: _accentBlue, size: 16),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            l10n.supplierAfterVerify,
                            style: GoogleFonts.cairo(
                              color: _accentBlue,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 32),
            if (!isSupplier) ...[
              _buildOutlinedButton(
                label: l10n.resendVerification,
                icon: Icons.refresh_rounded,
                onPressed: () async {
                  final auth = Provider.of<AuthProvider>(context, listen: false);
                  await auth.resendVerificationEmail();
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(l10n.verificationResent),
                      backgroundColor: _darkBlue,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  );
                  NotificationService().showAuthEmailNotification(
                    title: l10n.resendLinkTitle,
                    body: l10n.resendLinkBody,
                  );
                },
              ),
              const SizedBox(height: 12),
            ],
            _buildPrimaryButton(
              label: l10n.goToLogin,
              onPressed: () => Navigator.pushReplacementNamed(context, '/login'),
              loading: false,
              icon: Icons.login_rounded,
            ),
          ],
        ),
      ),
    ));
  }

  // ─── Form ──────────────────────────────────────────────────
  Widget _buildForm(AppLocalizations l10n, bool isDark, Color cardColor, Color textColor, Color textSecondary, bool isArabic, LocaleProvider localeProvider) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: 20),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 10),

            // ── Logo with animation ──
            FadeTransition(
              opacity: _logoFade,
              child: Center(
                child: Container(
                  width: 85,
                  height: 85,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [_darkBlue.withOpacity(0.15), _lightBlue.withOpacity(0.1)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    shape: BoxShape.circle,
                    border: Border.all(color: _lightBlue.withOpacity(0.3), width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: _lightBlue.withOpacity(0.15),
                        blurRadius: 20,
                        spreadRadius: 3,
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.business_rounded,
                      color: _lightBlue,
                      size: 42,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // ── Role Selection Cards ──
            AnimatedBuilder(
              animation: _staggerCtrl,
              builder: (context, child) => Opacity(
                opacity: _roleFade.value,
                child: Transform.translate(
                  offset: _roleSlide.value,
                  child: child,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    _buildRoleTab(
                      role: UserRole.client,
                      label: l10n.roleUser,
                      description: l10n.roleUserDesc,
                      icon: Icons.person_outline_rounded,
                      selected: _selectedRole == UserRole.client,
                      onTap: () => setState(() => _selectedRole = UserRole.client),
                      isDark: isDark,
                    ),
                    const SizedBox(width: 12),
                    _buildRoleTab(
                      role: UserRole.supplier,
                      label: l10n.roleSupplier,
                      description: l10n.roleSupplierDesc,
                      icon: Icons.local_shipping_outlined,
                      selected: _selectedRole == UserRole.supplier,
                      onTap: () => setState(() => _selectedRole = UserRole.supplier),
                      isDark: isDark,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // ── Main Card ──
            AnimatedBuilder(
              animation: _staggerCtrl,
              builder: (context, child) => Opacity(
                opacity: _cardFade.value,
                child: Transform.translate(
                  offset: _cardSlide.value,
                  child: child,
                ),
              ),
              child: FractionallySizedBox(
                widthFactor: 0.92,
                child: Container(
                  padding: const EdgeInsets.all(_cardPadding),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(_cardRadius),
                    border: Border.all(
                      color: isDark ? _borderColorDark : _borderColorLight,
                      width: 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: (isDark ? _lightBlue : _darkBlue).withOpacity(isDark ? 0.08 : 0.06),
                        blurRadius: 30,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Form Title
                      Center(
                        child: Text(
                          l10n.createAccountFor(_selectedRole == UserRole.client ? l10n.roleUser : l10n.roleSupplier),
                          style: GoogleFonts.cairo(
                            color: textColor,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),

                      if (_selectedRole == UserRole.supplier) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: _lightBlue.withOpacity(0.08),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: _lightBlue.withOpacity(0.25)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.info_outline_rounded,
                                  color: _lightBlue, size: 16),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  l10n.adminReviewInfo,
                                  style: GoogleFonts.cairo(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: _lightBlue,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                      ],

                      if (_error != null) ...[
                        _buildErrorBanner(isDark),
                        const SizedBox(height: _fieldGap),
                      ],

                      // Full Name
                      _buildTextField(
                        controller: _nameCtrl,
                        label: l10n.fullName,
                        prefixIcon: Icons.person_outline_rounded,
                        validator: Validators.fullName,
                        isDark: isDark,
                      ),
                      const SizedBox(height: _fieldGap),

                      // Email
                      _buildTextField(
                        controller: _emailCtrl,
                        label: l10n.email,
                        prefixIcon: Icons.email_outlined,
                        keyboardType: TextInputType.emailAddress,
                        validator: Validators.email,
                        isDark: isDark,
                      ),
                      const SizedBox(height: _fieldGap),

                      // Phone
                      _buildTextField(
                        controller: _phoneCtrl,
                        label: l10n.phoneOptional,
                        prefixIcon: Icons.headset_mic_outlined,
                        keyboardType: TextInputType.phone,
                        validator: Validators.phone,
                        isDark: isDark,
                      ),
                      const SizedBox(height: _fieldGap),

                      // Password
                      _buildPasswordField(
                        controller: _passCtrl,
                        label: l10n.password,
                        validator: Validators.password,
                        isDark: isDark,
                      ),
                      _buildPasswordStrengthBar(_passCtrl.text, l10n),
                      const SizedBox(height: _fieldGap),

                      // Confirm Password
                      _buildPasswordField(
                        controller: _confirmCtrl,
                        label: l10n.confirmPassword,
                        validator: Validators.confirmPassword(_passCtrl.text),
                        onFieldSubmitted: () => _submit(),
                        isDark: isDark,
                      ),

                      const SizedBox(height: 26),

                      // Create Account Button with animation
                      ScaleTransition(
                        scale: _btnScale,
                        child: _buildPrimaryButton(
                          label: l10n.createAccountTitle,
                          onPressed: _loading ? null : _submit,
                          loading: _loading,
                          icon: Icons.arrow_forward_rounded,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 28),

            // ── Sign in link ──
            FadeTransition(
              opacity: _bottomFade,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    l10n.haveAccount,
                    style: GoogleFonts.cairo(
                      color: textSecondary,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(width: 6),
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Text(
                      l10n.signIn,
                      style: GoogleFonts.cairo(
                        color: _lightBlue,
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                        decoration: TextDecoration.underline,
                        decorationColor: _lightBlue,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ));
  }

  // ─── Role Selection Tabs ──────────────────────────────────
  Widget _buildRoleTab({
    required UserRole role,
    required String label,
    required String description,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
    required bool isDark,
  }) {
    final bool isClient = role == UserRole.client;
    final Color roleColor = isClient ? _mediumBlue : _darkBlue;

    final cardBgColor = isDark
        ? (selected ? roleColor.withOpacity(0.12) : const Color(0xFF111827))
        : (selected ? roleColor.withOpacity(0.06) : Colors.white);
    final borderColor = isDark
        ? (selected ? _lightBlue : const Color(0xFF1E3A5F))
        : (selected ? _mediumBlue : const Color(0xFFD0DCE8));
    final iconBgColor = isDark
        ? (selected ? _lightBlue.withOpacity(0.2) : const Color(0xFF0F1629))
        : (selected ? _mediumBlue.withOpacity(0.12) : const Color(0xFFF0F4FA));
    final labelColor = selected ? (isDark ? _accentBlue : _mediumBlue) : (isDark ? Colors.white : const Color(0xFF1A2332));
    final descColor = isDark ? const Color(0xFF8899AA) : _textSecondaryLight;

    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: cardBgColor,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: borderColor,
              width: selected ? 2 : 1,
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: _lightBlue.withOpacity(isDark ? 0.15 : 0.1),
                      blurRadius: 15,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: iconBgColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  icon,
                  size: 22,
                  color: selected ? (isDark ? _accentBlue : _mediumBlue) : (isDark ? const Color(0xFF8899AA) : _textSecondaryLight),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                label,
                style: GoogleFonts.cairo(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: labelColor,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                description,
                style: GoogleFonts.cairo(
                  fontSize: 9,
                  fontWeight: FontWeight.w500,
                  color: descColor,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Custom Widgets ─────────────────────────────────────────
  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData prefixIcon,
    required bool isDark,
    TextInputType? keyboardType,
    bool obscure = false,
    String? Function(String?)? validator,
    VoidCallback? onFieldSubmitted,
  }) {
    final textColor = isDark ? Colors.white : const Color(0xFF1A2332);
    final fieldColor = isDark ? _fieldColorDark : _fieldColorLight;
    final borderColor = isDark ? _borderColorDark : _borderColorLight;

    return TextFormField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboardType,
      validator: validator,
      onFieldSubmitted: (_) => onFieldSubmitted?.call(),
      style: GoogleFonts.cairo(color: textColor, fontSize: 14),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.cairo(
            color: isDark ? const Color(0xFF8899AA) : _textSecondaryLight,
            fontSize: 13),
        prefixIcon: Icon(prefixIcon, color: _lightBlue, size: 20),
        filled: true,
        fillColor: fieldColor,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: borderColor, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: _lightBlue, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Colors.red, width: 1),
        ),
      ),
    );
  }

  Widget _buildPasswordField({
    required TextEditingController controller,
    required String label,
    required bool isDark,
    String? Function(String?)? validator,
    VoidCallback? onFieldSubmitted,
  }) {
    final textColor = isDark ? Colors.white : const Color(0xFF1A2332);
    final fieldColor = isDark ? _fieldColorDark : _fieldColorLight;
    final borderColor = isDark ? _borderColorDark : _borderColorLight;

    return StatefulBuilder(
      builder: (context, localSetState) {
        return _PasswordFieldContent(
          controller: controller,
          label: label,
          isDark: isDark,
          textColor: textColor,
          fieldColor: fieldColor,
          borderColor: borderColor,
          validator: validator,
          onFieldSubmitted: onFieldSubmitted,
        );
      },
    );
  }

  Widget _buildPrimaryButton({
    required String label,
    required VoidCallback? onPressed,
    required bool loading,
    required IconData icon,
  }) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        height: 54,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [_darkBlue, _mediumBlue, _lightBlue],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: _darkBlue.withOpacity(0.35),
              blurRadius: 15,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (loading)
              const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Colors.white,
                ),
              )
            else ...[
              Text(
                label,
                style: GoogleFonts.cairo(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 8),
              Icon(icon, color: Colors.white, size: 20),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildOutlinedButton({
    required String label,
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        height: 50,
        decoration: BoxDecoration(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _lightBlue, width: 1.5),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: _lightBlue, size: 18),
            const SizedBox(width: 8),
            Text(
              label,
              style: GoogleFonts.cairo(
                color: _lightBlue,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPasswordStrengthBar(String password, AppLocalizations l10n) {
    int strength = 0;
    if (password.length >= 8) strength++;
    if (password.contains(RegExp(r'[A-Z]'))) strength++;
    if (password.contains(RegExp(r'[0-9]'))) strength++;
    if (password.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>]'))) strength++;

    String getLabel(int s) {
      switch (s) {
        case 0:
        case 1:
          return l10n.passwordStrengthWeak;
        case 2:
          return l10n.passwordStrengthFair;
        case 3:
          return l10n.passwordStrengthGood;
        default:
          return l10n.passwordStrengthStrong;
      }
    }

    Color getBarColor(int index) {
      if (index < strength) {
        if (strength <= 1) return Colors.red;
        if (strength == 2) return Colors.orange;
        if (strength == 3) return _lightBlue;
        return Colors.green;
      }
      return Theme.of(context).brightness == Brightness.dark
          ? const Color(0xFF1E3A5F)
          : const Color(0xFFD0DCE8);
    }

    if (password.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: List.generate(
              4,
              (index) => Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  height: 4,
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  decoration: BoxDecoration(
                    color: getBarColor(index),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            getLabel(strength),
            style: GoogleFonts.cairo(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: getBarColor(strength - 1),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorBanner(bool isDark) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.red.withOpacity(isDark ? 0.1 : 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.red.withOpacity(0.35)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.red.withOpacity(0.15),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.error_outline, color: Colors.red, size: 16),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _error!,
              style: GoogleFonts.cairo(color: Colors.red, fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Password Field Widget ──────────────────────────────────
class _PasswordFieldContent extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final bool isDark;
  final Color textColor;
  final Color fieldColor;
  final Color borderColor;
  final String? Function(String?)? validator;
  final VoidCallback? onFieldSubmitted;

  const _PasswordFieldContent({
    required this.controller,
    required this.label,
    required this.isDark,
    required this.textColor,
    required this.fieldColor,
    required this.borderColor,
    this.validator,
    this.onFieldSubmitted,
  });

  @override
  State<_PasswordFieldContent> createState() => _PasswordFieldContentState();
}

class _PasswordFieldContentState extends State<_PasswordFieldContent> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      obscureText: _obscure,
      validator: widget.validator,
      onFieldSubmitted: (_) => widget.onFieldSubmitted?.call(),
      style: GoogleFonts.cairo(color: widget.textColor, fontSize: 14),
      decoration: InputDecoration(
        labelText: widget.label,
        labelStyle: GoogleFonts.cairo(
            color: widget.isDark ? const Color(0xFF8899AA) : _textSecondaryLight,
            fontSize: 13),
        prefixIcon: const Icon(Icons.lock_outline_rounded, color: _lightBlue, size: 20),
        suffixIcon: GestureDetector(
          onTap: () => setState(() => _obscure = !_obscure),
          child: Icon(
            _obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
            color: const Color(0xFF8899AA),
            size: 20,
          ),
        ),
        filled: true,
        fillColor: widget.fieldColor,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: widget.borderColor, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: _lightBlue, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Colors.red, width: 1),
        ),
      ),
    );
  }
}

// ─── Floating Particle Model ─────────────────────────────────
class _FloatingParticle {
  final double x, y, size, speed, opacity;
  _FloatingParticle({
    required this.x,
    required this.y,
    required this.size,
    required this.speed,
    required this.opacity,
  });
}

// ─── Particle Painter ────────────────────────────────────────
class _ParticlePainter extends CustomPainter {
  final List<_FloatingParticle> particles;
  final double progress;
  final Color color;

  _ParticlePainter({
    required this.particles,
    required this.progress,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in particles) {
      final x = p.x * size.width;
      final y = ((p.y + progress * p.speed) % 1.0) * size.height;
      final paint = Paint()
        ..color = color.withOpacity(p.opacity)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(Offset(x, y), p.size, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ParticlePainter oldDelegate) =>
      oldDelegate.progress != progress;
}
