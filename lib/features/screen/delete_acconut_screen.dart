import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/utils/app_theme.dart';
import '../../core/widgets/auth_widgets.dart';
import '../../providers/auth_provider.dart';


class DeleteAccountScreen extends StatefulWidget {
  const DeleteAccountScreen({super.key});

  @override
  State<DeleteAccountScreen> createState() => _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends State<DeleteAccountScreen> {
  final _passwordCtrl = TextEditingController();
  final _formKey      = GlobalKey<FormState>();
  bool _loading   = false;
  bool _confirmed = false;
  String? _error;

  @override
  void dispose() {
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _deleteAccount() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _loading = true; _error = null; });

    final auth = Provider.of<AuthProvider>(context, listen: false);

    final success = await auth.deleteAccount(_passwordCtrl.text);

    if (!mounted) return;
    setState(() => _loading = false);

    if (success) {
      // بعد الحذف AuthGate سيوجهه لـ LoginScreen تلقائياً
      Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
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
          title: const Text('حذف الحساب'),
          backgroundColor: Colors.white,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [

              // ── Warning Banner ────────────────────────────
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppTheme.error.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(16),
                  border:
                      Border.all(color: AppTheme.error.withOpacity(0.3)),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.warning_amber_rounded,
                        color: AppTheme.error, size: 48),
                    const SizedBox(height: 12),
                    Text(
                      'تحذير: هذا الإجراء لا يمكن التراجع عنه',
                      style: GoogleFonts.cairo(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.error,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    ...[
                      'سيتم حذف حسابك نهائياً',
                      'سيتم حذف جميع بياناتك ومشاريعك',
                      'لن تتمكن من استعادة حسابك بعد الحذف',
                    ].map((text) => Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            children: [
                              const Icon(Icons.remove_circle_outline,
                                  color: AppTheme.error, size: 16),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  text,
                                  style: GoogleFonts.cairo(
                                    fontSize: 13,
                                    color:
                                        AppTheme.error.withOpacity(0.8),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // ── Confirmation Checkbox ─────────────────────
              GestureDetector(
                onTap: () =>
                    setState(() => _confirmed = !_confirmed),
                child: Row(
                  children: [
                    Checkbox(
                      value: _confirmed,
                      onChanged: (v) =>
                          setState(() => _confirmed = v!),
                      activeColor: AppTheme.error,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(4)),
                    ),
                    Expanded(
                      child: Text(
                        'أفهم أن هذا الإجراء نهائي وأريد حذف حسابي',
                        style: GoogleFonts.cairo(fontSize: 14),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // ── Error ─────────────────────────────────────
              if (_error != null) ...[
                ErrorBanner(message: _error!),
                const SizedBox(height: 16),
              ],

              // ── Password Input ────────────────────────────
              Form(
                key: _formKey,
                child: AppTextField(
                  controller: _passwordCtrl,
                  label: 'أدخل كلمة مرورك للتأكيد',
                  prefixIcon: Icons.lock_outline,
                  obscure: true,
                  validator: (v) => v == null || v.isEmpty
                      ? 'كلمة المرور مطلوبة للتأكيد'
                      : null,
                  textInputAction: TextInputAction.done,
                ),
              ),
              const SizedBox(height: 32),

              // ── Delete Button ─────────────────────────────
              SizedBox(
                height: 54,
                child: ElevatedButton.icon(
                  onPressed: (_confirmed && !_loading)
                      ? _deleteAccount
                      : null,
                  icon: _loading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.delete_forever_rounded),
                  label: Text(
                    'حذف الحساب نهائياً',
                    style: GoogleFonts.cairo(
                        fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.error,
                    disabledBackgroundColor:
                        AppTheme.error.withOpacity(0.4),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    elevation: 0,
                  ),
                ),
              ),
              const SizedBox(height: 16),

              SecondaryButton(
                label: 'إلغاء — العودة',
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
