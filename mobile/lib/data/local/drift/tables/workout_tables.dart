import 'package:drift/drift.dart';

@TableIndex(name: 'idx_exercises_name', columns: {#name})
@TableIndex(name: 'idx_exercises_bodypart', columns: {#bodyPartId})
@TableIndex(name: 'idx_exercises_difficulty', columns: {#difficulty})
@TableIndex(name: 'idx_exercises_category', columns: {#categoryId})
class Exercises extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get code => text()();
  TextColumn get difficulty => text().nullable()();
  TextColumn get bodyPartId => text().nullable()();
  TextColumn get categoryId => text().nullable()();
  TextColumn get targetMuscleId => text().nullable()();
  TextColumn get rawJson => text()();

  @override
  Set<Column> get primaryKey => {id};
}

@TableIndex(name: 'idx_plans_goal', columns: {#goal})
class WorkoutPlans extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get goal => text().nullable()();
  TextColumn get difficulty => text().nullable()();
  TextColumn get rawJson => text()();

  @override
  Set<Column> get primaryKey => {id};
}
