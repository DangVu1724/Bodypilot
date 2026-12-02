import 'dart:convert';
import 'package:core_shared/models/exercise_model.dart';
import 'package:core_shared/models/workout_plan_model.dart';
import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/workout_tables.dart';

part 'workout_dao.g.dart';

@DriftAccessor(tables: [Exercises, WorkoutPlans])
class WorkoutDao extends DatabaseAccessor<AppDatabase> with _$WorkoutDaoMixin {
  WorkoutDao(super.db);

  /// Thêm danh sách bài tập vào Drift SQLite theo lô
  Future<void> insertExercises(List<ExerciseModel> exercisesList) async {
    await batch((b) {
      b.insertAllOnConflictUpdate(
        exercises,
        exercisesList.map((ex) => ExercisesCompanion.insert(
          id: ex.id,
          name: ex.name,
          code: ex.code,
          difficulty: Value(ex.difficulty),
          bodyPartId: Value(ex.bodyPart?.id),
          categoryId: Value(ex.category?.id),
          targetMuscleId: Value(ex.targetMuscle?.id),
          rawJson: jsonEncode(ex.toJson()),
        )),
      );
    });
  }

  /// Thêm danh sách kế hoạch tập vào Drift SQLite
  Future<void> insertPlans(List<WorkoutPlanModel> plansList) async {
    await batch((b) {
      b.insertAllOnConflictUpdate(
        workoutPlans,
        plansList.map((plan) => WorkoutPlansCompanion.insert(
          id: plan.id ?? '',
          name: plan.title,
          goal: Value(plan.goal),
          difficulty: Value(plan.difficulty),
          rawJson: jsonEncode(plan.toJson()),
        )),
      );
    });
  }

  /// Tìm kiếm bài tập ngoại tuyến
  Future<List<ExerciseModel>> searchExercisesOffline(
    String query, {
    String? bodyPartId,
    String? categoryId,
    String? difficulty,
    int limit = 20,
    int offset = 0,
  }) async {
    final queryStatement = select(exercises)
      ..where((tbl) {
        Expression<bool> predicate = const Constant(true);
        if (query.isNotEmpty) {
          predicate = predicate & tbl.name.like('%$query%');
        }
        if (bodyPartId != null && bodyPartId.isNotEmpty) {
          predicate = predicate & tbl.bodyPartId.equals(bodyPartId);
        }
        if (categoryId != null && categoryId.isNotEmpty) {
          predicate = predicate & tbl.categoryId.equals(categoryId);
        }
        if (difficulty != null && difficulty.isNotEmpty) {
          predicate = predicate & tbl.difficulty.equals(difficulty);
        }
        return predicate;
      })
      ..orderBy([(tbl) => OrderingTerm.asc(tbl.name)])
      ..limit(limit, offset: offset);

    final rows = await queryStatement.get();
    return rows.map((row) {
      return ExerciseModel.fromJson(jsonDecode(row.rawJson) as Map<String, dynamic>);
    }).toList();
  }

  /// Lấy danh sách kế hoạch tập ngoại tuyến
  Future<List<WorkoutPlanModel>> getPlansOffline({String? goal}) async {
    final queryStatement = select(workoutPlans);
    if (goal != null && goal.isNotEmpty) {
      queryStatement.where((tbl) => tbl.goal.equals(goal));
    }
    queryStatement.orderBy([(tbl) => OrderingTerm.asc(tbl.name)]);

    final rows = await queryStatement.get();
    return rows.map((row) {
      return WorkoutPlanModel.fromJson(jsonDecode(row.rawJson) as Map<String, dynamic>);
    }).toList();
  }

  /// Xóa dữ liệu bộ nhớ tạm bài tập và kế hoạch tập
  Future<void> clearCache() async {
    await delete(exercises).go();
    await delete(workoutPlans).go();
  }
}
