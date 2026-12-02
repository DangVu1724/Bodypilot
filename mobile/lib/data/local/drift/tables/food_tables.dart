import 'package:drift/drift.dart';

@TableIndex(name: 'idx_foods_name', columns: {#name})
@TableIndex(name: 'idx_foods_category', columns: {#categoryId})
@TableIndex(name: 'idx_foods_type', columns: {#type})
class Foods extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get type => text()();
  TextColumn get categoryId => text().nullable()();
  TextColumn get rawJson => text()();

  @override
  Set<Column> get primaryKey => {id};
}

@TableIndex(name: 'idx_categories_name', columns: {#name})
class FoodCategories extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get rawJson => text()();

  @override
  Set<Column> get primaryKey => {id};
}
