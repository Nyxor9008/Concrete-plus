// ============================================================
// supplier_review.dart
// نموذج تقييم المورد بمعايير متعددة — ACI Practice
// المجموعة: supplier_reviews
// ============================================================

import 'package:cloud_firestore/cloud_firestore.dart';

// ── نموذج التقييم التفصيلي للمورد ──────────────────────────
// التقييم مقسّم إلى 3 محاور للدقة والمصداقية:
// 1. جودة المواد - Quality of Materials
// 2. دقة مواعيد التوصيل - Delivery Punctuality
// 3. خدمة ما بعد البيع - After-sales Service
class SupplierReview {
  final String? id;           // معرف الوثيقة في Firestore
  final String supplierId;    // معرف المورد الذي يخص هذا التقييم
  final String supplierName;  // اسم المورد للعرض
  final String userId;        // معرف المستخدم الذي كتب التقييم
  final String userName;      // اسم المستخدم للعرض
  final double qualityScore;      // تقييم الجودة (1.0 - 5.0)
  final double punctualityScore;  // تقييم دقة المواعيد (1.0 - 5.0)
  final double serviceScore;      // تقييم الخدمة (1.0 - 5.0)
  final String? comment;      // تعليق نصي اختياري
  final DateTime createdAt;   // تاريخ كتابة التقييم

  const SupplierReview({
    this.id,
    required this.supplierId,
    this.supplierName = '',
    required this.userId,
    required this.userName,
    required this.qualityScore,
    required this.punctualityScore,
    required this.serviceScore,
    this.comment,
    required this.createdAt,
  });

  // ── متوسط التقييم الكلي ───────────────────────────────────
  // المعادلة: مجموع النقاط الثلاثة ÷ 3
  double get overallScore =>
      (qualityScore + punctualityScore + serviceScore) / 3;

  // ── تحويل إلى Map لحفظه في Firestore ─────────────────────
  Map<String, dynamic> toFirestore() => {
    'supplierId':       supplierId,
    'supplierName':     supplierName,
    'userId':           userId,
    'userName':         userName,
    'qualityScore':     qualityScore,
    'punctualityScore': punctualityScore,
    'serviceScore':     serviceScore,
    'overallScore':     overallScore, // نحفظه للاستعلام السريع
    'comment':          comment,
    'createdAt':        Timestamp.fromDate(createdAt),
  };

  // ── إنشاء نموذج من وثيقة Firestore ───────────────────────
  factory SupplierReview.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return SupplierReview(
      id:               doc.id,
      supplierId:       d['supplierId'] ?? '',
      supplierName:     d['supplierName'] ?? '',
      userId:           d['userId'] ?? '',
      userName:         d['userName'] ?? '',
      qualityScore:     (d['qualityScore'] as num).toDouble(),
      punctualityScore: (d['punctualityScore'] as num).toDouble(),
      serviceScore:     (d['serviceScore'] as num).toDouble(),
      comment:          d['comment'],
      createdAt:        (d['createdAt'] as Timestamp).toDate(),
    );
  }
}

// ── ملخص تقييمات مورد (للعرض السريع في القائمة) ────────────
// يُحسب من مجموع التقييمات ولا يُخزَّن بشكل منفصل
class SupplierRatingSummary {
  final String supplierId;
  final double avgQuality;      // متوسط جودة المواد
  final double avgPunctuality;  // متوسط دقة المواعيد
  final double avgService;      // متوسط جودة الخدمة
  final double avgOverall;      // المتوسط الكلي
  final int totalReviews;       // إجمالي عدد التقييمات

  const SupplierRatingSummary({
    required this.supplierId,
    required this.avgQuality,
    required this.avgPunctuality,
    required this.avgService,
    required this.avgOverall,
    required this.totalReviews,
  });

  // ── حساب الملخص من قائمة التقييمات ───────────────────────
  factory SupplierRatingSummary.fromReviews(
      String supplierId, List<SupplierReview> reviews) {
    if (reviews.isEmpty) {
      // إذا لم تكن هناك تقييمات نعيد نتائج افتراضية
      return SupplierRatingSummary(
        supplierId: supplierId,
        avgQuality: 0,
        avgPunctuality: 0,
        avgService: 0,
        avgOverall: 0,
        totalReviews: 0,
      );
    }

    // حساب متوسط كل محور
    final avgQ = reviews.map((r) => r.qualityScore).reduce((a, b) => a + b) /
        reviews.length;
    final avgP =
        reviews.map((r) => r.punctualityScore).reduce((a, b) => a + b) /
            reviews.length;
    final avgS = reviews.map((r) => r.serviceScore).reduce((a, b) => a + b) /
        reviews.length;

    return SupplierRatingSummary(
      supplierId: supplierId,
      avgQuality: avgQ,
      avgPunctuality: avgP,
      avgService: avgS,
      avgOverall: (avgQ + avgP + avgS) / 3,
      totalReviews: reviews.length,
    );
  }
}
