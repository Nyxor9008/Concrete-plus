// ============================================================
// supplier_dashboard_screen.dart
// لوحة تحكم المورد — الشاشة الرئيسية بعد تسجيل دخول المورد المفعّل
// ============================================================

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/utils/app_theme.dart';
import '../../data/models/currency.dart';
import '../../data/models/supplier_product.dart';
import '../../data/services/auth_service.dart';
import '../../data/services/notification_service_db.dart'; // Add for unread notifications
import '../../data/services/supplier_service.dart';
import '../../providers/auth_provider.dart';
import '../home/notification_screen.dart'; // Add for navigation to notifications
import 'supplier_price_editor_screen.dart';
import '../orders/supplier_requests_screen.dart';

class SupplierDashboardScreen extends StatefulWidget {
  const SupplierDashboardScreen({super.key});

  @override
  State<SupplierDashboardScreen> createState() =>
      _SupplierDashboardScreenState();
}

class _SupplierDashboardScreenState extends State<SupplierDashboardScreen> {
  final _service = SupplierService();
  List<SupplierProduct> _products = [];
  bool _loading = true;

  // For unread notifications count
  int _unreadCount = 0;
  StreamSubscription? _notifSub;
  DateTime? _lastPressed;

  @override
  void initState() {
    super.initState();
    // تحميل قائمة المنتجات عند فتح الشاشة
    _loadProducts();
    _listenToUnreadCount();
  }

  void _listenToUnreadCount() {
    final supplierId = Provider.of<AuthProvider>(context, listen: false).user?.uid ?? '';
    if (supplierId.isEmpty) return;
    _notifSub = NotificationServiceDB()
        .unreadCountStream(supplierId)
        .listen((count) {
          if (mounted) setState(() => _unreadCount = count);
        });
  }

  @override
  void dispose() {
    _notifSub?.cancel();
    super.dispose();
  }

  // ── جلب منتجات المورد من Firestore ───────────────────────
  Future<void> _loadProducts() async {
    final supplierId =
        Provider.of<AuthProvider>(context, listen: false).user?.uid ?? '';
    final products = await _service.getSupplierProducts(supplierId);
    if (!mounted) return;
    setState(() {
      _products = products;
      _loading = false;
    });
  }

