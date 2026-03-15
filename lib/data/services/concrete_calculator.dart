// ============================================================
// concrete_calculator.dart
// Engineering calculation engine
// References:
//   - ACI 211.1-91: Standard Practice for Selecting Proportions
//   - ACI 318-19: Building Code Requirements for Structural Concrete
//   - BS 8110-1:1997: Structural use of concrete
// ============================================================

import 'dart:math';
import '../models/concrete_grade.dart';
import '../models/structural_element.dart';
import '../models/reinforcement_level.dart';
import '../models/calculation_result.dart';

class ConcreteCalculator {
  static const double _wasteFactor = 1.05; // 5% waste — ACI practice

  // ── Main calculation entry point ──────────────────────────────
  static MaterialQuantities calculate({
    required ElementType elementType,
    required Map<String, double> dimensions,
    required ConcreteGrade grade,
    required ReinforcementLevel reinforcement,
  }) {
    final netVolume = _calculateVolume(elementType, dimensions);
    final grossVolume = netVolume * _wasteFactor;

    final cement = grossVolume * grade.cementKgPerM3;
    final sand = grossVolume * grade.sandKgPerM3;
    final gravel = grossVolume * grade.gravelKgPerM3;
    final water = grossVolume * grade.waterLitresPerM3;
    final steel = grossVolume * reinforcement.steelKgPerM3;

    return MaterialQuantities(
      concreteVolume: _round(netVolume),
      concreteWithWaste: _round(grossVolume),
      cementKg: _round(cement),
      cementBags: _round(cement / 50),
      sandKg: _round(sand),
      sandM3: _round(sand / 1550),
      gravelKg: _round(gravel),
      gravelM3: _round(gravel / 1650),
      waterLitres: _round(water),
      steelKg: _round(steel),
      steelTons: _round(steel / 1000),
    );
  }

  // ── Volume formulas ───────────────────────────────────────────
  static double _calculateVolume(ElementType type, Map<String, double> d) {
    switch (type) {
      // ── Foundations ──────────────────────────────────────────
      case ElementType.isolatedFooting:
        return _get(d, 'length') *
            _get(d, 'width') *
            _get(d, 'thickness') *
            _get(d, 'count', def: 1);

      case ElementType.combinedFooting:
        return _get(d, 'length') *
            _get(d, 'width') *
            _get(d, 'thickness') *
            _get(d, 'count', def: 1);

      case ElementType.stripFooting:
        return _get(d, 'length') * _get(d, 'width') * _get(d, 'thickness');

      case ElementType.raftFoundation:
        return _get(d, 'length') * _get(d, 'width') * _get(d, 'thickness');

      case ElementType.leanConcrete:
        return _get(d, 'length') * _get(d, 'width') * _get(d, 'thickness');

      // ── Columns ──────────────────────────────────────────────
      case ElementType.rectangularColumn:
        // V = b × d × h × count — ACI 318 Section 10
        return _get(d, 'width') *
            _get(d, 'depth') *
            _get(d, 'height') *
            _get(d, 'count', def: 1);

      case ElementType.circularColumn:
        // V = π × r² × h × count
        final r = _get(d, 'diameter') / 2;
        return pi * r * r * _get(d, 'height') * _get(d, 'count', def: 1);

      case ElementType.lShapeColumn:
        // L-shape = Full rect - missing corner rect
        final outerArea = _get(d, 'length') * _get(d, 'width');
        final innerArea = (_get(d, 'length') - _get(d, 'thickness')) *
            (_get(d, 'width') - _get(d, 'depth'));
        return (outerArea - innerArea) *
            _get(d, 'height') *
            _get(d, 'count', def: 1);

      // ── Beams ─────────────────────────────────────────────────
      case ElementType.rectangularBeam:
        return _get(d, 'width') *
            _get(d, 'depth') *
            _get(d, 'length') *
            _get(d, 'count', def: 1);

      case ElementType.tBeam:
        // T-Beam = web + flange — ACI 318 Section 6.3
        final webArea = _get(d, 'width') * _get(d, 'depth');
        final flangeArea = _get(d, 'flangeWidth') * _get(d, 'flangeThickness');
        return (webArea + flangeArea) *
            _get(d, 'length') *
            _get(d, 'count', def: 1);

      case ElementType.invertedBeam:
        return _get(d, 'width') *
            _get(d, 'depth') *
            _get(d, 'length') *
            _get(d, 'count', def: 1);

      // ── Slabs ─────────────────────────────────────────────────
      case ElementType.solidSlab:
        return _get(d, 'length') * _get(d, 'width') * _get(d, 'thickness');

      case ElementType.hollowBlockSlab:
        // Hollow block: ~65% concrete, 35% hollow
        return _get(d, 'length') *
            _get(d, 'width') *
            _get(d, 'thickness') *
            0.65;

      case ElementType.waffleSlab:
        // Waffle: topping + ribs
        final toppingVol =
            _get(d, 'length') * _get(d, 'width') * (_get(d, 'thickness') * 0.3);
        final ribSpacing = _get(d, 'ribSpacing');
        final ribWidth = _get(d, 'ribWidth');
        final ribDepth = _get(d, 'thickness') * 0.7;
        final nRibsX = (_get(d, 'length') / ribSpacing).floor().toDouble();
        final nRibsY = (_get(d, 'width') / ribSpacing).floor().toDouble();
        // final ribsVol = (nRibsX * _get(d, 'width') +
        //                  nRibsY * _get(d, 'length')) *
        //                 ribWidth * ribDepth;
        final ribsVolX = nRibsX * _get(d, 'width') * ribWidth * ribDepth;
        final ribsVolY = nRibsY * _get(d, 'length') * ribWidth * ribDepth;
        final overlapVol = nRibsX * nRibsY * ribWidth * ribWidth * ribDepth;
        final ribsVol = ribsVolX + ribsVolY - overlapVol;
        return toppingVol + ribsVol;

      // ── Walls ─────────────────────────────────────────────────
      case ElementType.shearWall:
        return _get(d, 'length') * _get(d, 'thickness') * _get(d, 'height');

      case ElementType.retainingWall:
        return _get(d, 'length') * _get(d, 'thickness') * _get(d, 'height');

      // ── Stairs ───────────────────────────────────────────────
      case ElementType.straightStairSlab:
        // Inclined slab volume
        return _get(d, 'length') * _get(d, 'width') * _get(d, 'thickness');
    }
  }

  static double _get(Map<String, double> d, String key, {double def = 0}) =>
      d[key] ?? def;

  static double _round(double v) => (v * 100).round() / 100;
}
