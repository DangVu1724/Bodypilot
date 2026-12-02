import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'daos/food_dao.dart';
import 'daos/workout_dao.dart';
import 'tables/food_tables.dart';
import 'tables/workout_tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [Foods, FoodCategories, Exercises, WorkoutPlans],
  daos: [FoodDao, WorkoutDao],
)
class AppDatabase extends _$AppDatabase {
  static final AppDatabase instance = AppDatabase._internal();

  AppDatabase._internal() : super(_openConnection());

  AppDatabase.forTesting(super.e);

  @override
  int get schemaVersion => 1;

  static LazyDatabase _openConnection() {
    return LazyDatabase(() async {
      final dbFolder = await getApplicationDocumentsDirectory();
      final file = File(p.join(dbFolder.path, 'bodypilot.sqlite'));
      return NativeDatabase.createInBackground(file);
    });
  }

  /// Xóa toàn bộ bộ nhớ tạm offline
  Future<void> clearAllCache() async {
    await foodDao.clearCache();
    await workoutDao.clearCache();
  }
}
