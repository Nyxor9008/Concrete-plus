//العناصر الانشائية

// ============================================================
// structural_element.dart
// All structural element types with dimension requirements
// ============================================================

enum ElementCategory {
  foundations,
  columns,
  beams,
  slabs,
  walls,
  stairs,
}

extension ElementCategoryLabel on ElementCategory {
  String get label {
    switch (this) {
      case ElementCategory.foundations: return 'الأساسات';
      case ElementCategory.columns:     return 'الأعمدة';
      case ElementCategory.beams:       return 'الكمرات';
      case ElementCategory.slabs:       return 'البلاطات';
      case ElementCategory.walls:       return 'الجدران';
      case ElementCategory.stairs:      return 'السلالم';
    }
  }

  String get icon {
    switch (this) {
      case ElementCategory.foundations: return '🏗️';
      case ElementCategory.columns:     return '🏛️';
      case ElementCategory.beams:       return '📏';
      case ElementCategory.slabs:       return '🏠';
      case ElementCategory.walls:       return '🧱';
      case ElementCategory.stairs:      return '🪜';
    }
  }
}

enum ElementType {
  // Foundations
  isolatedFooting,
  combinedFooting,
  stripFooting,
  raftFoundation,
  leanConcrete,
  // Columns
  rectangularColumn,
  circularColumn,
  lShapeColumn,
  // Beams
  rectangularBeam,
  tBeam,
  invertedBeam,
  // Slabs
  solidSlab,
  hollowBlockSlab,
  waffleSlab,
  // Walls
  shearWall,
  retainingWall,
  // Stairs
  straightStairSlab,
}

extension ElementTypeData on ElementType {
  String get label {
    switch (this) {
      case ElementType.isolatedFooting:    return 'قاعدة منفردة';
      case ElementType.combinedFooting:    return 'قاعدة مشتركة';
      case ElementType.stripFooting:       return 'أساس شريطي';
      case ElementType.raftFoundation:     return 'لبشة (أساس عام)';
      case ElementType.leanConcrete:       return 'خرسانة نظافة';
      case ElementType.rectangularColumn: return 'عمود مستطيل';
      case ElementType.circularColumn:    return 'عمود دائري';
      case ElementType.lShapeColumn:      return 'عمود L شكل';
      case ElementType.rectangularBeam:   return 'كمرة مستطيلة';
      case ElementType.tBeam:             return 'كمرة T شكل';
      case ElementType.invertedBeam:      return 'كمرة معكوسة';
      case ElementType.solidSlab:         return 'بلاطة مصمتة';
      case ElementType.hollowBlockSlab:   return 'بلاطة هوردي';
      case ElementType.waffleSlab:        return 'بلاطة وافل';
      case ElementType.shearWall:         return 'جدار حامل (قص)';
      case ElementType.retainingWall:     return 'جدار استنادي';
      case ElementType.straightStairSlab: return 'بلاطة سلم';
    }
  }

  String get icon {
    switch (this) {
      case ElementType.isolatedFooting:    return '⬛';
      case ElementType.combinedFooting:    return '▬';
      case ElementType.stripFooting:       return '▬';
      case ElementType.raftFoundation:     return '⬜';
      case ElementType.leanConcrete:       return '🟫';
      case ElementType.rectangularColumn: return '🔲';
      case ElementType.circularColumn:    return '⭕';
      case ElementType.lShapeColumn:      return '📐';
      case ElementType.rectangularBeam:   return '▬';
      case ElementType.tBeam:             return '⊤';
      case ElementType.invertedBeam:      return '⊥';
      case ElementType.solidSlab:         return '🟦';
      case ElementType.hollowBlockSlab:   return '🔷';
      case ElementType.waffleSlab:        return '🔶';
      case ElementType.shearWall:         return '🧱';
      case ElementType.retainingWall:     return '🏔️';
      case ElementType.straightStairSlab: return '🪜';
    }
  }

  ElementCategory get category {
    switch (this) {
      case ElementType.isolatedFooting:
      case ElementType.combinedFooting:
      case ElementType.stripFooting:
      case ElementType.raftFoundation:
      case ElementType.leanConcrete:
        return ElementCategory.foundations;
      case ElementType.rectangularColumn:
      case ElementType.circularColumn:
      case ElementType.lShapeColumn:
        return ElementCategory.columns;
      case ElementType.rectangularBeam:
      case ElementType.tBeam:
      case ElementType.invertedBeam:
        return ElementCategory.beams;
      case ElementType.solidSlab:
      case ElementType.hollowBlockSlab:
      case ElementType.waffleSlab:
        return ElementCategory.slabs;
      case ElementType.shearWall:
      case ElementType.retainingWall:
        return ElementCategory.walls;
      case ElementType.straightStairSlab:
        return ElementCategory.stairs;
    }
  }

