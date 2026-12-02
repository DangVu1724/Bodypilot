import 'dart:convert';
import 'package:core_shared/models/food_category_model.dart';
import 'package:core_shared/models/food_model.dart';
import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/food_tables.dart';

part 'food_dao.g.dart';

@DriftAccessor(tables: [Foods, FoodCategories])
class FoodDao extends DatabaseAccessor<AppDatabase> with _$FoodDaoMixin {
  FoodDao(super.db);

  /// Thêm danh sách món ăn vào Drift SQLite theo lô (1,000 món/lần)
  Future<void> insertFoods(List<FoodModel> foodsList) async {
    const chunkSize = 1000;
    for (var i = 0; i < foodsList.length; i += chunkSize) {
      final end = (i + chunkSize < foodsList.length) ? i + chunkSize : foodsList.length;
      final chunk = foodsList.sublist(i, end);
      await batch((b) {
        b.insertAllOnConflictUpdate(
          foods,
          chunk.map((food) => FoodsCompanion.insert(
            id: food.id,
            name: food.name,
            type: food.type,
            categoryId: Value(food.category?.id),
            rawJson: jsonEncode(food.toJson()),
          )),
        );
      });
    }
  }

  /// Thêm danh mục món ăn vào Drift SQLite
  Future<void> insertCategories(List<FoodCategoryModel> categoriesList) async {
    await batch((b) {
      b.insertAllOnConflictUpdate(
        foodCategories,
        categoriesList.map((cat) => FoodCategoriesCompanion.insert(
          id: cat.id,
          name: cat.name,
          rawJson: jsonEncode(cat.toJson()),
        )),
      );
    });
  }

  /// Tìm kiếm món ăn ngoại tuyến
  Future<List<FoodModel>> searchFoodsOffline(
    String query, {
    String? categoryId,
    String? type,
    int limit = 100,
    int offset = 0,
  }) async {
    final queryStatement = select(foods)
      ..where((tbl) {
        Expression<bool> predicate = const Constant(true);
        if (query.isNotEmpty) {
          predicate = predicate & tbl.name.like('%$query%');
        }
        if (categoryId != null && categoryId.isNotEmpty) {
          predicate = predicate & tbl.categoryId.equals(categoryId);
        }
        if (type != null && type.isNotEmpty) {
          predicate = predicate & (tbl.type.equals(type) | tbl.type.equals('BOTH'));
        }
        return predicate;
      })
      ..orderBy([(tbl) => OrderingTerm.asc(tbl.name)])
      ..limit(limit, offset: offset);

    final rows = await queryStatement.get();
    return rows.map((row) {
      return FoodModel.fromJson(jsonDecode(row.rawJson) as Map<String, dynamic>);
    }).toList();
  }

  /// Lấy danh mục món ăn ngoại tuyến
  Future<List<FoodCategoryModel>> getCategoriesOffline() async {
    final queryStatement = select(foodCategories)
      ..orderBy([(tbl) => OrderingTerm.asc(tbl.name)]);

    final rows = await queryStatement.get();
    return rows.map((row) {
      return FoodCategoryModel.fromJson(jsonDecode(row.rawJson) as Map<String, dynamic>);
    }).toList();
  }

  /// Xóa dữ liệu bộ nhớ tạm món ăn
  Future<void> clearCache() async {
    await delete(foods).go();
    await delete(foodCategories).go();
  }
}
