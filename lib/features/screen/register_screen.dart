// ============================================================
// register_screen.dart
// References:
//   - Firebase Auth: https://firebase.flutter.dev/docs/auth/usage
//   - Provider: https://pub.dev/packages/provider
// ============================================================

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/utils/app_theme.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/auth_widgets.dart';
import '../../data/models/app_user.dart';
import '../../providers/auth_provider.dart';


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
        vsync: this, duration: const Duration(milliseconds: 500));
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

  // ── Submit ────────────────────────────────────────────────────
  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _loading = true; _error = null; });

    final auth = Provider.of<AuthProvider>(context, listen: false);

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
    } else {
      setState(() => _error = auth.errorMessage);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppTheme.surface,
        appBar: AppBar(
          title: const Text('إنشاء حساب جديد'),
          backgroundColor: Colors.white,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: FadeTransition(
          opacity: _fadeAnim,
          child: _success ? _buildSuccessState() : _buildForm(),
        ),
      ),
    );
  }

  // ── Success State ─────────────────────────────────────────────
  Widget _buildSuccessState() {
    final isSupplier = _selectedRole == UserRole.supplier;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              isSupplier ? '⏳' : '🎉',
              style: const TextStyle(fontSize: 64),
            ),
            const SizedBox(height: 24),
            Text(
              isSupplier ? 'طلبك قيد المراجعة' : 'تم التسجيل بنجاح!',
              style: Theme.of(context).textTheme.headlineLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              isSupplier
                  ? 'شكراً لتسجيلك كمورد.\nسيقوم المدير بمراجعة طلبك والموافقة عليه قريباً.\nسيتم إشعارك عند تفعيل حسابك.'
                  : 'تم إنشاء حسابك بنجاح!\nيمكنك الآن تسجيل الدخول.',
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            PrimaryButton(
              label: 'العودة لتسجيل الدخول',
              onPressed: () => Navigator.pushReplacementNamed(context, '/login'),
              icon: Icons.login_rounded,
            ),
          ],
        ),
      ),
    );
  }

  // ── Form ──────────────────────────────────────────────────────
  Widget _buildForm() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [

            // ── Role Selector ─────────────────────────────────
            Text('نوع الحساب',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: RoleSelectorCard(
                    role: 'client',
                    label: 'مستخدم',
                    description: 'أحسب التكاليف\nوأرسل الطلبات',
                    icon: '👤',
                    selected: _selectedRole == UserRole.client,
                    onTap: () => setState(() => _selectedRole = UserRole.client),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: RoleSelectorCard(
                    role: 'supplier',
                    label: 'مورد',
                    description: 'أعرض أسعاري\nوأستقبل الطلبات',
                    icon: '🏗️',
                    selected: _selectedRole == UserRole.supplier,
                    onTap: () => setState(() => _selectedRole = UserRole.supplier),
                  ),
                ),
              ],
            ),

            // تنبيه للمورد
            if (_selectedRole == UserRole.supplier) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.amber.shade300),
                ),
                child: Row(
                  children: [
                    const Text('⏳', style: TextStyle(fontSize: 18)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'سيتم مراجعة طلبك من قِبل المدير قبل تفعيل حسابك.',
                        style: GoogleFonts.cairo(
                            fontSize: 13, color: Colors.amber.shade900),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 24),

            // ── Personal Info ──────────────────────────────────
            Text('المعلومات الشخصية',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),

            if (_error != null) ...[
              ErrorBanner(message: _error!),
              const SizedBox(height: 16),
            ],

            AppTextField(
              controller: _nameCtrl,
              label: 'الاسم الكامل',
              hint: 'محمد أحمد',
              prefixIcon: Icons.person_outline,
              validator: Validators.fullName,
            ),
            const SizedBox(height: 14),

            AppTextField(
              controller: _emailCtrl,
              label: 'البريد الإلكتروني',
              hint: 'example@email.com',
              prefixIcon: Icons.email_outlined,
              keyboardType: TextInputType.emailAddress,
              validator: Validators.email,
            ),
            const SizedBox(height: 14),

            AppTextField(
              controller: _phoneCtrl,
              label: 'رقم الهاتف (اختياري)',
              hint: '+966 5x xxx xxxx',
              prefixIcon: Icons.phone_outlined,
              keyboardType: TextInputType.phone,
              validator: Validators.phone,
            ),
            const SizedBox(height: 24),

            // ── Password ───────────────────────────────────────
            Text('كلمة المرور',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),

            AppTextField(
              controller: _passCtrl,
              label: 'كلمة المرور',
              prefixIcon: Icons.lock_outline,
              obscure: true,
              validator: Validators.password,
            ),
            PasswordStrengthBar(password: _passCtrl.text),
            const SizedBox(height: 14),

            AppTextField(
              controller: _confirmCtrl,
              label: 'تأكيد كلمة المرور',
              prefixIcon: Icons.lock_reset_outlined,
              obscure: true,
              validator: Validators.confirmPassword(_passCtrl.text),
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 12),
            _PasswordRulesCard(),
            const SizedBox(height: 28),

            // ── Submit ─────────────────────────────────────────
            PrimaryButton(
              label: _selectedRole == UserRole.supplier
                  ? 'إرسال طلب التسجيل'
                  : 'إنشاء الحساب',
              onPressed: _loading ? null : _submit,
              loading: _loading,
              icon: _selectedRole == UserRole.supplier
                  ? Icons.send_rounded
                  : Icons.how_to_reg_rounded,
            ),
            const SizedBox(height: 20),

            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('لديك حساب بالفعل؟ ',
                    style: Theme.of(context).textTheme.bodyMedium),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Text(
                    'تسجيل الدخول',
                    style: TextStyle(
                        color: AppTheme.accent,
                        fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}

// ── Password Rules Card ───────────────────────────────────────
class _PasswordRulesCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.primary.withOpacity(0.05),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.primary.withOpacity(0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('متطلبات كلمة المرور:',
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.primary)),
          const SizedBox(height: 6),
          ...['8 أحرف على الأقل',
              'حرف كبير واحد على الأقل (A-Z)',
              'رقم واحد على الأقل (0-9)']
              .map((r) => Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: Row(
                      children: [
                        const Icon(Icons.circle,
                            size: 5, color: AppTheme.primary),
                        const SizedBox(width: 8),
                        Text(r,
                            style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.textSecondary)),
                      ],
                    ),
                  )),
        ],
      ),
    );
  }
}
