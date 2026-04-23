import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/utils/app_theme.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/auth_widgets.dart';
import '../../providers/auth_provider.dart';
import '../../data/services/notification_service.dart';


class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey   = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  bool _loading = false;
  bool _sent    = false;
  String? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _loading = true; _error = null; });

    final auth = Provider.of<AuthProvider>(context, listen: false);
    final success = await auth.sendPasswordReset(_emailCtrl.text);

    if (!mounted) return;
    setState(() => _loading = false);

    if (success) {
      setState(() => _sent = true);
      // إطلاق إشعار محلي على الهاتف
      NotificationService().showAuthEmailNotification(
        title: '🔑 رابط استعادة كلمة المرور',
        body: 'تم إرسال رابط إعادة التعيين إلى بريدك الإلكتروني بنجاح.',
      );
    } else {
      setState(() => _error = auth.errorMessage);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final onSurface = theme.colorScheme.onSurface;
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: AppBar(
          backgroundColor: theme.cardColor,
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.arrow_back_ios_new_rounded, color: onSurface, size: 20),
            onPressed: () => Navigator.pop(context),
          ),
          centerTitle: true,
          title: Text(
            'استعادة كلمة المرور',
            style: GoogleFonts.cairo(
              color: onSurface,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: _sent ? _buildSentState(theme, onSurface, isDark) : _buildForm(theme, onSurface, isDark),
          ),
        ),
    );
  }

  Widget _buildSentState(ThemeData theme, Color onSurface, bool isDark) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 100,
          height: 100,
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: onSurface.withOpacity(0.05)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(isDark ? 0.3 : 0.05),
                blurRadius: 20,
              ),
            ],
          ),
          child: const Icon(Icons.mark_email_read_rounded,
              color: AppTheme.accent, size: 48),
        ),
        const SizedBox(height: 32),
        Text(
          'تم الإرسال!',
          style: GoogleFonts.cairo(
            fontSize: 28,
            fontWeight: FontWeight.w900,
            color: onSurface,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'تم إرسال رابط إعادة تعيين كلمة المرور إلى:\n'
          '${_emailCtrl.text.trim()}\n\n'
          'تحقق من بريدك الإلكتروني واتبع الرابط.',
          style: GoogleFonts.cairo(
            fontSize: 15,
            color: onSurface.withOpacity(0.7),
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.amber.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.amber.withOpacity(0.3)),
          ),
          child: Row(
            children: [
              const Icon(Icons.info_outline_rounded, color: Colors.amber, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'ملاحظة: إذا لم تجد الرسالة، يرجى التحقق من مجلد البريد العشوائي (Spam).',
                  style: GoogleFonts.cairo(
                    color: isDark ? Colors.amber.shade200 : Colors.amber.shade900,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 48),
        PrimaryButton(
          label: 'العودة لتسجيل الدخول',
          onPressed: () => Navigator.pop(context),
          icon: Icons.login_rounded,
        ),
      ],
    );
  }

  Widget _buildForm(ThemeData theme, Color onSurface, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AuthHeader(
          title: 'نسيت كلمة المرور؟',
          subtitle: 'أدخل بريدك الإلكتروني وسنرسل لك رابطاً لإعادة التعيين.',
        ),
        const SizedBox(height: 48),

        if (_error != null) ...[
          ErrorBanner(message: _error!),
          const SizedBox(height: 20),
        ],

        Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: onSurface.withOpacity(0.05)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(isDark ? 0.4 : 0.05),
                blurRadius: 40,
                offset: const Offset(0, 20),
              ),
            ],
          ),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                AppTextField(
                  controller: _emailCtrl,
                  label: 'البريد الإلكتروني',
                  prefixIcon: Icons.email_rounded,
                  keyboardType: TextInputType.emailAddress,
                  validator: Validators.email,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _submit(),
                ),
                const SizedBox(height: 32),
                PrimaryButton(
                  label: 'إرسال رابط الاستعادة',
                  onPressed: _loading ? null : _submit,
                  loading: _loading,
                  icon: Icons.send_rounded,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
