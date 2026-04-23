// ============================================================
// login_screen.dart  — Premium Login UI with Animations,
//   Dark/Light Toggle & Language Switcher
// ============================================================

import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:tiez/features/home/main_shell.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/auth_widgets.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../providers/locale_provider.dart';
import 'register_screen.dart';
import 'forgot_password_screen.dart';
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
const _cardRadius = 28.0;
const _fieldGap = 12.0;

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _loading = false;
  bool _googleLoading = false;
  String? _error;
  DateTime? _lastPressed;

  // ── Main entrance animation ──
  late final AnimationController _animCtrl;
  late final Animation<double> _fadeAnim;
  late final Animation<Offset> _slideAnim;

  // ── Staggered field animations ──
  late final AnimationController _staggerCtrl;
  late final Animation<double> _headerFade;
  late final Animation<double> _cardFade;
  late final Animation<Offset> _cardSlide;
  late final Animation<double> _bottomFade;

  // ── Button press animation ──
  late final AnimationController _loginBtnCtrl;
  late final Animation<double> _loginBtnScale;

  // ── Google button animation ──
  late final AnimationController _googleBtnCtrl;
  late final Animation<double> _googleBtnScale;

  // ── Success animation (after login) ──
  late final AnimationController _successCtrl;
  late final Animation<double> _successScale;
  bool _showSuccess = false;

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
            begin: const Offset(0, 0.08), end: Offset.zero)
        .animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOutCubic));

    // Staggered animations
    _staggerCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1200));
    _headerFade = Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(parent: _staggerCtrl, curve: const Interval(0.0, 0.3, curve: Curves.easeOut)));
    _cardFade = Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(parent: _staggerCtrl, curve: const Interval(0.2, 0.6, curve: Curves.easeOut)));
    _cardSlide = Tween<Offset>(begin: const Offset(0, 30), end: Offset.zero).animate(
        CurvedAnimation(parent: _staggerCtrl, curve: const Interval(0.2, 0.6, curve: Curves.easeOutCubic)));
    _bottomFade = Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(parent: _staggerCtrl, curve: const Interval(0.5, 1.0, curve: Curves.easeOut)));

    // Button animations
    _loginBtnCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 150));
    _loginBtnScale = Tween<double>(begin: 1.0, end: 0.95).animate(
        CurvedAnimation(parent: _loginBtnCtrl, curve: Curves.easeInOut));

    _googleBtnCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 150));
    _googleBtnScale = Tween<double>(begin: 1.0, end: 0.95).animate(
        CurvedAnimation(parent: _googleBtnCtrl, curve: Curves.easeInOut));

    // Success animation
    _successCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _successScale = Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(parent: _successCtrl, curve: Curves.elasticOut));

    // Floating particles
    _particleCtrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 10))
      ..repeat();
    final rng = Random();
    for (int i = 0; i < 15; i++) {
      _particles.add(_FloatingParticle(
        x: rng.nextDouble(),
        y: rng.nextDouble(),
        size: rng.nextDouble() * 4 + 2,
        speed: rng.nextDouble() * 0.3 + 0.1,
        opacity: rng.nextDouble() * 0.3 + 0.05,
      ));
    }

    _animCtrl.forward();
    _staggerCtrl.forward();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _staggerCtrl.dispose();
    _loginBtnCtrl.dispose();
    _googleBtnCtrl.dispose();
    _successCtrl.dispose();
    _particleCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _loading = true; _error = null; });

    // Animate button press
    await _loginBtnCtrl.forward();
    _loginBtnCtrl.reverse();

    final auth = Provider.of<AuthProvider>(context, listen: false);
    final success = await auth.signIn(_emailCtrl.text, _passwordCtrl.text);

    if (!mounted) return;
    setState(() => _loading = false);

    if (success) {
      // Show success animation before navigating
      setState(() => _showSuccess = true);
      _successCtrl.forward();
      await Future.delayed(const Duration(milliseconds: 800));
      if (!mounted) return;
      _navigateByRole(auth.user?.role.name ?? 'client');
    } else {
      setState(() => _error = auth.errorMessage);
    }
  }

  Future<void> _signInWithGoogle() async {
    setState(() { _googleLoading = true; _error = null; });

    // Animate button press
    await _googleBtnCtrl.forward();
    _googleBtnCtrl.reverse();

    final auth = Provider.of<AuthProvider>(context, listen: false);
    final success = await auth.signInWithGoogle();

    if (!mounted) return;
    setState(() => _googleLoading = false);

    if (success) {
      setState(() => _showSuccess = true);
      _successCtrl.forward();
      await Future.delayed(const Duration(milliseconds: 800));
      if (!mounted) return;
      _navigateByRole(auth.user?.role.name ?? 'client');
    } else {
      setState(() => _error = auth.errorMessage);
    }
  }

  void _navigateByRole(String role) {
    switch (role) {
      case 'admin':
        Navigator.pushReplacementNamed(context, '/admin');
        break;
      case 'supplier':
        Navigator.pushReplacementNamed(context, '/supplier');
        break;
      default:
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const MainShell()),
        );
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

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        final now = DateTime.now();
        if (_lastPressed == null ||
            now.difference(_lastPressed!) > const Duration(seconds: 2)) {
          _lastPressed = now;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(l10n.pressBackToExit, style: GoogleFonts.cairo()),
              duration: const Duration(seconds: 2),
              backgroundColor: isDark ? _cardColorDark : _darkBlue,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          );
          return;
        }
        SystemNavigator.pop();
      },
      child: Scaffold(
        backgroundColor: bgColor,
        body: Stack(
          children: [
            // ── Floating particles background ──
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
                    colors: [
                      bgColor.withOpacity(0.7),
                      bgColor,
                    ],
                  ),
                ),
              ),
            ),

            // ── Main content ──
            SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: FadeTransition(
                  opacity: _fadeAnim,
                  child: SlideTransition(
                    position: _slideAnim,
                    child: Column(
                      children: [
                        // ── Top Bar: Theme + Language ──
                        _buildTopBar(isDark, isArabic, localeProvider, l10n),

                        const SizedBox(height: 12),

                        // ── Header ──
                        FadeTransition(
                          opacity: _headerFade,
                          child: AuthHeader(
                            title: l10n.welcome,
                            subtitle: l10n.signInToContinue,
                          ),
                        ),

                        const SizedBox(height: 32),

                        // ── Form Card ──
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
                              padding: const EdgeInsets.all(22),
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
                              child: Form(
                                key: _formKey,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    // Card title
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(10),
                                          decoration: BoxDecoration(
                                            gradient: LinearGradient(
                                              colors: [_darkBlue.withOpacity(0.15), _lightBlue.withOpacity(0.1)],
                                            ),
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                          child: const Icon(
                                            Icons.login_rounded,
                                            color: _lightBlue,
                                            size: 20,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Text(
                                          l10n.loginTitle,
                                          style: GoogleFonts.cairo(
                                            fontSize: 17,
                                            fontWeight: FontWeight.w800,
                                            color: textColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 18),

                                    // Error banner
                                    if (_error != null) ...[
                                      _error!.contains('تأكيد') || _error!.contains('Confirm')
                                          ? _buildVerificationBanner(l10n, isDark, textColor)
                                          : _buildErrorBanner(isDark),
                                      const SizedBox(height: _fieldGap),
                                    ],

                                    // Email field
                                    _buildTextField(
                                      controller: _emailCtrl,
                                      label: l10n.email,
                                      prefixIcon: Icons.email_outlined,
                                      keyboardType: TextInputType.emailAddress,
                                      validator: Validators.email,
                                      isDark: isDark,
                                    ),
                                    const SizedBox(height: _fieldGap),

                                    // Password field
                                    _buildTextField(
                                      controller: _passwordCtrl,
                                      label: l10n.password,
                                      prefixIcon: Icons.lock_outline_rounded,
                                      obscure: true,
                                      validator: (v) => v == null || v.isEmpty ? l10n.required : null,
                                      onFieldSubmitted: () => _submit(),
                                      isDark: isDark,
                                    ),
                                    const SizedBox(height: 10),

                                    // Forgot password
                                    Align(
                                      alignment: isArabic ? Alignment.centerLeft : Alignment.centerRight,
                                      child: TextButton.icon(
                                        onPressed: () => Navigator.push(context,
                                            MaterialPageRoute(
                                                builder: (_) => const ForgotPasswordScreen())),
                                        icon: Icon(Icons.help_outline_rounded,
                                            size: 15, color: _lightBlue),
                                        label: Text(
                                          l10n.forgotPassword,
                                          style: GoogleFonts.cairo(
                                            color: _lightBlue,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        style: TextButton.styleFrom(
                                          minimumSize: Size.zero,
                                          padding: EdgeInsets.zero,
                                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 24),

                                    // Login button with press animation
                                    ScaleTransition(
                                      scale: _loginBtnScale,
                                      child: _buildPrimaryButton(
                                        label: l10n.login,
                                        onPressed: _loading ? null : _submit,
                                        loading: _loading,
                                        icon: Icons.arrow_forward_rounded,
                                        isDark: isDark,
                                      ),
                                    ),

                                    const SizedBox(height: 22),
                                    _buildDivider(isDark, l10n),
                                    const SizedBox(height: 22),

                                    // Google button with press animation
                                    ScaleTransition(
                                      scale: _googleBtnScale,
                                      child: _buildGoogleButton(l10n, isDark),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 28),

                        // ── Sign up link ──
                        FadeTransition(
                          opacity: _bottomFade,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                l10n.dontHaveAccount,
                                style: GoogleFonts.cairo(
                                  color: textSecondary,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(width: 6),
                              GestureDetector(
                                onTap: () => Navigator.push(context,
                                    MaterialPageRoute(
                                        builder: (_) => const RegisterScreen())),
                                child: Text(
                                  l10n.createNewAccount,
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
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // ── Success overlay ──
            if (_showSuccess)
              _buildSuccessOverlay(isDark),
          ],
        ),
      ),
    );
  }

  // ─── Top Bar: Settings Menu (Theme + Language) ──────────────
  Widget _buildTopBar(bool isDark, bool isArabic, LocaleProvider localeProvider,
      AppLocalizations l10n) {
    final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
    final accentColor = isDark ? _accentBlue : _darkBlue;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          PopupMenuButton<int>(
            offset: const Offset(0, 50),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            color: isDark ? _cardColorDark : Colors.white,
            elevation: 10,
            icon: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isDark
                    ? _lightBlue.withOpacity(0.08)
                    : _darkBlue.withOpacity(0.06),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isDark
                      ? _lightBlue.withOpacity(0.15)
                      : _darkBlue.withOpacity(0.1),
                  width: 1.5,
                ),
              ),
              child: Icon(Icons.settings_rounded, color: accentColor, size: 22),
            ),
            onSelected: (value) {
              if (value == 1) {
                themeProvider.toggle();
              } else if (value == 2) {
                final newLocale =
                    isArabic ? const Locale('en') : const Locale('ar');
                localeProvider.setLocale(newLocale);
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 1,
                child: Row(
                  children: [
                    Icon(
                        isDark
                            ? Icons.light_mode_rounded
                            : Icons.dark_mode_rounded,
                        color: accentColor,
                        size: 20),
                    const SizedBox(width: 12),
                    Text(isDark ? l10n.lightMode : l10n.darkMode,
                        style: GoogleFonts.cairo(
                          color: isDark ? Colors.white : const Color(0xFF1A3050),
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        )),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 2,
                child: Row(
                  children: [
                    Icon(Icons.language_rounded, color: accentColor, size: 20),
                    const SizedBox(width: 12),
                    Text(l10n.switchLanguage,
                        style: GoogleFonts.cairo(
                          color: isDark ? Colors.white : const Color(0xFF1A3050),
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        )),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ─── Success overlay ──────────────────────────────────────────
  Widget _buildSuccessOverlay(bool isDark) {
    return AnimatedBuilder(
      animation: _successCtrl,
      builder: (context, _) => Container(
        color: (isDark ? _bgColorDark : _bgColorLight).withOpacity(0.9),
        child: Center(
          child: ScaleTransition(
            scale: _successScale,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [_darkBlue, _lightBlue],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: _lightBlue.withOpacity(0.4),
                        blurRadius: 30,
                        spreadRadius: 5,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    color: Colors.white,
                    size: 50,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  '✨',
                  style: const TextStyle(fontSize: 30),
                ),
              ],
            ),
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
      style: GoogleFonts.cairo(color: textColor, fontSize: 15, fontWeight: FontWeight.w500),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.cairo(
            color: isDark ? const Color(0xFF8899AA) : _textSecondaryLight,
            fontSize: 14,
            fontWeight: FontWeight.w500),
        prefixIcon: Icon(prefixIcon, color: _lightBlue, size: 20),
        filled: true,
        fillColor: fieldColor,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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

  Widget _buildPrimaryButton({
    required String label,
    required VoidCallback? onPressed,
    required bool loading,
    required IconData icon,
    required bool isDark,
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
                  fontSize: 16,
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

  Widget _buildDivider(bool isDark, AppLocalizations l10n) {
    final dividerColor = isDark ? const Color(0xFF1E3A5F) : const Color(0xFFD0DCE8);
    final textColor = isDark ? const Color(0xFF8899AA) : _textSecondaryLight;

    return Row(
      children: [
        Expanded(child: Divider(color: dividerColor)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Text(
            l10n.or,
            style: GoogleFonts.cairo(color: textColor, fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ),
        Expanded(child: Divider(color: dividerColor)),
      ],
    );
  }

  Widget _buildGoogleButton(AppLocalizations l10n, bool isDark) {
    final bgColor = isDark ? const Color(0xFF0F1629) : Colors.white;
    final borderColor = isDark ? const Color(0xFF1E3A5F) : const Color(0xFFD0DCE8);
    final textColor = isDark ? Colors.white : const Color(0xFF1A2332);
    final iconBgColor = isDark ? const Color(0xFF111827) : const Color(0xFFF0F4FA);

    return InkWell(
      onTap: _googleLoading ? null : _signInWithGoogle,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        height: 54,
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor, width: 1),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (_googleLoading)
              const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: _lightBlue,
                ),
              )
            else ...[
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: iconBgColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: borderColor, width: 0.5),
                ),
                child: const Center(
                  child: Text(
                    'G',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF4285F4),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                l10n.signInWithGoogle,
                style: GoogleFonts.cairo(
                  color: textColor,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ],
        ),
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

  Widget _buildVerificationBanner(AppLocalizations l10n, bool isDark, Color textColor) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _lightBlue.withOpacity(0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _lightBlue.withOpacity(0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: _lightBlue.withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.mark_email_unread_rounded,
                    color: _lightBlue, size: 16),
              ),
              const SizedBox(width: 10),
              Text(
                l10n.confirmEmail,
                style: GoogleFonts.cairo(
                  color: textColor,
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _error ?? '',
            style: GoogleFonts.cairo(
              color: isDark ? const Color(0xFF8899AA) : _textSecondaryLight,
              fontSize: 12,
            ),
          ),
        ],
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
