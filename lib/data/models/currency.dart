// ============================================================
// currency.dart
// نموذج العملات المدعومة في التطبيق مع أسعار الصرف
// المرجع: أسعار الصرف الثابتة المستخدمة للمشاريع الأكاديمية
// ============================================================

import 'package:flutter/material.dart';

// ── العملات المدعومة ────────────────────────────────────────
enum AppCurrency {
  yer, // ريال يمني
  sar, // ريال سعودي
  usd, // دولار أمريكي
}

extension AppCurrencyData on AppCurrency {
  // ── اسم العملة بالعربي ─────────────────────────────────────
  String get label {
    switch (this) {
      case AppCurrency.yer: return 'ريال يمني';
      case AppCurrency.sar: return 'ريال سعودي';
      case AppCurrency.usd: return 'دولار أمريكي';
    }
  }

  // ── رمز العملة الدولي ──────────────────────────────────────
  String get code {
    switch (this) {
      case AppCurrency.yer: return 'YER';
      case AppCurrency.sar: return 'SAR';
      case AppCurrency.usd: return 'USD';
    }
  }

  // ── رمز العملة المختصر للعرض ───────────────────────────────
  String get symbol {
    switch (this) {
      case AppCurrency.yer: return 'ر.ي';
      case AppCurrency.sar: return 'ر.س';
      case AppCurrency.usd: return '\$';
    }
  }

  // ── علم الدولة ─────────────────────────────────────────────
  String get flag {
    switch (this) {
      case AppCurrency.yer: return '🇾🇪';
      case AppCurrency.sar: return '🇸🇦';
      case AppCurrency.usd: return '🇺🇸';
    }
  }

  // ── لون مميز لكل عملة ──────────────────────────────────────
  Color get color {
    switch (this) {
      case AppCurrency.yer: return const Color(0xFF006400); // أخضر اليمن
      case AppCurrency.sar: return const Color(0xFF1A5276); // كحلي السعودية
      case AppCurrency.usd: return const Color(0xFF1B5E20); // أخضر الدولار
    }
  }

  // ── معامل التحويل من الدولار (Base: USD = 1.0) ─────────────
  // هذه الأسعار ثابتة للاستخدام الأكاديمي
  // يمكن تغييرها لاحقاً أو جلبها من API
  double get rateFromUSD {
    switch (this) {
      case AppCurrency.usd: return 1.0;         // 1 USD = 1 USD
      case AppCurrency.sar: return 3.75;        // 1 USD = 3.75 SAR
      case AppCurrency.yer: return 1800.0;       // 1 USD = 530 YER
    }
  }
}

// ── أداة تحويل العملات ──────────────────────────────────────
// تحول المبلغ من عملة مصدر إلى عملة هدف عبر الدولار كوسيط
class CurrencyConverter {
  const CurrencyConverter._();

  /// يحول المبلغ [amount] من [from] إلى [to]
  /// المنطق: نحول إلى USD أولاً ثم من USD إلى العملة المطلوبة
  static double convert({
    required double amount,
    required AppCurrency from,
    required AppCurrency to,
  }) {
    if (from == to) return amount; // نفس العملة، لا حاجة للتحويل

    // الخطوة 1: تحويل إلى USD
    final amountInUSD = amount / from.rateFromUSD;

    // الخطوة 2: تحويل من USD إلى العملة الهدف
    return amountInUSD * to.rateFromUSD;
  }

  /// تنسيق المبلغ للعرض مع رمز العملة
  static String format({
    required double amount,
    required AppCurrency currency,
    int decimals = 2,
  }) {
    return '${amount.toStringAsFixed(decimals)} ${currency.symbol}';
  }
}
