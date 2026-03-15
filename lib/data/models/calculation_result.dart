// ============================================================
// calculation_result.dart
// Full calculation result with Firestore serialization
// ============================================================

import 'package:cloud_firestore/cloud_firestore.dart';
import 'concrete_grade.dart';
import 'structural_element.dart';
import 'reinforcement_level.dart';

class MaterialQuantities {
  final double concreteVolume;    // m³ (net)
  final double concreteWithWaste; // m³ (+ 5% waste)
  final double cementKg;
  final double cementBags;        // 50kg bags
  final double sandKg;
  final double sandM3;
  final double gravelKg;
  final double gravelM3;
  final double waterLitres;
  final double steelKg;
  final double steelTons;

  const MaterialQuantities({
    required this.concreteVolume,
    required this.concreteWithWaste,
    required this.cementKg,
    required this.cementBags,
    required this.sandKg,
    required this.sandM3,
    required this.gravelKg,
    required this.gravelM3,
    required this.waterLitres,
    required this.steelKg,
    required this.steelTons,
  });

  Map<String, dynamic> toMap() => {
    'concreteVolume':    concreteVolume,
    'concreteWithWaste': concreteWithWaste,
    'cementKg':          cementKg,
    'cementBags':        cementBags,
    'sandKg':            sandKg,
    'sandM3':            sandM3,
    'gravelKg':          gravelKg,
    'gravelM3':          gravelM3,
    'waterLitres':       waterLitres,
    'steelKg':           steelKg,
    'steelTons':         steelTons,
  };

  factory MaterialQuantities.fromMap(Map<String, dynamic> m) =>
      MaterialQuantities(
        concreteVolume:    (m['concreteVolume'] as num).toDouble(),
        concreteWithWaste: (m['concreteWithWaste'] as num).toDouble(),
        cementKg:          (m['cementKg'] as num).toDouble(),
        cementBags:        (m['cementBags'] as num).toDouble(),
        sandKg:            (m['sandKg'] as num).toDouble(),
        sandM3:            (m['sandM3'] as num).toDouble(),
        gravelKg:          (m['gravelKg'] as num).toDouble(),
        gravelM3:          (m['gravelM3'] as num).toDouble(),
        waterLitres:       (m['waterLitres'] as num).toDouble(),
        steelKg:           (m['steelKg'] as num).toDouble(),
        steelTons:         (m['steelTons'] as num).toDouble(),
      );
}

class CalculationResult {
  final String? id;
  final String userId;
  final String projectName;
  final ElementType elementType;
  final ConcreteGrade concreteGrade;
  final ReinforcementLevel reinforcementLevel;
  final Map<String, double> dimensions;
  final MaterialQuantities quantities;
  final DateTime createdAt;
  final String referenceCode; // ACI 211.1 / BS 8110

  const CalculationResult({
    this.id,
    required this.userId,
    required this.projectName,
    required this.elementType,
    required this.concreteGrade,
    required this.reinforcementLevel,
    required this.dimensions,
    required this.quantities,
    required this.createdAt,
    required this.referenceCode,
  });

  Map<String, dynamic> toFirestore() => {
    'userId':             userId,
    'projectName':        projectName,
    'elementType':        elementType.name,
    'concreteGrade':      concreteGrade.name,
    'reinforcementLevel': reinforcementLevel.name,
    'dimensions':         dimensions,
    'quantities':         quantities.toMap(),
    'createdAt':          Timestamp.fromDate(createdAt),
    'referenceCode':      referenceCode,
  };

  factory CalculationResult.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return CalculationResult(
      id: doc.id,
      userId: d['userId'],
      projectName: d['projectName'],
      elementType: ElementType.values
          .firstWhere((e) => e.name == d['elementType']),
      concreteGrade: ConcreteGrade.values
          .firstWhere((e) => e.name == d['concreteGrade']),
      reinforcementLevel: ReinforcementLevel.values
          .firstWhere((e) => e.name == d['reinforcementLevel']),
      dimensions: Map<String, double>.from(
          (d['dimensions'] as Map).map(
              (k, v) => MapEntry(k, (v as num).toDouble()))),
      quantities: MaterialQuantities.fromMap(
          d['quantities'] as Map<String, dynamic>),
      createdAt: (d['createdAt'] as Timestamp).toDate(),
      referenceCode: d['referenceCode'] ?? 'ACI 211.1',
    );
  }

  CalculationResult copyWith({String? id}) => CalculationResult(
    id: id ?? this.id,
    userId: userId,
    projectName: projectName,
    elementType: elementType,
    concreteGrade: concreteGrade,
    reinforcementLevel: reinforcementLevel,
    dimensions: dimensions,
    quantities: quantities,
    createdAt: createdAt,
    referenceCode: referenceCode,
  );
}