  // ── حذف منتج بعد تأكيد المستخدم ──────────────────────────
  Future<void> _deleteProduct(SupplierProduct product) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('حذف المنتج',
            style: GoogleFonts.cairo(fontWeight: FontWeight.w700)),
        content: Text('هل تريد حذف "${product.materialType.label}"؟',
            style: GoogleFonts.cairo()),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('إلغاء', style: GoogleFonts.cairo()),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('حذف',
                style: GoogleFonts.cairo(color: AppTheme.error)),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    await _service.deleteProduct(product.id!);
    await _loadProducts(); // تحديث القائمة بعد الحذف
  }

  @override
  Widget build(BuildContext context) {
    final user = Provider.of<AuthProvider>(context).user;
    final theme = Theme.of(context);
    final primaryColor = theme.textTheme.bodyLarge?.color ?? Colors.white;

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
              content: Text('اضغط مرتين للخروج', style: GoogleFonts.cairo()),
              duration: const Duration(seconds: 2),
            ),
          );
          return;
        }
        SystemNavigator.pop();
      },
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          // خلفية داكنة متسقة مع باقي التطبيق
          backgroundColor: theme.scaffoldBackgroundColor,
          body: SafeArea(
            child: Column(
              children: [
                _buildHeader(user?.fullName ?? '', theme, primaryColor),
                Expanded(
                  child: _loading
                      ? const Center(
                          child: CircularProgressIndicator(
                              color: AppTheme.accent))
                      : _buildBody(theme, primaryColor),
                ),
              ],
            ),
          ),
          // زر إضافة منتج جديد
          floatingActionButton: FloatingActionButton.extended(
            backgroundColor: AppTheme.accent,
            onPressed: _navigateToEditor,
            icon: const Icon(Icons.add_rounded, color: Colors.white),
            label: Text('إضافة سعر',
                style: GoogleFonts.cairo(
                    color: Colors.white, fontWeight: FontWeight.w700)),
          ),
        ),
      ),
    );
  }

  // ── الرأسية (Header) ─────────────────────────────────────
  Widget _buildHeader(String name, ThemeData theme, Color primaryColor) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      child: Row(
        children: [
          // أيقونة المورد مع دائرة ملونة
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppTheme.accent.withOpacity(0.15),
              shape: BoxShape.circle,
              border: Border.all(
                  color: AppTheme.accent.withOpacity(0.5)),
            ),
            child: const Center(
              child: Icon(Icons.business_rounded,
                  color: AppTheme.accent, size: 24),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: GoogleFonts.cairo(
                    color: primaryColor,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  'لوحة تحكم المورد',
                  style: GoogleFonts.cairo(
                    color: primaryColor.withOpacity(0.4),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          // أيقونة الإشعارات مع Badge
          GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const NotificationScreen()),
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: theme.cardColor,
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(color: theme.dividerColor),
                  ),
                  child: Icon(Icons.notifications_outlined, color: primaryColor, size: 20),
                ),
                if (_unreadCount > 0)
                  Positioned(
                    top: -4,
                    left: -4,
                    child: Container(
                      constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                      decoration: BoxDecoration(
                        color: AppTheme.error,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: theme.scaffoldBackgroundColor, width: 1.5),
                      ),
                      child: Text(
                        _unreadCount > 99 ? '99+' : '$_unreadCount',
                        style: GoogleFonts.cairo(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          // زر تسجيل الخروج
          IconButton(
            onPressed:() async {
              await AuthService().signOut();
              if (context.mounted) {
                Navigator.pushNamedAndRemoveUntil(
                    context, '/login', (_) => false);
              }
            },
            icon: Icon(Icons.logout_rounded,
                color: primaryColor.withOpacity(0.5)),
            tooltip: 'تسجيل الخروج',
          ),
        ],
      ),
    );
  }

  // ── محتوى الشاشة الرئيسي ─────────────────────────────────
  Widget _buildBody(ThemeData theme, Color primaryColor) {
    return RefreshIndicator(
      onRefresh: _loadProducts,
      color: AppTheme.accent,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // بطاقة ملخص الإحصاءات
            _buildSummaryCard(theme, primaryColor),
            const SizedBox(height: 24),

            // عنوان قائمة الأسعار
            Text(
              'قائمة أسعارك',
              style: GoogleFonts.cairo(
                color: primaryColor,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'اضغط على أي منتج لتعديل سعره',
              style: GoogleFonts.cairo(
                color: primaryColor.withOpacity(0.4),
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 16),

            // القائمة أو رسالة فارغة
            if (_products.isEmpty)
              _buildEmptyState(primaryColor)
            else
              ..._products.map((p) => _buildProductCard(p, theme, primaryColor)),

            // مساحة إضافية في الأسفل (فوق الـ FAB)
            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }

  // ── بطاقة ملخص الإحصاءات ─────────────────────────────────
  Widget _buildSummaryCard(ThemeData theme, Color primaryColor) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.accent.withOpacity(0.15),
            AppTheme.primary.withOpacity(0.2),
          ],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.accent.withOpacity(0.3)),
      ),
      child: Row(
          children: [
            // عدد المنتجات المدرجة
            _buildStatItem(
                icon: Icons.inventory_2_outlined,
                label: 'منتجات مدرجة',
                value: '${_products.length}', primaryColor: primaryColor),
            // خط فاصل رأسي
            Container(
              width: 1,
              height: 50,
              color: primaryColor.withOpacity(0.1),
              margin: const EdgeInsets.symmetric(horizontal: 16),
            ),
            // حالة الحساب
            _buildStatItem(
                icon: Icons.verified_outlined,
                label: 'حالة الحساب',
                value: 'نشط ✅', primaryColor: primaryColor),
            // خط فاصل رأسي
            Container(
              width: 1,
              height: 50,
              color: primaryColor.withOpacity(0.1),
              margin: const EdgeInsets.symmetric(horizontal: 16),
            ),
            // زر الطلبات الواردة
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const SupplierRequestsScreen(),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Icon(Icons.inbox_outlined, color: AppTheme.accent, size: 22),
                        if (_unreadCount > 0)
                          Positioned(
                            top: -4,
                            right: -4,
                            child: Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: AppTheme.error,
                                shape: BoxShape.circle,
                                border: Border.all(color: theme.scaffoldBackgroundColor, width: 1.5),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text('الطلبات',
                        style: GoogleFonts.cairo(
                          color: primaryColor,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        )),
                    Text('الواردة',
                        style: GoogleFonts.cairo(
                          color: primaryColor.withOpacity(0.5),
                          fontSize: 11,
                        )),
                  ],
                ),
              ),
            ),
          ],
        ),
    );
  }

  // ── عنصر إحصاء ───────────────────────────────────────────
  Widget _buildStatItem(
      {required IconData icon,
      required String label,
      required String value, required Color primaryColor}) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(icon, color: AppTheme.accent, size: 22),
          const SizedBox(height: 6),
          Text(value,
              style: GoogleFonts.cairo(
                color: primaryColor,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              )),
          Text(label,
              style: GoogleFonts.cairo(
                color: primaryColor.withOpacity(0.5),
                fontSize: 11,
              )),
        ],
      ),
    );
  }

  // ── بطاقة منتج واحد في القائمة ───────────────────────────
  Widget _buildProductCard(SupplierProduct product, ThemeData theme, Color primaryColor) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.dividerColor),
      ),
      child: ListTile(
        isThreeLine: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        // أيقونة المادة
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: product.materialType.color.withOpacity(0.15),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(product.materialType.icon,
              color: product.materialType.color, size: 24),
        ),
        // اسم المادة
        title: Text(
          product.materialType.label,
          style: GoogleFonts.cairo(
            color: primaryColor,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
        // السعر والعملة
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${product.pricePerUnit.toStringAsFixed(2)} ${product.currency.symbol} / ${product.materialType.defaultUnit}',
              style: GoogleFonts.cairo(
                  color: AppTheme.accent,
                  fontSize: 13,
                  fontWeight: FontWeight.w700),
            ),
            // علامات إضافية - Use Wrap instead of Row to avoid overflows
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                if (product.includesVAT)
                  _buildChip('شامل الضريبة', Colors.green),
                if (product.includesDelivery)
                  _buildChip('توصيل مجاني', Colors.blue),
              ],
            ),
          ],
        ),
        // أزرار التعديل والحذف
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // زر تعديل
            IconButton(
              icon: const Icon(Icons.edit_outlined,
                  color: AppTheme.accent, size: 20),
              onPressed: () => _navigateToEditor(product: product),
              tooltip: 'تعديل السعر',
            ),
            // زر حذف
            IconButton(
              icon: Icon(Icons.delete_outline,
                  color: AppTheme.error.withOpacity(0.7), size: 20),
              onPressed: () => _deleteProduct(product),
              tooltip: 'حذف المنتج',
            ),
          ],
        ),
      ),
    );
  }

  // ── شارة صغيرة (chip) لخصائص المنتج ─────────────────────
  Widget _buildChip(String label, Color color) {
    return Container(
      margin: const EdgeInsets.only(left: 6, top: 4),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(label,
          style:
              GoogleFonts.cairo(color: color, fontSize: 10)),
    );
  }

  // ── شاشة فارغة عند عدم وجود منتجات ──────────────────────
  Widget _buildEmptyState(Color primaryColor) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 60),
        child: Column(
          children: [
            Icon(Icons.add_business_outlined,
                size: 72, color: primaryColor.withOpacity(0.2)),
            const SizedBox(height: 16),
            Text('لم تُدرج أي أسعار بعد',
                style: GoogleFonts.cairo(
                  color: primaryColor.withOpacity(0.5),
                  fontSize: 16,
                )),
            const SizedBox(height: 8),
            Text('اضغط "إضافة سعر" لبدء إدراج موادك',
                style: GoogleFonts.cairo(
                  color: primaryColor.withOpacity(0.3),
                  fontSize: 12,
                )),
          ],
        ),
      ),
    );
  }

  // ── الانتقال إلى شاشة تعديل/إضافة سعر ───────────────────
  Future<void> _navigateToEditor({SupplierProduct? product}) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => SupplierPriceEditorScreen(existingProduct: product),
      ),
    );
    // إذا تم الحفظ بنجاح، نحدّث القائمة
    if (result == true) _loadProducts();
  }
}
