//مستويات التسليح

// ============================================================
// reinforcement_level.dart
// Reinforcement ratios per ACI 318-19
// ============================================================

enum ReinforcementLevel { light, medium, heavy }

extension ReinforcementLevelData on ReinforcementLevel {
  String get label {
    switch (this) {
      case ReinforcementLevel.light:  return 'خفيف';
      case ReinforcementLevel.medium: return 'متوسط';
      case ReinforcementLevel.heavy:  return 'ثقيل';
    }
  }

  String get description {
    switch (this) {
      case ReinforcementLevel.light:
        return 'ρ ≈ 0.5% — بلاطات رفيعة وعناصر ثانوية';
      case ReinforcementLevel.medium:
        return 'ρ ≈ 1.0% — بلاطات وكمرات عادية';
      case ReinforcementLevel.heavy:
        return 'ρ ≈ 1.5% — أعمدة وعناصر إنشائية رئيسية';
    }
  }

  // Steel kg per m³ of concrete — ACI 318-19
  double get steelKgPerM3 {
    switch (this) {
      case ReinforcementLevel.light:  return 80;
      case ReinforcementLevel.medium: return 120;
      case ReinforcementLevel.heavy:  return 160;
    }
  }

  String get icon {
    switch (this) {
      case ReinforcementLevel.light:  return '🔵';
      case ReinforcementLevel.medium: return '🟡';
      case ReinforcementLevel.heavy:  return '🔴';
    }
  }
}
