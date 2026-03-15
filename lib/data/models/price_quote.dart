// ============================================================
// price_quote.dart
// نموذج عرض التسعيرة الناتج عن مقارنة أسعار الموردين
// يُنشأ بشكل مؤقت في الذاكرة ولا يُخزَّن في Firestore
// ============================================================

import 'currency.dart';
import 'supplier_product.dart'; // SupplierMaterialType
import 'supplier_review.dart';

// ── بند واحد في التسعيرة (مادة واحدة) ─────────────────────
class QuoteItem {
  final SupplierMaterialType materialType;
  final double quantity;
  final String unit;
  final double unitPrice;
  final AppCurrency currency;
  final double totalCost;
  // ✅ تاريخ آخر تحديث للمادة — مأخوذ من SupplierProduct.lastUpdated
  final DateTime lastUpdated;

  const QuoteItem({
    required this.materialType,
    required this.quantity,
    required this.unit,
    required this.unitPrice,
    required this.currency,
    required this.totalCost,
    required this.lastUpdated,
  });

  // ✅ هل تم تعديل هذه المادة أو إضافتها خلال آخر 24 ساعة؟
  bool get isRecentlyChanged {
    return DateTime.now().difference(lastUpdated).inHours < 24;
  }

  // ✅ نص التاريخ للعرض على الشارة
  String get formattedUpdateDate {
    final now = DateTime.now();
    final diff = now.difference(lastUpdated);

    if (diff.inMinutes < 60) {
      return 'منذ ${diff.inMinutes} دقيقة';
    } else if (diff.inHours < 24) {
      final h = lastUpdated.hour.toString().padLeft(2, '0');
      final m = lastUpdated.minute.toString().padLeft(2, '0');
      return 'اليوم $h:$m';
    } else if (diff.inDays == 1) {
      return 'أمس';
    } else {
      return '${lastUpdated.day}/${lastUpdated.month}/${lastUpdated.year}';
    }
  }
}

// ── عرض التسعيرة الكاملة من مورد واحد ─────────────────────
class PriceQuote {
  final String supplierId;          // معرف المورد
  final String supplierName;        // اسم الشركة
  final List<QuoteItem> items;      // بنود التسعيرة (مواد)
  final bool includesDelivery;      // هل يشمل التوصيل؟
  final double freeDeliveryKm;      // نطاق التوصيل المجاني
  final SupplierRatingSummary? rating; // تقييم المورد (null إذا لم تتوفر تقييمات)
  final AppCurrency currency;       // العملة الظاهرة للمستخدم
  final bool includesVAT;           // هل الأسعار شاملة الضريبة؟

  const PriceQuote({
    required this.supplierId,
    required this.supplierName,
    required this.items,
    required this.includesDelivery,
    required this.freeDeliveryKm,
    this.rating,
    required this.currency,
    required this.includesVAT,
  });

  // ── إجمالي التكلفة قبل الضريبة ───────────────────────────
  double get subtotal =>
      items.fold(0.0, (sum, item) => sum + item.totalCost);

  // ── قيمة ضريبة القيمة المضافة (15%) ─────────────────────
  // إذا كانت الأسعار شاملة الضريبة، الضريبة = 0
  double get vatAmount => includesVAT ? 0.0 : subtotal * 0.15;

  // ── الإجمالي بعد الضريبة ─────────────────────────────────
  double get total => subtotal + vatAmount;

  // ── التقييم الكلي للمورد (0 إذا لم تتوفر تقييمات) ───────
  double get overallRating => rating?.avgOverall ?? 0.0;

  // ── عدد التقييمات ────────────────────────────────────────
  int get reviewCount => rating?.totalReviews ?? 0;

  // ── جلب بند مادة معينة إن وُجدت ─────────────────────────
  QuoteItem? itemFor(SupplierMaterialType type) {
    try {
      return items.firstWhere((i) => i.materialType == type);
    } catch (_) {
      return null;
    }
  }
}

// ── فئة ترتيب عروض الأسعار ──────────────────────────────────
// تُستخدم في الفلاتر لتحديد ترتيب عرض الموردين
enum QuoteSortOption {
  lowestTotal,     // الأرخص إجمالاً (الافتراضي)
  highestRating,   // الأعلى تقييماً
  lowestCement,    // أقل سعر للأسمنت
  lowestSteel,     // أقل سعر للحديد
}

extension QuoteSortOptionData on QuoteSortOption {
  String get label {
    switch (this) {
      case QuoteSortOption.lowestTotal:   return 'الأرخص إجمالاً';
      case QuoteSortOption.highestRating: return 'الأعلى تقييماً';
      case QuoteSortOption.lowestCement:  return 'أقل سعر للأسمنت';
      case QuoteSortOption.lowestSteel:   return 'أقل سعر للحديد';
    }
  }
}

// ── دالة مساعدة: ترتيب عروض الأسعار حسب المعيار المختار ──
List<PriceQuote> sortQuotes(List<PriceQuote> quotes, QuoteSortOption option) {
  final sorted = List<PriceQuote>.from(quotes);
  switch (option) {
    case QuoteSortOption.lowestTotal:
      // ترتيب تصاعدي حسب الإجمالي
      sorted.sort((a, b) => a.total.compareTo(b.total));
      break;
    case QuoteSortOption.highestRating:
      // ترتيب تنازلي حسب التقييم (الأعلى أولاً)
      sorted.sort((a, b) => b.overallRating.compareTo(a.overallRating));
      break;
    case QuoteSortOption.lowestCement:
      // ترتيب تصاعدي حسب سعر الأسمنت
      sorted.sort((a, b) {
        final aCement = a.itemFor(SupplierMaterialType.cement)?.totalCost ?? double.infinity;
        final bCement = b.itemFor(SupplierMaterialType.cement)?.totalCost ?? double.infinity;
        return aCement.compareTo(bCement);
      });
      break;
    case QuoteSortOption.lowestSteel:
      // ترتيب تصاعدي حسب سعر الحديد
      sorted.sort((a, b) {
        final aSteel = a.itemFor(SupplierMaterialType.steel)?.totalCost ?? double.infinity;
        final bSteel = b.itemFor(SupplierMaterialType.steel)?.totalCost ?? double.infinity;
        return aSteel.compareTo(bSteel);
      });
      break;
  }
  return sorted;
}
