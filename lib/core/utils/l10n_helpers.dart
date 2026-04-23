// ============================================================
// l10n_helpers.dart
// Helper functions to get localized labels for enums
// that don't have access to BuildContext
// ============================================================

import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import '../../data/models/structural_element.dart';
import '../../data/models/reinforcement_level.dart';
import '../../data/models/concrete_grade.dart';
import '../../data/models/service_request.dart';

// ── Element Category Labels ────────────────────────────────────
String localizedCategoryLabel(AppLocalizations l10n, ElementCategory cat) {
  switch (cat) {
    case ElementCategory.foundations: return l10n.catFoundations;
    case ElementCategory.columns:     return l10n.catColumns;
    case ElementCategory.beams:       return l10n.catBeams;
    case ElementCategory.slabs:       return l10n.catSlabs;
    case ElementCategory.walls:       return l10n.catWalls;
    case ElementCategory.stairs:      return l10n.catStairs;
  }
}

// ── Element Type Labels ────────────────────────────────────────
String localizedElementLabel(AppLocalizations l10n, ElementType type) {
  switch (type) {
    case ElementType.isolatedFooting:    return l10n.elemIsolatedFooting;
    case ElementType.combinedFooting:    return l10n.elemCombinedFooting;
    case ElementType.stripFooting:       return l10n.elemStripFooting;
    case ElementType.raftFoundation:     return l10n.elemRaftFoundation;
    case ElementType.leanConcrete:       return l10n.elemLeanConcrete;
    case ElementType.rectangularColumn:  return l10n.elemRectColumn;
    case ElementType.circularColumn:     return l10n.elemCircColumn;
    case ElementType.lShapeColumn:       return l10n.elemLColumn;
    case ElementType.rectangularBeam:    return l10n.elemRectBeam;
    case ElementType.tBeam:             return l10n.elemTBeam;
    case ElementType.invertedBeam:      return l10n.elemInvBeam;
    case ElementType.solidSlab:         return l10n.elemSolidSlab;
    case ElementType.hollowBlockSlab:   return l10n.elemHollowSlab;
    case ElementType.waffleSlab:        return l10n.elemWaffleSlab;
    case ElementType.shearWall:         return l10n.elemShearWall;
    case ElementType.retainingWall:     return l10n.elemRetainingWall;
    case ElementType.straightStairSlab: return l10n.elemStairSlab;
  }
}

// ── Dimension Field Labels ─────────────────────────────────────
String localizedDimLabel(AppLocalizations l10n, DimensionField field) {
  switch (field) {
    case DimensionField.length:          return l10n.dimLength;
    case DimensionField.width:           return l10n.dimWidth;
    case DimensionField.depth:           return l10n.dimDepth;
    case DimensionField.thickness:       return l10n.dimThickness;
    case DimensionField.height:          return l10n.dimHeight;
    case DimensionField.diameter:        return l10n.dimDiameter;
    case DimensionField.flangeWidth:     return l10n.dimFlangeWidth;
    case DimensionField.flangeThickness: return l10n.dimFlangeThickness;
    case DimensionField.ribWidth:        return l10n.dimRibWidth;
    case DimensionField.ribSpacing:      return l10n.dimRibSpacing;
    case DimensionField.count:           return l10n.dimCount;
  }
}

// ── Reinforcement Level Labels ─────────────────────────────────
String localizedReinforcementLabel(AppLocalizations l10n, ReinforcementLevel level) {
  switch (level) {
    case ReinforcementLevel.light:  return l10n.reinforceLight;
    case ReinforcementLevel.medium: return l10n.reinforceMedium;
    case ReinforcementLevel.heavy:  return l10n.reinforceHeavy;
  }
}

String localizedReinforcementDesc(AppLocalizations l10n, ReinforcementLevel level) {
  switch (level) {
    case ReinforcementLevel.light:  return l10n.reinforceLightDesc;
    case ReinforcementLevel.medium: return l10n.reinforceMediumDesc;
    case ReinforcementLevel.heavy:  return l10n.reinforceHeavyDesc;
  }
}

// ── Concrete Grade Descriptions ────────────────────────────────
String localizedGradeDesc(AppLocalizations l10n, ConcreteGrade grade) {
  switch (grade) {
    case ConcreteGrade.C15: return l10n.gradeC15Desc;
    case ConcreteGrade.C20: return l10n.gradeC20Desc;
    case ConcreteGrade.C25: return l10n.gradeC25Desc;
    case ConcreteGrade.C30: return l10n.gradeC30Desc;
    case ConcreteGrade.C35: return l10n.gradeC35Desc;
    case ConcreteGrade.C40: return l10n.gradeC40Desc;
    case ConcreteGrade.C45: return l10n.gradeC45Desc;
    case ConcreteGrade.C50: return l10n.gradeC50Desc;
  }
}

// ── Service Request Type Labels ────────────────────────────────
String localizedServiceTypeLabel(AppLocalizations l10n, ServiceRequestType type) {
  switch (type) {
    case ServiceRequestType.concreteMixing: return l10n.svcConcreteMixing;
    case ServiceRequestType.contracting:    return l10n.svcContracting;
  }
}

String localizedServiceTypeDesc(AppLocalizations l10n, ServiceRequestType type) {
  switch (type) {
    case ServiceRequestType.concreteMixing: return l10n.svcConcreteMixingDesc;
    case ServiceRequestType.contracting:    return l10n.svcContractingDesc;
  }
}
