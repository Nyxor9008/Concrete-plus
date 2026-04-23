// ============================================================
// supplier_service.dart
// خدمة Firestore للتعامل مع بيانات الموردين وأسعارهم وتقييماتهم
// المجموعات المستخدمة: supplier_products, supplier_reviews, users
// ============================================================

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/app_user.dart';
import '../models/supplier_product.dart';
import '../models/supplier_review.dart';
import '../models/app_notification.dart';
import 'notification_service_db.dart';

class SupplierService {
  // ── مرجع قاعدة البيانات ──────────────────────────────────
  final _db = FirebaseFirestore.instance;

  // أسماء المجموعات في Firestore
  static const _usersCol = 'users'; // مجموعة المستخدمين
  static const _productsCol = 'supplier_products'; // مجموعة منتجات الموردين
  static const _reviewsCol = 'supplier_reviews'; // مجموعة التقييمات

  // ══════════════════════════════════════════════════════════
  // قسم الموردين (Suppliers)
  // ══════════════════════════════════════════════════════════

  // ── جلب قائمة الموردين المفعّلين (Stream لحظي) ───────────
  // يعيد stream يتحدث تلقائياً عند أي تغيير في قاعدة البيانات
  Stream<List<AppUser>> getActiveSuppliersStream() {
    return _db
        .collection(_usersCol)
        // فقط المستخدمين من نوع 'supplier'
        .where('role', isEqualTo: 'supplier')
        // فقط الموردين الذين وافق عليهم المدير
        .where('supplierStatus', isEqualTo: 'active')
        .snapshots()
        .map((snap) => snap.docs.map(AppUser.fromFirestore).toList());
  }

  // ── جلب مورد واحد بمعرّفه ────────────────────────────────
  Future<AppUser?> getSupplierById(String supplierId) async {
    final doc = await _db.collection(_usersCol).doc(supplierId).get();
    if (!doc.exists) return null;
    return AppUser.fromFirestore(doc);
  }

  // ══════════════════════════════════════════════════════════
  // قسم المنتجات والأسعار (Products & Prices)
  // ══════════════════════════════════════════════════════════

  // ── جلب أسعار مورد معين ───────────────────────────────────
  Future<List<SupplierProduct>> getSupplierProducts(String supplierId) async {
    final snap = await _db
        .collection(_productsCol)
        .where('supplierId', isEqualTo: supplierId)
        .get();
    return snap.docs.map(SupplierProduct.fromFirestore).toList();
  }

  // ── جلب أسعار جميع الموردين لمادة معينة ──────────────────
  // يُستخدم لبناء شاشة المقارنة
  Future<List<SupplierProduct>> getProductsByType(
      SupplierMaterialType type) async {
    final snap = await _db
        .collection(_productsCol)
        .where('materialType', isEqualTo: type.name)
        .get();
    return snap.docs.map(SupplierProduct.fromFirestore).toList();
  }

  // ── إضافة أو تحديث سعر مادة ──────────────────────────────
  // upsert = إذا وُجد المنتج نحدّثه، وإلا ننشئه
  Future<void> upsertProduct(SupplierProduct product) async {
    final bool isUpdate = product.id != null;

    if (isUpdate) {
      // تحديث منتج موجود
      await _db
          .collection(_productsCol)
          .doc(product.id)
          .update(product.toFirestore());
    } else {
      // إضافة منتج جديد
      await _db.collection(_productsCol).add(product.toFirestore());
    }

    // ── إرسال إشعار لجميع العملاء المفعّلين ──────────────────
    await _notifyClientsAboutPriceChange(
      supplierName: product.supplierName,
      materialLabel: product.materialType.label,
      price: product.pricePerUnit,
      unit: product.materialType.defaultUnit,
      isUpdate: isUpdate,
    );
  }

