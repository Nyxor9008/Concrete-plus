//حفظ وجلب البيانات
// ============================================================
// project_service.dart
// Firestore CRUD for calculation results (projects)
// ============================================================

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:tiez/data/models/calculation_result.dart';

class ProjectService {
  final _db = FirebaseFirestore.instance;
  static const _col = 'projects';

  // ── Save new project ──────────────────────────────────────────
  Future<CalculationResult> saveProject(CalculationResult result) async {
    final doc = await _db.collection(_col).add(result.toFirestore());
    return result.copyWith(id: doc.id);
  }

  // ── Get user projects (real-time) ─────────────────────────────
  Stream<List<CalculationResult>> userProjectsStream(String userId) =>
      _db
          .collection(_col)
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .snapshots()
          .map((s) => s.docs
              .map(CalculationResult.fromFirestore)
              .toList());

  // ── Get ALL projects (Admin only) ─────────────────────────────
  Stream<List<CalculationResult>> allProjectsStream() =>
      _db
          .collection(_col)
          .orderBy('createdAt', descending: true)
          .snapshots()
          .map((s) => s.docs
              .map(CalculationResult.fromFirestore)
              .toList());

  // ── Get single project ────────────────────────────────────────
  Future<CalculationResult?> getProject(String id) async {
    final doc = await _db.collection(_col).doc(id).get();
    if (!doc.exists) return null;
    return CalculationResult.fromFirestore(doc);
  }

  // ── Delete project ────────────────────────────────────────────
  Future<void> deleteProject(String id) =>
      _db.collection(_col).doc(id).delete();

  // ── Update project name ───────────────────────────────────────
  Future<void> updateProjectName(String id, String name) =>
      _db.collection(_col).doc(id).update({'projectName': name});
}