  // What dimension fields are required
  List<DimensionField> get requiredFields {
    switch (this) {
      case ElementType.isolatedFooting:
        return [DimensionField.length, DimensionField.width,
                DimensionField.thickness, DimensionField.count];
      case ElementType.combinedFooting:
        return [DimensionField.length, DimensionField.width,
                DimensionField.thickness, DimensionField.count];
      case ElementType.stripFooting:
        return [DimensionField.length, DimensionField.width,
                DimensionField.thickness];
      case ElementType.raftFoundation:
        return [DimensionField.length, DimensionField.width,
                DimensionField.thickness];
      case ElementType.leanConcrete:
        return [DimensionField.length, DimensionField.width,
                DimensionField.thickness];
      case ElementType.rectangularColumn:
        return [DimensionField.width, DimensionField.depth,
                DimensionField.height, DimensionField.count];
      case ElementType.circularColumn:
        return [DimensionField.diameter, DimensionField.height,
                DimensionField.count];
      case ElementType.lShapeColumn:
        return [DimensionField.length, DimensionField.width,
                DimensionField.depth, DimensionField.thickness,
                DimensionField.height, DimensionField.count];
      case ElementType.rectangularBeam:
        return [DimensionField.width, DimensionField.depth,
                DimensionField.length, DimensionField.count];
      case ElementType.tBeam:
        return [DimensionField.width, DimensionField.depth,
                DimensionField.flangeWidth, DimensionField.flangeThickness,
                DimensionField.length, DimensionField.count];
      case ElementType.invertedBeam:
        return [DimensionField.width, DimensionField.depth,
                DimensionField.length, DimensionField.count];
      case ElementType.solidSlab:
        return [DimensionField.length, DimensionField.width,
                DimensionField.thickness];
      case ElementType.hollowBlockSlab:
        return [DimensionField.length, DimensionField.width,
                DimensionField.thickness];
      case ElementType.waffleSlab:
        return [DimensionField.length, DimensionField.width,
                DimensionField.thickness, DimensionField.ribWidth,
                DimensionField.ribSpacing];
      case ElementType.shearWall:
        return [DimensionField.length, DimensionField.thickness,
                DimensionField.height];
      case ElementType.retainingWall:
        return [DimensionField.length, DimensionField.thickness,
                DimensionField.height];
      case ElementType.straightStairSlab:
        return [DimensionField.length, DimensionField.width,
                DimensionField.thickness];
    }
  }

  // Default recommended concrete grade
  String get recommendedGrade {
    switch (category) {
      case ElementCategory.foundations: return 'C25';
      case ElementCategory.columns:     return 'C30';
      case ElementCategory.beams:       return 'C25';
      case ElementCategory.slabs:       return 'C25';
      case ElementCategory.walls:       return 'C25';
      case ElementCategory.stairs:      return 'C25';
    }
  }
}

enum DimensionField {
  length, width, depth, thickness, height,
  diameter, flangeWidth, flangeThickness,
  ribWidth, ribSpacing, count,
}

extension DimensionFieldData on DimensionField {
  String get label {
    switch (this) {
      case DimensionField.length:          return 'الطول (م)';
      case DimensionField.width:           return 'العرض (م)';
      case DimensionField.depth:           return 'العمق (م)';
      case DimensionField.thickness:       return 'السُّمك (م)';
      case DimensionField.height:          return 'الارتفاع (م)';
      case DimensionField.diameter:        return 'القطر (م)';
      case DimensionField.flangeWidth:     return 'عرض الجناح (م)';
      case DimensionField.flangeThickness: return 'سُمك الجناح (م)';
      case DimensionField.ribWidth:        return 'عرض الضلع (م)';
      case DimensionField.ribSpacing:      return 'مسافة الأضلاع (م)';
      case DimensionField.count:           return 'العدد';
    }
  }

  String get hint {
    switch (this) {
      case DimensionField.length:          return 'مثال: 5.0';
      case DimensionField.width:           return 'مثال: 4.0';
      case DimensionField.depth:           return 'مثال: 0.5';
      case DimensionField.thickness:       return 'مثال: 0.20';
      case DimensionField.height:          return 'مثال: 3.0';
      case DimensionField.diameter:        return 'مثال: 0.40';
      case DimensionField.flangeWidth:     return 'مثال: 1.2';
      case DimensionField.flangeThickness: return 'مثال: 0.12';
      case DimensionField.ribWidth:        return 'مثال: 0.15';
      case DimensionField.ribSpacing:      return 'مثال: 0.60';
      case DimensionField.count:           return 'مثال: 4';
    }
  }

  bool get isCount => this == DimensionField.count;
}
