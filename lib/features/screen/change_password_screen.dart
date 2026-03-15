import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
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
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppTheme.surface,
        appBar: AppBar(
          title: const Text('تغيير كلمة المرور'),
          backgroundColor: Colors.white,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: _done ? _buildSuccess() : _buildForm(),
        ),
      ),
    );
  }

  Widget _buildSuccess() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const SizedBox(height: 60),
        Container(
          width: 88,
          height: 88,
          decoration: BoxDecoration(
            color: AppTheme.success.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.check_circle_outline,
              color: AppTheme.success, size: 44),
        ),
        const SizedBox(height: 24),
        Text('تم تغيير كلمة المرور بنجاح!',
            style: Theme.of(context).textTheme.headlineLarge,
            textAlign: TextAlign.center),
        const SizedBox(height: 12),
        Text('كلمة مرورك الجديدة فعّالة الآن.',
            style: Theme.of(context).textTheme.bodyMedium,
            textAlign: TextAlign.center),
        const SizedBox(height: 32),
        PrimaryButton(
          label: 'العودة',
          onPressed: () => Navigator.pop(context),
          icon: Icons.arrow_back_rounded,
        ),
      ],
    );
  }

  Widget _buildForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [

        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.accent.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.accent.withOpacity(0.3)),
          ),
          child: Row(
            children: [
              const Icon(Icons.security_outlined,
                  color: AppTheme.accent, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'ستحتاج إلى إدخال كلمة مرورك الحالية للتحقق من هويتك.',
                  style: TextStyle(fontSize: 13, color: AppTheme.textPrimary),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        if (_error != null) ...[
          ErrorBanner(message: _error!),
          const SizedBox(height: 16),
        ],

        Form(
          key: _formKey,
          child: Column(
            children: [
              AppTextField(
                controller: _currentCtrl,
                label: 'كلمة المرور الحالية',
                prefixIcon: Icons.lock_outline,
                obscure: true,
                validator: (v) => v == null || v.isEmpty
                    ? 'كلمة المرور الحالية مطلوبة'
                    : null,
              ),
              const SizedBox(height: 16),
              AppTextField(
                controller: _newCtrl,
                label: 'كلمة المرور الجديدة',
                prefixIcon: Icons.lock_reset_outlined,
                obscure: true,
                validator: Validators.password,
              ),
              PasswordStrengthBar(password: _newCtrl.text),
              const SizedBox(height: 16),
              AppTextField(
                controller: _confirmCtrl,
                label: 'تأكيد كلمة المرور الجديدة',
                prefixIcon: Icons.lock_clock_outlined,
                obscure: true,
                validator: Validators.confirmPassword(_newCtrl.text),
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _submit(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 32),

        PrimaryButton(
          label: 'تغيير كلمة المرور',
          onPressed: _loading ? null : _submit,
          loading: _loading,
          icon: Icons.save_outlined,
        ),
      ],
    );
  }
}
