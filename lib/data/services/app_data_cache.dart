// ============================================================
// app_data_cache.dart
// كاش عالمي للتطبيق — Singleton
//
// الفكرة:
//   - الموردون   : يُجلبون مرة واحدة عند بدء التطبيق ويبقون ثابتين
//   - الأسعار    : Stream دائم — يتحدث تلقائياً عند أي تغيير
//   - التقييمات  : تُجلب مرة واحدة وتُحدَّث عند الحاجة
// ============================================================

import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/app_user.dart';
import '../models/supplier_product.dart';
import '../models/supplier_review.dart';

class AppDataCache {
  // ── Singleton — كائن واحد طوال عمر التطبيق ──────────────
  static final AppDataCache _instance = AppDataCache._();
  factory AppDataCache() => _instance;
  AppDataCache._();

  final _db = FirebaseFirestore.instance;
  static const _usersCol    = 'users';
  static const _productsCol = 'supplier_products';
  static const _reviewsCol  = 'supplier_reviews';

  // ══════════════════════════════════════════════════════════
  // البيانات المحفوظة في الذاكرة
  // ══════════════════════════════════════════════════════════

  // الموردون — يُجلبون مرة واحدة ويبقون ثابتين
  List<AppUser> _suppliers = [];
  List<AppUser> get suppliers => List.unmodifiable(_suppliers);

  // الأسعار — تتحدث تلقائياً عبر Stream
  List<SupplierProduct> _products = [];
  List<SupplierProduct> get products => List.unmodifiable(_products);

  // التقييمات — تُجلب مرة واحدة
  final Map<String, SupplierRatingSummary> _ratings = {};
  Map<String, SupplierRatingSummary> get ratings =>
      Map.unmodifiable(_ratings);

  // هل تمّ التهيئة الأولى
  bool _initialized = false;
  bool get isInitialized => _initialized;

  // Stream الأسعار — يراقب Firebase دائماً
  StreamSubscription? _productsStreamSub;

  // StreamController — يُعلم الشاشات عند تغيير الأسعار
  final _productsUpdateController =
      StreamController<List<SupplierProduct>>.broadcast();
  Stream<List<SupplierProduct>> get productsUpdates =>
      _productsUpdateController.stream;

  // ══════════════════════════════════════════════════════════
  // التهيئة — تُستدعى مرة واحدة في main()
  // ══════════════════════════════════════════════════════════
  Future<void> initialize() async {
    if (_initialized) return; // منع الاستدعاء المتكرر

    // الخطوة 1: جلب الموردين مرة واحدة فقط
    await _loadSuppliers();

    // الخطوة 2: جلب التقييمات مرة واحدة لجميع الموردين
    await _loadAllRatings();

    // الخطوة 3: الاشتراك في Stream الأسعار — يتحدث تلقائياً
    _subscribeToProducts();

    _initialized = true;
  }

  // ── جلب الموردين (مرة واحدة فقط) ────────────────────────
  Future<void> _loadSuppliers() async {
    final snap = await _db
        .collection(_usersCol)
        .where('role', isEqualTo: 'supplier')
        .where('supplierStatus', isEqualTo: 'active')
        .get();
    _suppliers = snap.docs.map(AppUser.fromFirestore).toList();
  }

  // ── الاشتراك في Stream الأسعار — يبقى نشطاً دائماً ──────
  // عندما يغيّر أي مورد سعره → يصل التحديث تلقائياً
  void _subscribeToProducts() {
    _productsStreamSub?.cancel();
    _productsStreamSub = _db
        .collection(_productsCol)
        .snapshots()
        .listen((snap) {
          _products = snap.docs
              .map(SupplierProduct.fromFirestore)
              .toList();
          // إعلام الشاشات بالتحديث
          if (!_productsUpdateController.isClosed) {
            _productsUpdateController.add(_products);
          }
        });
  }

  // ── جلب التقييمات لجميع الموردين دفعة واحدة ─────────────
  Future<void> _loadAllRatings() async {
    if (_suppliers.isEmpty) return;
    final futures = _suppliers.map((s) async {
      final snap = await _db
          .collection(_reviewsCol)
          .where('supplierId', isEqualTo: s.uid)
          .get();
      final reviews = snap.docs
          .map(SupplierReview.fromFirestore)
          .toList();
      _ratings[s.uid] =
          SupplierRatingSummary.fromReviews(s.uid, reviews);
    });
    await Future.wait(futures);
  }

  // ── جلب أسعار مورد معين من الكاش (بدون Firebase) ────────
  List<SupplierProduct> getProductsForSupplier(String supplierId) {
    return _products
        .where((p) => p.supplierId == supplierId)
        .toList();
  }

  // ── تقييم مورد معين من الكاش ─────────────────────────────
  SupplierRatingSummary? getRatingForSupplier(String supplierId) {
    return _ratings[supplierId];
  }

  // ── تحديث تقييمات مورد واحد (بعد إضافة تقييم جديد) ──────
  Future<void> refreshRatingForSupplier(String supplierId) async {
    final snap = await _db
        .collection(_reviewsCol)
        .where('supplierId', isEqualTo: supplierId)
        .get();
    final reviews = snap.docs
        .map(SupplierReview.fromFirestore)
        .toList();
    _ratings[supplierId] =
        SupplierRatingSummary.fromReviews(supplierId, reviews);
  }

  // ── تنظيف الموارد ─────────────────────────────────────────
  void dispose() {
    _productsStreamSub?.cancel();
    _productsUpdateController.close();
  }
}
