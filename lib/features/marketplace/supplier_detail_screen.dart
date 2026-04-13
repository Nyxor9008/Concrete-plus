// ============================================================
// supplier_detail_screen.dart
// بروفايل مورد تفصيلي — يعرض أسعاره وتقييماته وشروط التوصيل
// ============================================================

import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:tiez/data/models/supplier_product.dart';
import '../../core/utils/app_theme.dart';
import '../../data/models/calculation_result.dart';
import '../../data/models/currency.dart';
import '../../data/models/price_quote.dart';
import '../../data/models/supplier_review.dart';
import '../../data/services/supplier_service.dart';
import '../../providers/auth_provider.dart';

class SupplierDetailScreen extends StatefulWidget {
  final PriceQuote quote;           // عرض السعر من هذا المورد
  final MaterialQuantities quantities; // الكميات المحسوبة

  const SupplierDetailScreen({
    super.key,
    required this.quote,
    required this.quantities,
  });

  @override
  State<SupplierDetailScreen> createState() => _SupplierDetailScreenState();
}

class _SupplierDetailScreenState extends State<SupplierDetailScreen> {
  final _service = SupplierService();
  List<SupplierReview>  _reviews       = [];
  bool _loadingReviews = true;
  bool _hasReviewed    = false;

  // ✅ قائمة المنتجات الحية — تتحدث تلقائياً عبر Stream
  List<SupplierProduct> _liveProducts  = [];
  // ✅ آخر أسعار معروفة — لمعرفة أيها تغيّر
  final Map<String, double>   _lastPrices    = {};
  // ✅ المواد التي تغيّرت — نعرض شارة عليها
  final Set<String>           _changedIds    = {};

  StreamSubscription? _productsSub;

  @override
  void initState() {
    super.initState();
    _loadReviews();
    _subscribeToProducts(); // ✅ ابدأ مراقبة الأسعار فوراً
  }

  // ✅ الاشتراك في Stream أسعار هذا المورد من Firebase
  void _subscribeToProducts() {
    _productsSub = FirebaseFirestore.instance
        .collection('supplier_products')
        .where('supplierId', isEqualTo: widget.quote.supplierId)
        .snapshots()
        .listen((snap) {
          if (!mounted) return;
          final newProducts = snap.docs
              .map(SupplierProduct.fromFirestore)
              .toList();

          // تحديد المواد التي تغيّر سعرها أو أُضيفت
          final newChangedIds = <String>{};
          for (final p in newProducts) {
            final lastPrice = _lastPrices[p.id ?? p.materialType.name];
            if (lastPrice != null && lastPrice != p.pricePerUnit) {
              // سعر تغيّر
              newChangedIds.add(p.id ?? p.materialType.name);
            } else if (lastPrice == null && _liveProducts.isNotEmpty) {
              // مادة جديدة أُضيفت
              newChangedIds.add(p.id ?? p.materialType.name);
            }
            _lastPrices[p.id ?? p.materialType.name] = p.pricePerUnit;
          }

          setState(() {
            _liveProducts = newProducts;
            if (newChangedIds.isNotEmpty) {
              _changedIds.addAll(newChangedIds);
            }
          });
        });
  }

  // ✅ Pull to Refresh — يمسح شارات التحديث ويعيد تعيينها
  Future<void> _onRefresh() async {
    setState(() => _changedIds.clear());
    await Future.delayed(const Duration(milliseconds: 800));
  }

  @override
  void dispose() {
    _productsSub?.cancel();
    super.dispose();
  }

  // ── جلب تقييمات هذا المورد ───────────────────────────────
  Future<void> _loadReviews() async {
    final userId =
        Provider.of<AuthProvider>(context, listen: false).user?.uid ?? '';
    final reviews =
        await _service.getSupplierReviews(widget.quote.supplierId);
    final hasReviewed = await _service.hasUserReviewed(
        userId: userId, supplierId: widget.quote.supplierId);
    if (!mounted) return;
    setState(() {
      _reviews = reviews;
      _hasReviewed = hasReviewed;
      _loadingReviews = false;
    });
  }

