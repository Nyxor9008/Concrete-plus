//نسب الخلط

// ============================================================
// concrete_grade.dart
// Mix proportions per ACI 211.1 & BS 8110
// All quantities per 1 m³ of compacted concrete
// ============================================================

import 'package:flutter/material.dart';

enum ConcreteGrade {
  C15, C20, C25, C30, C35, C40, C45, C50,
}

extension ConcreteGradeData on ConcreteGrade {
  String get label => name; // "C25"

  double get fck {
    switch (this) {
      case ConcreteGrade.C15: return 15;
      case ConcreteGrade.C20: return 20;
      case ConcreteGrade.C25: return 25;
      case ConcreteGrade.C30: return 30;
      case ConcreteGrade.C35: return 35;
      case ConcreteGrade.C40: return 40;
      case ConcreteGrade.C45: return 45;
      case ConcreteGrade.C50: return 50;
    }
  }

  String get description {
    switch (this) {
      case ConcreteGrade.C15: return 'خرسانة نظافة — غير إنشائية';
      case ConcreteGrade.C20: return 'أساسات بسيطة وجدران حاملة خفيفة';
      case ConcreteGrade.C25: return 'بلاطات وأعمدة سكنية — الأكثر شيوعاً';
      case ConcreteGrade.C30: return 'أسقف تجارية وكمرات وأعمدة';
      case ConcreteGrade.C35: return 'مباني متعددة الطوابق وجسور';
      case ConcreteGrade.C40: return 'إنشاءات ضخمة وخرسانة سابقة الإجهاد';
      case ConcreteGrade.C45: return 'أبراج وجسور كبرى';
      case ConcreteGrade.C50: return 'خرسانة عالية الأداء HPC';
    }
  }

  // Water/Cement ratio — ACI 211.1 Table 6.3.3
  double get wcRatio {
    switch (this) {
      case ConcreteGrade.C15: return 0.80;
      case ConcreteGrade.C20: return 0.70;
      case ConcreteGrade.C25: return 0.60;
      case ConcreteGrade.C30: return 0.55;
      case ConcreteGrade.C35: return 0.48;
      case ConcreteGrade.C40: return 0.42;
      case ConcreteGrade.C45: return 0.38;
      case ConcreteGrade.C50: return 0.34;
    }
  }

  // Cement content kg/m³ — ACI 211.1
  double get cementKgPerM3 {
    switch (this) {
      case ConcreteGrade.C15: return 270;
      case ConcreteGrade.C20: return 320;
      case ConcreteGrade.C25: return 380;
      case ConcreteGrade.C30: return 410;
      case ConcreteGrade.C35: return 440;
      case ConcreteGrade.C40: return 480;
      case ConcreteGrade.C45: return 510;
      case ConcreteGrade.C50: return 550;
    }
  }

  // Water content litres/m³
  double get waterLitresPerM3 => cementKgPerM3 * wcRatio;

  // Fine aggregate (sand) kg/m³
  double get sandKgPerM3 {
    switch (this) {
      case ConcreteGrade.C15: return 820;
      case ConcreteGrade.C20: return 760;
      case ConcreteGrade.C25: return 700;
      case ConcreteGrade.C30: return 670;
      case ConcreteGrade.C35: return 640;
      case ConcreteGrade.C40: return 600;
      case ConcreteGrade.C45: return 570;
      case ConcreteGrade.C50: return 540;
    }
  }

  // Coarse aggregate (gravel) kg/m³
  double get gravelKgPerM3 {
    switch (this) {
      case ConcreteGrade.C15: return 1200;
      case ConcreteGrade.C20: return 1150;
      case ConcreteGrade.C25: return 1100;
      case ConcreteGrade.C30: return 1060;
      case ConcreteGrade.C35: return 1020;
      case ConcreteGrade.C40: return 980;
      case ConcreteGrade.C45: return 940;
      case ConcreteGrade.C50: return 900;
    }
  }

  // Sand volume m³ (density ~1550 kg/m³)
  double get sandM3PerM3 => sandKgPerM3 / 1550;

  // Gravel volume m³ (density ~1650 kg/m³)
  double get gravelM3PerM3 => gravelKgPerM3 / 1650;

  // Cement bags (50 kg each)
  double bagsPerM3() => cementKgPerM3 / 50;

  Color get color {
    switch (this) {
      case ConcreteGrade.C15: return const Color(0xFF90A4AE);
      case ConcreteGrade.C20: return const Color(0xFF78909C);
      case ConcreteGrade.C25: return const Color(0xFF1565C0);
      case ConcreteGrade.C30: return const Color(0xFF1A3A5C);
      case ConcreteGrade.C35: return const Color(0xFF6A1B9A);
      case ConcreteGrade.C40: return const Color(0xFFAD1457);
      case ConcreteGrade.C45: return const Color(0xFFBF360C);
      case ConcreteGrade.C50: return const Color(0xFF212121);
    }
  }

  bool get isStructural => fck >= 20;
}
