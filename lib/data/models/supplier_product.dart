// ============================================================
// supplier_product.dart
// نموذج منتج/سعر المورد في قاعدة بيانات Firestore
// المجموعة: supplier_products
// ============================================================

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'currency.dart';

// ── أنواع المواد التي يمكن للمورد إدراجها ──────────────────
// تم استخدام SupplierMaterialType لتجنب التعارض مع MaterialType في Flutter
enum SupplierMaterialType {
  cement,    // أسمنت
  steel,     // حديد تسليح
  sand,      // رمل
  gravel,    // حصى
  readyMix,  // خرسانة جاهزة (Ready-Mix)
}

extension SupplierMaterialTypeData on SupplierMaterialType {
  // ── الاسم العربي ──────────────────────────────────────────
  String get label {
    switch (this) {
      case SupplierMaterialType.cement:   return 'أسمنت';
      case SupplierMaterialType.steel:    return 'حديد تسليح';
      case SupplierMaterialType.sand:     return 'رمل';
      case SupplierMaterialType.gravel:   return 'حصى';
      case SupplierMaterialType.readyMix: return 'خرسانة جاهزة';
    }
  }

  // ── وحدة القياس الافتراضية ────────────────────────────────
  String get defaultUnit {
    switch (this) {
      case SupplierMaterialType.cement:   return 'كيس 50 كجم';
      case SupplierMaterialType.steel:    return 'طن';
      case SupplierMaterialType.sand:     return 'م³';
      case SupplierMaterialType.gravel:   return 'م³';
      case SupplierMaterialType.readyMix: return 'م³';
    }
  }

  // ── أيقونة مناسبة من مكتبة Flutter Icons ─────────────────
  IconData get icon {
    switch (this) {
      case SupplierMaterialType.cement:   return Icons.inventory_2_outlined;
      case SupplierMaterialType.steel:    return Icons.cable_outlined;
      case SupplierMaterialType.sand:     return Icons.terrain_outlined;
      case SupplierMaterialType.gravel:   return Icons.blur_circular_outlined;
      case SupplierMaterialType.readyMix: return Icons.water_drop_outlined;
    }
  }

  // ── لون مميز لكل مادة ────────────────────────────────────
  Color get color {
    switch (this) {
      case SupplierMaterialType.cement:   return const Color(0xFF78909C); // رمادي
      case SupplierMaterialType.steel:    return const Color(0xFF546E7A); // فضي
      case SupplierMaterialType.sand:     return const Color(0xFFBF8B3B); // بني
      case SupplierMaterialType.gravel:   return const Color(0xFF5D4037); // داكن
      case SupplierMaterialType.readyMix: return const Color(0xFF1565C0); // أزرق
    }
  }
}

// ── نموذج منتج المورد ──────────────────────────────────────
class SupplierProduct {
  final String? id;           // معرف الوثيقة في Firestore (null عند الإنشاء)
  final String supplierId;    // معرف المورد (UID)
  final String supplierName;  // اسم شركة المورد (للعرض السريع)
  final SupplierMaterialType materialType; // نوع المادة
  final double pricePerUnit;  // السعر لكل وحدة قياس
  final AppCurrency currency; // عملة السعر
  final bool includesVAT;     // هل السعر يشمل ضريبة القيمة المضافة؟
  final bool includesDelivery;     // هل يشمل التوصيل؟
  final double freeDeliveryKm;     // نطاق التوصيل المجاني بالكيلومتر
  final String? notes;        // ملاحظات إضافية (اختياري)
  final DateTime lastUpdated; // تاريخ آخر تحديث للسعر

  const SupplierProduct({
    this.id,
    required this.supplierId,
    required this.supplierName,
    required this.materialType,
    required this.pricePerUnit,
    required this.currency,
    this.includesVAT = false,
    this.includesDelivery = false,
    this.freeDeliveryKm = 0,
    this.notes,
    required this.lastUpdated,
  });

  // ── تحويل السعر إلى عملة أخرى ────────────────────────────
  // يُستخدم عند عرض الأسعار للمستخدم بعملته المفضلة
  double convertedPrice(AppCurrency targetCurrency) {
    return CurrencyConverter.convert(
      amount: pricePerUnit,
      from: currency,
      to: targetCurrency,
    );
  }

  // ── السعر الإجمالي شاملاً الضريبة (VAT 15%) ─────────────
  double get priceWithVAT =>
      includesVAT ? pricePerUnit : pricePerUnit * 1.15;

  // ── تحويل إلى Map لحفظه في Firestore ─────────────────────
  Map<String, dynamic> toFirestore() => {
    'supplierId':     supplierId,
    'supplierName':   supplierName,
    'materialType':   materialType.name,
    'pricePerUnit':   pricePerUnit,
    'currency':       currency.name,
    'includesVAT':    includesVAT,
    'includesDelivery': includesDelivery,
    'freeDeliveryKm': freeDeliveryKm,
    'notes':          notes,
    'lastUpdated':    Timestamp.fromDate(lastUpdated),
  };

  // ── إنشاء نموذج من وثيقة Firestore ───────────────────────
  factory SupplierProduct.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return SupplierProduct(
      id: doc.id,
      supplierId:   d['supplierId'] ?? '',
      supplierName: d['supplierName'] ?? '',
      materialType: SupplierMaterialType.values.firstWhere(
        (m) => m.name == d['materialType'],
        orElse: () => SupplierMaterialType.cement,
      ),
      pricePerUnit: (d['pricePerUnit'] as num).toDouble(),
      currency: AppCurrency.values.firstWhere(
        (c) => c.name == d['currency'],
        orElse: () => AppCurrency.sar,
      ),
      includesVAT:      d['includesVAT'] ?? false,
      includesDelivery: d['includesDelivery'] ?? false,
      freeDeliveryKm:   (d['freeDeliveryKm'] as num?)?.toDouble() ?? 0,
      notes:            d['notes'],
      lastUpdated:      (d['lastUpdated'] as Timestamp).toDate(),
    );
  }
}
