// ============================================================
// quote_service.dart
// ✅ يقرأ من AppDataCache مباشرة — لا طلبات Firebase جديدة
// الموردون جاهزون من أول بدء التطبيق
// الأسعار تتحدث تلقائياً عبر Stream
// ============================================================

import 'dart:async';
import '../models/calculation_result.dart';
import '../models/supplier_product.dart';
import '../models/price_quote.dart';
import '../models/currency.dart';
import 'app_data_cache.dart';

class QuoteService {
  final _cache = AppDataCache();

  final _quotesController =
      StreamController<List<PriceQuote>>.broadcast();
  Stream<List<PriceQuote>> get quotesStream => _quotesController.stream;

  StreamSubscription? _cacheUpdateSub;
  MaterialQuantities? _currentQuantities;
  AppCurrency _currentCurrency = AppCurrency.sar;

  // ── تهيئة — الشاشة تستدعيها مرة واحدة ───────────────────
  void initialize({
    required MaterialQuantities quantities,
    required AppCurrency displayCurrency,
  }) {
    _currentQuantities = quantities;
    _currentCurrency   = displayCurrency;

    // أرسل النتائج فوراً من الكاش — بدون انتظار أي طلب
    _buildAndEmitQuotes();

    // استمع لأي تحديث في الأسعار
    _cacheUpdateSub?.cancel();
    _cacheUpdateSub = _cache.productsUpdates.listen((_) {
      _buildAndEmitQuotes();
    });
  }

  // ── بناء Quotes من الكاش وإرسالها — لا Firebase هنا ──────
  void _buildAndEmitQuotes() {
    if (_currentQuantities == null) return;

    final suppliers   = _cache.suppliers;
    final allProducts = _cache.products;
    final ratings     = _cache.ratings;
    final List<PriceQuote> quotes = [];

    for (final supplier in suppliers) {
      final products = allProducts
          .where((p) => p.supplierId == supplier.uid)
          .toList();
      if (products.isEmpty) continue;

      final List<QuoteItem> items = [];
      for (final product in products) {
        final qty = _getQty(product.materialType, _currentQuantities!);
        if (qty <= 0) continue;
        final unitPrice = CurrencyConverter.convert(
          amount: product.pricePerUnit,
          from: product.currency,
          to: _currentCurrency,
        );
        items.add(QuoteItem(
          materialType: product.materialType,
          quantity:    qty,
          unit:        product.materialType.defaultUnit,
          unitPrice:   unitPrice,
          currency:    _currentCurrency,
          totalCost:   qty * unitPrice,
          lastUpdated: product.lastUpdated, // ✅ من SupplierProduct
        ));
      }
      if (items.isEmpty) continue;

      final rating = ratings[supplier.uid];
      quotes.add(PriceQuote(
        supplierId:       supplier.uid,
        supplierName:     supplier.fullName,
        items:            items,
        includesDelivery: products.any((p) => p.includesDelivery),
        freeDeliveryKm:   products
            .where((p) => p.includesDelivery)
            .map((p) => p.freeDeliveryKm)
            .fold(0.0, (m, v) => v > m ? v : m),
        rating:      (rating != null && rating.totalReviews > 0) ? rating : null,
        currency:    _currentCurrency,
        includesVAT: products.any((p) => p.includesVAT),
      ));
    }

    if (!_quotesController.isClosed) _quotesController.add(quotes);
  }

  // ── تغيير العملة — من الكاش فوراً ────────────────────────
  void changeCurrency(MaterialQuantities quantities, AppCurrency currency) {
    _currentQuantities = quantities;
    _currentCurrency   = currency;
    _buildAndEmitQuotes();
  }

  double _getQty(SupplierMaterialType type, MaterialQuantities q) {
    switch (type) {
      case SupplierMaterialType.cement:   return q.cementBags;
      case SupplierMaterialType.steel:    return q.steelTons;
      case SupplierMaterialType.sand:     return q.sandM3;
      case SupplierMaterialType.gravel:   return q.gravelM3;
      case SupplierMaterialType.readyMix: return q.concreteWithWaste;
    }
  }

  void dispose() {
    _cacheUpdateSub?.cancel();
    _quotesController.close();
  }
}