  // ── عرض نافذة إضافة تقييم ────────────────────────────────
  Future<void> _showReviewDialog() async {
    double quality = 3, punctuality = 3, service = 3;
    final commentCtrl = TextEditingController();

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => Padding(
        padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom),
        child: StatefulBuilder(
          builder: (ctx, setModalState) => Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Text('أضف تقييمك',
                      style: GoogleFonts.cairo(
                          color: Theme.of(context).colorScheme.onSurface,
                          fontSize: 18,
                          fontWeight: FontWeight.w700)),
                ),
                const SizedBox(height: 20),
                // شرائط التقييم للمحاور الثلاثة
                _buildRatingRow(ctx, 'جودة المواد', quality,
                    (v) => setModalState(() => quality = v)),
                _buildRatingRow(ctx, 'دقة المواعيد', punctuality,
                    (v) => setModalState(() => punctuality = v)),
                _buildRatingRow(ctx, 'جودة الخدمة', service,
                    (v) => setModalState(() => service = v)),
                const SizedBox(height: 12),
                // حقل التعليق
                TextField(
                  controller: commentCtrl,
                  style:
                      GoogleFonts.cairo(color: Theme.of(context).colorScheme.onSurface, fontSize: 13),
                  maxLines: 2,
                  decoration: InputDecoration(
                    hintText: 'أضف تعليقاً (اختياري)',
                    hintStyle: GoogleFonts.cairo(
                        color: Theme.of(context).colorScheme.onSurface.withOpacity(0.3)),
                    filled: true,
                    fillColor: Theme.of(context).colorScheme.onSurface.withOpacity(0.06),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 20),
                // زر الإرسال
                GestureDetector(
                  onTap: () async {
                    final user =
                        Provider.of<AuthProvider>(context, listen: false)
                            .user!;
                    final review = SupplierReview(
                      supplierId:       widget.quote.supplierId,
                      userId:           user.uid,
                      userName:         user.fullName,
                      qualityScore:     quality,
                      punctualityScore: punctuality,
                      serviceScore:     service,
                      comment: commentCtrl.text.trim().isEmpty
                          ? null
                          : commentCtrl.text.trim(),
                      createdAt: DateTime.now(),
                    );
                    await _service.addReview(review);
                    if (ctx.mounted) Navigator.pop(ctx);
                    _loadReviews();
                  },
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                          colors: [AppTheme.accent, Color(0xFFFFB347)]),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: Text('إرسال التقييم',
                          style: GoogleFonts.cairo(
                              color: Colors.white,
                              fontWeight: FontWeight.w700)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── شريط تقييم (slider) لمحور واحد ──────────────────────
  Widget _buildRatingRow(BuildContext ctx, String label, double value,
      ValueChanged<double> onChanged) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          SizedBox(
            width: 100,
            child: Text(label,
                style: GoogleFonts.cairo(
                    color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7), fontSize: 12)),
          ),
          Expanded(
            child: Slider(
              value: value,
              min: 1,
              max: 5,
              divisions: 4,
              activeColor: AppTheme.accent,
              inactiveColor: Theme.of(context).colorScheme.onSurface.withOpacity(0.15),
              onChanged: onChanged,
            ),
          ),
          Text(value.toStringAsFixed(0),
              style: GoogleFonts.cairo(
                  color: AppTheme.accent,
                  fontWeight: FontWeight.w700,
                  fontSize: 14)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final quote = widget.quote;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: SafeArea(
          child: Column(
            children: [
              // ── الترويسة ────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        width: 40, height: 40,
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.onSurface.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(Icons.arrow_forward_ios_rounded,
                            color: Theme.of(context).colorScheme.onSurface, size: 18),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(quote.supplierName,
                          style: GoogleFonts.cairo(
                              color: Theme.of(context).colorScheme.onSurface,
                              fontSize: 18,
                              fontWeight: FontWeight.w700)),
                    ),
                    // زر إضافة تقييم
                    if (!_hasReviewed)
                      TextButton.icon(
                        onPressed: _showReviewDialog,
                        icon: const Icon(Icons.star_outline_rounded,
                            color: AppTheme.accent, size: 18),
                        label: Text('قيّم',
                            style: GoogleFonts.cairo(
                                color: AppTheme.accent,
                                fontWeight: FontWeight.w700)),
                      ),
                  ],
                ),
              ),

              Expanded(
                child: RefreshIndicator(
                  onRefresh: _onRefresh,
                  color: AppTheme.accent,
                  backgroundColor: Theme.of(context).cardColor,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ── بطاقة الإجمالي ──────────────────
                        _buildTotalCard(quote),
                        const SizedBox(height: 20),

                        // ── تفصيل بنود الأسعار ──────────────
                        _buildSectionTitle('تفصيل التكاليف'),

                        // ✅ إذا جاءت بيانات حية من Stream نعرضها
                        // وإلا نعرض بيانات الـ quote الأصلية
                        ...(_liveProducts.isNotEmpty
                            ? _liveProducts.map((product) {
                                // نبني QuoteItem مؤقت من المنتج الحي
                                final requiredQty = _getRequiredQty(product);
                                if (requiredQty <= 0) return const SizedBox.shrink();
                                final unitPrice = CurrencyConverter.convert(
                                  amount: product.pricePerUnit,
                                  from: product.currency,
                                  to: quote.currency,
                                );
                                final item = QuoteItem(
                                  materialType: product.materialType,
                                  quantity:     requiredQty,
                                  unit:         product.materialType.defaultUnit,
                                  unitPrice:    unitPrice,
                                  currency:     quote.currency,
                                  totalCost:    requiredQty * unitPrice,
                                  lastUpdated:  product.lastUpdated,
                                );
                                final isChanged = _changedIds
                                    .contains(product.id ?? product.materialType.name);
                                return _buildItemRow(item, isChanged: isChanged);
                              })
                            : quote.items.map((item) =>
                                _buildItemRow(item, isChanged: false))),

                        const SizedBox(height: 20),

                        // ── شروط التوصيل ─────────────────────
                        _buildDeliveryCard(quote),
                        const SizedBox(height: 20),

                        // ── ملخص التقييمات ────────────────────
                        _buildSectionTitle('تقييمات المستخدمين'),
                        _buildRatingSummary(quote),
                        const SizedBox(height: 16),

                        // ── قائمة التقييمات ───────────────────
                        if (_loadingReviews)
                          const Center(
                              child: CircularProgressIndicator(
                                  color: AppTheme.accent))
                        else if (_reviews.isEmpty)
                          Center(
                            child: Text('لا توجد تقييمات بعد',
                                style: GoogleFonts.cairo(
                                    color: Theme.of(context).colorScheme.onSurface.withOpacity(0.3))),
                          )
                        else
                          ..._reviews.map(_buildReviewCard),
                      ],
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

  // ── بطاقة الإجمالي الكبيرة ────────────────────────────────
  // ✅ دالة مساعدة: تحسب الكمية المطلوبة من المادة بناءً على نتائج الحاسبة
  double _getRequiredQty(SupplierProduct product) {
    final q = widget.quantities;
    switch (product.materialType) {
      case SupplierMaterialType.cement:   return q.cementBags;
      case SupplierMaterialType.steel:    return q.steelTons;
      case SupplierMaterialType.sand:     return q.sandM3;
      case SupplierMaterialType.gravel:   return q.gravelM3;
      case SupplierMaterialType.readyMix: return q.concreteWithWaste;
    }
  }

  // ✅ دالة مساعدة: تنسيق التاريخ للعرض
  String _formatDate(DateTime dt) {
    final now  = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 60) {
      return 'منذ ${diff.inMinutes} دقيقة';
    } else if (diff.inHours < 24) {
      final h = dt.hour.toString().padLeft(2, '0');
      final m = dt.minute.toString().padLeft(2, '0');
      return 'اليوم الساعة $h:$m';
    } else if (diff.inDays == 1) {
      return 'أمس ${dt.day}/${dt.month}/${dt.year}';
    } else {
      return '${dt.day}/${dt.month}/${dt.year}';
    }
  }

  Widget _buildTotalCard(PriceQuote quote) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [
          AppTheme.accent.withOpacity(0.15),
          AppTheme.primary.withOpacity(0.2),
        ]),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.accent.withOpacity(0.3)),
      ),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('التكلفة الإجمالية لمشروعك',
                style: GoogleFonts.cairo(
                    color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6), fontSize: 12)),
            const SizedBox(height: 4),
            Text(
              CurrencyConverter.format(
                  amount: quote.total, currency: quote.currency),
              style: GoogleFonts.cairo(
                  color: AppTheme.accent,
                  fontSize: 26,
                  fontWeight: FontWeight.w800),
            ),
            Text(
              quote.includesVAT
                  ? 'شامل ضريبة 15%'
                  : 'قبل الضريبة: ${CurrencyConverter.format(amount: quote.subtotal, currency: quote.currency)}',
              style: GoogleFonts.cairo(
                  color: Theme.of(context).colorScheme.onSurface.withOpacity(0.4), fontSize: 11),
            ),
          ]),
        ),
        if (quote.reviewCount > 0)
          Column(children: [
            const Icon(Icons.star_rounded, color: Colors.amber, size: 28),
            Text(
              quote.overallRating.toStringAsFixed(1),
              style: GoogleFonts.cairo(
                  color: Colors.amber,
                  fontSize: 20,
                  fontWeight: FontWeight.w800),
            ),
            Text('${quote.reviewCount} تقييم',
                style: GoogleFonts.cairo(
                    color: Theme.of(context).colorScheme.onSurface.withOpacity(0.4), fontSize: 10)),
          ]),
      ]),
    );
  }

  // ── عنوان قسم ────────────────────────────────────────────
  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(title,
          style: GoogleFonts.cairo(
              color: Theme.of(context).colorScheme.onSurface,
              fontSize: 16,
              fontWeight: FontWeight.w700)),
    );
  }

  // ── صف بند تكلفة مادة ─────────────────────────────────
  // ✅ isChanged: هل تغيّر سعر هذه المادة أو أُضيفت مؤخراً؟
  Widget _buildItemRow(QuoteItem item, {bool isChanged = false}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: isChanged
            ? Colors.blue.withOpacity(0.06)      // خلفية زرقاء للمحدَّث
            : Theme.of(context).colorScheme.onSurface.withOpacity(0.04),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isChanged
              ? Colors.blue.withOpacity(0.35)    // حدود زرقاء للمحدَّث
              : Theme.of(context).colorScheme.onSurface.withOpacity(0.07),
        ),
      ),
      child: Column(
        children: [
          // ✅ شريط التحديث — يظهر فقط على المادة المحدَّثة
          if (isChanged)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.15),
                borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(12)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.update_rounded,
                      color: Colors.blue, size: 12),
                  const SizedBox(width: 6),
                  Text(
                    'تم التحديث — ${_formatDate(item.lastUpdated)}',
                    style: GoogleFonts.cairo(
                      color: Colors.blue.shade300,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          // محتوى الصف الأصلي
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              Icon(item.materialType.icon,
                  color: isChanged
                      ? Colors.blue.shade300       // أيقونة زرقاء للمحدَّث
                      : item.materialType.color,
                  size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(item.materialType.label,
                      style: GoogleFonts.cairo(
                          color: Theme.of(context).colorScheme.onSurface,
                          fontSize: 13,
                          fontWeight: FontWeight.w600)),
                  Text(
                    '${item.quantity.toStringAsFixed(2)} ${item.unit} × '
                    '${CurrencyConverter.format(amount: item.unitPrice, currency: item.currency)}',
                    style: GoogleFonts.cairo(
                        color: Theme.of(context).colorScheme.onSurface.withOpacity(0.4), fontSize: 11),
                  ),
                ]),
              ),
              Text(
                CurrencyConverter.format(
                    amount: item.totalCost, currency: item.currency),
                style: GoogleFonts.cairo(
                    color: isChanged ? Colors.blue.shade300 : AppTheme.accent,
                    fontSize: 14,
                    fontWeight: FontWeight.w700),
              ),
            ]),
          ),
        ],
      ),
    );
  }

  // ── بطاقة التوصيل ────────────────────────────────────────
  Widget _buildDeliveryCard(PriceQuote quote) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: quote.includesDelivery
            ? Colors.blue.withOpacity(0.08)
            : Theme.of(context).colorScheme.onSurface.withOpacity(0.04),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: quote.includesDelivery
                ? Colors.blue.withOpacity(0.3)
                : Theme.of(context).colorScheme.onSurface.withOpacity(0.07)),
      ),
      child: Row(children: [
        Icon(Icons.local_shipping_outlined,
            color: quote.includesDelivery ? Colors.blue : Theme.of(context).colorScheme.onSurface.withOpacity(0.3),
            size: 22),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            quote.includesDelivery
                ? 'توصيل مجاني حتى ${quote.freeDeliveryKm.toInt()} كم'
                : 'التوصيل غير مشمول في السعر',
            style: GoogleFonts.cairo(
                color: quote.includesDelivery
                    ? Colors.blue.shade300
                    : Theme.of(context).colorScheme.onSurface.withOpacity(0.4),
                fontSize: 13),
          ),
        ),
      ]),
    );
  }

  // ── ملخص التقييمات بالمحاور الثلاثة ─────────────────────
  Widget _buildRatingSummary(PriceQuote quote) {
    if (quote.rating == null) return const SizedBox.shrink();
    final r = quote.rating!;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.onSurface.withOpacity(0.04),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.07)),
      ),
      child: Column(children: [
        _buildRatingBar('جودة المواد', r.avgQuality),
        _buildRatingBar('دقة المواعيد', r.avgPunctuality),
        _buildRatingBar('جودة الخدمة', r.avgService),
      ]),
    );
  }

  // ── شريط تقييم محور واحد للعرض ───────────────────────────
  Widget _buildRatingBar(String label, double value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(children: [
        SizedBox(
          width: 90,
          child: Text(label,
              style: GoogleFonts.cairo(
                  color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6), fontSize: 12)),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: value / 5,
              backgroundColor: Theme.of(context).colorScheme.onSurface.withOpacity(0.1),
              valueColor:
                  const AlwaysStoppedAnimation<Color>(AppTheme.accent),
              minHeight: 6,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(value.toStringAsFixed(1),
            style: GoogleFonts.cairo(
                color: AppTheme.accent,
                fontSize: 12,
                fontWeight: FontWeight.w700)),
      ]),
    );
  }

  // ── بطاقة تقييم مستخدم ───────────────────────────────────
  Widget _buildReviewCard(SupplierReview review) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.onSurface.withOpacity(0.04),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.07)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: AppTheme.accent.withOpacity(0.2),
            child: Text(
              review.userName.isNotEmpty ? review.userName[0] : '?',
              style: GoogleFonts.cairo(
                  color: AppTheme.accent, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(review.userName,
                style: GoogleFonts.cairo(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontSize: 13,
                    fontWeight: FontWeight.w600)),
          ),
          Row(children: [
            const Icon(Icons.star_rounded, color: Colors.amber, size: 14),
            const SizedBox(width: 2),
            Text(review.overallScore.toStringAsFixed(1),
                style: GoogleFonts.cairo(
                    color: Colors.amber,
                    fontSize: 12,
                    fontWeight: FontWeight.w700)),
          ]),
        ]),
        if (review.comment != null) ...[
          const SizedBox(height: 8),
          Text(review.comment!,
              style: GoogleFonts.cairo(
                  color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6), fontSize: 12)),
        ],
      ]),
    );
  }
}