  // ── إشعار العملاء بتغيير/إضافة سعر ─────────────────────────
  Future<void> _notifyClientsAboutPriceChange({
    required String supplierName,
    required String materialLabel,
    required double price,
    required String unit,
    required bool isUpdate,
  }) async {
    try {
      // جلب جميع العملاء المفعّلين
      final clientsSnap = await _db
          .collection(_usersCol)
          .where('role', isEqualTo: 'client')
          .where('isActive', isEqualTo: true)
          .get();

      if (clientsSnap.docs.isEmpty) return;

      final notifDB = NotificationServiceDB();
      final now = DateTime.now();

      final title = isUpdate ? '💰 تحديث سعر' : '🆕 سعر جديد';
      final body = isUpdate
          ? 'قام $supplierName بتحديث سعر $materialLabel إلى $price / $unit'
          : 'أضاف $supplierName سعر $materialLabel بقيمة $price / $unit';

      // إرسال إشعار لكل عميل (batch للأداء)
      final futures = clientsSnap.docs.map((doc) {
        return notifDB.addNotification(
          AppNotification(
            userId: doc.id,
            type: AppNotificationType.priceUpdated,
            title: title,
            body: body,
            createdAt: now,
          ),
        );
      });

      await Future.wait(futures);
    } catch (e) {
      // طباعة الخطأ للتصحيح — لا نريد أن يفشل حفظ السعر بسبب الإشعارات
      debugPrint('⚠️ خطأ في إرسال إشعارات الأسعار: $e');
    }
  }

  // ── حذف منتج من قائمة أسعار المورد ──────────────────────
  Future<void> deleteProduct(String productId) async {
    await _db.collection(_productsCol).doc(productId).delete();
  }

  // ── جلب أسعار جميع الموردين (للسوق العام) ────────────────
  // يجلب جميع المنتجات من جميع الموردين المفعّلين
  Future<List<SupplierProduct>> getAllProducts() async {
    // final snap = await _db.collection(_productsCol).get();
    final snap = await _db.collection(_productsCol).limit(100).get();
    return snap.docs.map(SupplierProduct.fromFirestore).toList();
  }

  // ══════════════════════════════════════════════════════════
  // قسم التقييمات (Reviews)
  // ══════════════════════════════════════════════════════════

  // ── جلب تقييمات مورد معين ────────────────────────────────
  Future<List<SupplierReview>> getSupplierReviews(String supplierId) async {
    final snap = await _db
        .collection(_reviewsCol)
        .where('supplierId', isEqualTo: supplierId)
        // ترتيب من الأحدث للأقدم
        .orderBy('createdAt', descending: true)
        .get();
    return snap.docs.map(SupplierReview.fromFirestore).toList();
  }

  // ── حساب ملخص التقييمات لمورد ────────────────────────────
  Future<SupplierRatingSummary> getRatingSummary(String supplierId) async {
    final reviews = await getSupplierReviews(supplierId);
    // SupplierRatingSummary.fromReviews يحسب المتوسطات تلقائياً
    return SupplierRatingSummary.fromReviews(supplierId, reviews);
  }

  // ── إضافة تقييم جديد ─────────────────────────────────────
  Future<void> addReview(SupplierReview review) async {
    // 1. إضافة التقييم
    await _db.collection(_reviewsCol).add(review.toFirestore());
    
    // 2. إرسال إشعار للمورد بحصوله على تقييم
    await NotificationServiceDB().addNotification(
      AppNotification(
        userId: review.supplierId,
        type: AppNotificationType.newReview,
        title: '⭐ تقييم جديد',
        body: 'قام ${review.userName} بتقييمك بتقديم تقييم جديد لخدمتك.',
        createdAt: DateTime.now(),
      ),
    );
  }

  // ── التحقق: هل قيّم المستخدم هذا المورد من قبل؟ ─────────
  // يمنع المستخدم من إضافة تقييمين لنفس المورد
  Future<bool> hasUserReviewed({
    required String userId,
    required String supplierId,
  }) async {
    final snap = await _db
        .collection(_reviewsCol)
        .where('userId', isEqualTo: userId)
        .where('supplierId', isEqualTo: supplierId)
        .limit(1)
        .get();
    return snap.docs.isNotEmpty;
  }
}
