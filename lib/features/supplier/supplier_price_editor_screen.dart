// ============================================================
// supplier_price_editor_screen.dart
// شاشة إدخال/تعديل سعر مادة للمورد
// تُستخدم لإضافة منتج جديد أو تعديل سعر منتج موجود
// ============================================================

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/utils/app_theme.dart';
import '../../data/models/currency.dart';
import '../../data/models/supplier_product.dart';
import '../../data/services/supplier_service.dart';
import '../../providers/auth_provider.dart';

class SupplierPriceEditorScreen extends StatefulWidget {
  // إذا كان null، نحن في وضع "إضافة جديد"
  // إذا كان له قيمة، نحن في وضع "تعديل موجود"
  final SupplierProduct? existingProduct;

  const SupplierPriceEditorScreen({super.key, this.existingProduct});

  @override
  State<SupplierPriceEditorScreen> createState() =>
      _SupplierPriceEditorScreenState();
}

class _SupplierPriceEditorScreenState
    extends State<SupplierPriceEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _priceController = TextEditingController();
  final _deliveryKmController = TextEditingController();
  final _notesController = TextEditingController();

  // القيم الافتراضية
  SupplierMaterialType _selectedMaterial = SupplierMaterialType.cement;
  AppCurrency _selectedCurrency = AppCurrency.sar;
  bool _includesVAT = false;
  bool _includesDelivery = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    // إذا كان في وضع التعديل، نملأ الحقول بالقيم الموجودة
    if (widget.existingProduct != null) {
      final p = widget.existingProduct!;
      _selectedMaterial  = p.materialType;
      _selectedCurrency  = p.currency;
      _includesVAT       = p.includesVAT;
      _includesDelivery  = p.includesDelivery;
      _priceController.text      = p.pricePerUnit.toString();
      _deliveryKmController.text = p.freeDeliveryKm.toString();
      _notesController.text      = p.notes ?? '';
    }
  }

  @override
  void dispose() {
    // تحرير الذاكرة عند الخروج من الشاشة
    _priceController.dispose();
    _deliveryKmController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  // ── حفظ المنتج في Firestore ───────────────────────────────
  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final user =
        Provider.of<AuthProvider>(context, listen: false).user!;

    // بناء نموذج المنتج بالقيم المُدخلة
    final product = SupplierProduct(
      id:              widget.existingProduct?.id, // null عند الإضافة الجديدة
      supplierId:      user.uid,
      supplierName:    user.fullName,
      materialType:    _selectedMaterial,
      pricePerUnit:    double.parse(_priceController.text.trim()),
      currency:        _selectedCurrency,
      includesVAT:     _includesVAT,
      includesDelivery: _includesDelivery,
      freeDeliveryKm:  double.tryParse(_deliveryKmController.text) ?? 0,
      notes:           _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
      lastUpdated:     DateTime.now(), // تحديث الطابع الزمني
    );

    try {
      // upsert: تحديث إن كان موجوداً، إضافة إن كان جديداً
      await SupplierService().upsertProduct(product);
      if (!mounted) return;
      // إرجاع true لإعلام الشاشة السابقة بأن الحفظ نجح
      Navigator.pop(context, true);
    } catch (e) {
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('حدث خطأ أثناء الحفظ: $e',
            style: GoogleFonts.cairo()),
        backgroundColor: AppTheme.error,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existingProduct != null;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primaryColor = theme.textTheme.bodyLarge?.color ?? Colors.black;

    return Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: AppBar(
          backgroundColor: theme.appBarTheme.backgroundColor ?? theme.scaffoldBackgroundColor,
          elevation: 0,
          title: Text(
            isEdit ? 'تعديل السعر' : 'إضافة سعر جديد',
            style: GoogleFonts.cairo(
                color: primaryColor, fontWeight: FontWeight.w700),
          ),
          iconTheme: IconThemeData(color: primaryColor),
        ),
        body: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── اختيار نوع المادة ───────────────────────
                _buildSectionLabel('نوع المادة', primaryColor),
                _buildMaterialPicker(isDark),
                const SizedBox(height: 20),

                // ── السعر ───────────────────────────────────
                _buildSectionLabel('السعر لكل وحدة قياس', primaryColor),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // حقل إدخال السعر
                    Expanded(
                      flex: 2,
                      child: _buildTextField(
                        controller: _priceController,
                        hint: 'مثال: 35.00',
                        isNumber: true,
                        primaryColor: primaryColor,
                        isDark: isDark,
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return 'مطلوب';
                          if (double.tryParse(v.trim()) == null) return 'رقم غير صحيح';
                          if (double.parse(v.trim()) <= 0) return 'يجب أن يكون > 0';
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    // اختيار العملة
                    Expanded(
                      flex: 1,
                      child: _buildCurrencyDropdown(primaryColor, isDark),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                // وحدة القياس المطابقة (معلوماتية فقط)
                Text(
                  'وحدة القياس: ${_selectedMaterial.defaultUnit}',
                  style: GoogleFonts.cairo(
                    color: AppTheme.accent.withOpacity(0.8),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 20),

                // ── خيارات إضافية (switch) ─────────────────
                _buildSectionLabel('خيارات إضافية', primaryColor),
                _buildToggleTile(
                  label: 'السعر شامل ضريبة القيمة المضافة (15%)',
                  icon: Icons.receipt_long_outlined,
                  value: _includesVAT,
                  onChanged: (v) => setState(() => _includesVAT = v),
                  primaryColor: primaryColor,
                  isDark: isDark,
                ),
                _buildToggleTile(
                  label: 'يشمل التوصيل',
                  icon: Icons.local_shipping_outlined,
                  value: _includesDelivery,
                  onChanged: (v) => setState(() => _includesDelivery = v),
                  primaryColor: primaryColor,
                  isDark: isDark,
                ),

                // ── نطاق التوصيل المجاني (يظهر فقط إذا شمل التوصيل) ──
                if (_includesDelivery) ...[
                  const SizedBox(height: 12),
                  _buildSectionLabel('نطاق التوصيل المجاني (كيلومتر)', primaryColor),
                  _buildTextField(
                    controller: _deliveryKmController,
                    hint: 'مثال: 30',
                    isNumber: true,
                    primaryColor: primaryColor,
                    isDark: isDark,
                  ),
                ],

                const SizedBox(height: 20),

                // ── ملاحظات اختيارية ────────────────────────
                _buildSectionLabel('ملاحظات (اختياري)', primaryColor),
                _buildTextField(
                  controller: _notesController,
                  hint: 'مثال: متوفر يومياً من 8 صباحاً حتى 6 مساءً',
                  maxLines: 3,
                  primaryColor: primaryColor,
                  isDark: isDark,
                ),

                const SizedBox(height: 32),

                // ── زر الحفظ ────────────────────────────────
                GestureDetector(
                  onTap: _saving ? null : _save,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppTheme.accent, Color(0xFFFFB347)],
                      ),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.accent.withOpacity(0.4),
                          blurRadius: 20,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Center(
                      child: _saving
                          ? const CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2)
                          : Text(
                              isEdit ? 'تحديث السعر' : 'إضافة السعر',
                              style: GoogleFonts.cairo(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
    );
  }

  // ── عنوان قسم ────────────────────────────────────────────
  Widget _buildSectionLabel(String text, Color primaryColor) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text,
        style: GoogleFonts.cairo(
          color: primaryColor.withOpacity(0.7),
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  // ── حقل نص مُنسَّق ───────────────────────────────────────
  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required Color primaryColor,
    required bool isDark,
    bool isNumber = false,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: isNumber
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.multiline,
      inputFormatters: isNumber
          ? [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))]
          : null,
      maxLines: maxLines,
      style: GoogleFonts.cairo(color: primaryColor, fontSize: 15),
      textDirection: isNumber ? TextDirection.ltr : TextDirection.rtl,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.cairo(
            color: primaryColor.withOpacity(isDark ? 0.4 : 0.6), fontSize: 13),
        filled: true,
        fillColor: isDark ? Colors.white.withOpacity(0.06) : AppTheme.surfaceLight,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: isDark ? Colors.transparent : AppTheme.borderLight),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: isDark ? Colors.white.withOpacity(0.1) : AppTheme.borderLight),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.accent, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.error, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.error, width: 1.5),
        ),
        errorStyle: GoogleFonts.cairo(color: AppTheme.error, fontSize: 11),
      ),
      validator: validator,
    );
  }

  // ── اختيار نوع المادة (بطاقات أفقية) ────────────────────
  Widget _buildMaterialPicker(bool isDark) {
    return SizedBox(
      height: 80,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: SupplierMaterialType.values.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (_, i) {
          final type = SupplierMaterialType.values[i];
          final isSelected = _selectedMaterial == type;
          final Color unselectedColor = isDark ? Colors.white.withOpacity(0.4) : AppTheme.textSecondary;
          return GestureDetector(
            onTap: () => setState(() => _selectedMaterial = type),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 80,
              decoration: BoxDecoration(
                color: isSelected
                    ? type.color.withOpacity(0.2)
                    : (isDark ? Colors.white.withOpacity(0.05) : AppTheme.surfaceLight),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected ? type.color : (isDark ? Colors.white.withOpacity(0.1) : AppTheme.borderLight),
                  width: isSelected ? 1.5 : 1,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(type.icon,
                      color: isSelected ? type.color : unselectedColor,
                      size: 24),
                  const SizedBox(height: 4),
                  Text(type.label,
                      style: GoogleFonts.cairo(
                        color: isSelected ? type.color : unselectedColor,
                        fontSize: 9,
                        fontWeight: FontWeight.w600,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 2),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ── قائمة منسدلة لاختيار العملة ──────────────────────────
  Widget _buildCurrencyDropdown(Color primaryColor, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.06) : AppTheme.surfaceLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDark ? Colors.white.withOpacity(0.1) : AppTheme.borderLight),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<AppCurrency>(
          value: _selectedCurrency,
          dropdownColor: isDark ? const Color(0xFF1A2535) : AppTheme.surfaceLight,
          style: GoogleFonts.cairo(color: primaryColor, fontSize: 13),
          icon: const Icon(Icons.arrow_drop_down, color: AppTheme.accent),
          items: AppCurrency.values.map((c) {
            return DropdownMenuItem(
              value: c,
              child: Text('${c.flag} ${c.code}',
                  style: GoogleFonts.cairo(color: primaryColor)),
            );
          }).toList(),
          onChanged: (v) => setState(() => _selectedCurrency = v!),
        ),
      ),
    );
  }

  // ── سطر الخيار (toggle) ──────────────────────────────────
  Widget _buildToggleTile(
      {required String label,
      required IconData icon,
      required bool value,
      required Color primaryColor,
      required bool isDark,
      required ValueChanged<bool> onChanged}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.04) : AppTheme.surfaceLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDark ? Colors.white.withOpacity(0.08) : AppTheme.borderLight),
      ),
      child: SwitchListTile(
        contentPadding: EdgeInsets.zero,
        secondary: Icon(icon, color: AppTheme.accent, size: 20),
        title: Text(label,
            style: GoogleFonts.cairo(
                color: primaryColor.withOpacity(0.8), fontSize: 13)),
        value: value,
        activeColor: AppTheme.accent,
        onChanged: onChanged,
      ),
    );
  }
}
