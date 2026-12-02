import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/utils/calorie_calculator.dart';

void main() {
  group('CalorieCalculator.calculateCaloriesBurned', () {
    test('tính đúng lượng calo tiêu thụ theo công thức chuẩn ACSM', () {
      // (8.0 * 3.5 * 70 / 200) * 30 = 9.8 * 30 = 294.0
      final result = CalorieCalculator.calculateCaloriesBurned(
        metValue: 8.0,
        weightKg: 70.0,
        durationMinutes: 30.0,
      );

      expect(result, closeTo(294.0, 0.0001));
    });

    test('tính chính xác với các giá trị số thập phân', () {
      // (4.3 * 3.5 * 58.5 / 200) * 12.5 = 55.0265625
      final result = CalorieCalculator.calculateCaloriesBurned(
        metValue: 4.3,
        weightKg: 58.5,
        durationMinutes: 12.5,
      );

      expect(result, closeTo(55.0265625, 0.0001));
    });

    test('dùng giá trị mặc định 5.0 MET khi metValue <= 0', () {
      // Expected: (5.0 * 3.5 * 70 / 200) * 20 = 122.5
      final resultZero = CalorieCalculator.calculateCaloriesBurned(
        metValue: 0.0,
        weightKg: 70.0,
        durationMinutes: 20.0,
      );
      final resultNegative = CalorieCalculator.calculateCaloriesBurned(
        metValue: -3.0,
        weightKg: 70.0,
        durationMinutes: 20.0,
      );

      expect(resultZero, closeTo(122.5, 0.0001));
      expect(resultNegative, closeTo(122.5, 0.0001));
    });

    test('dùng giá trị mặc định 65.0 kg khi weightKg <= 0', () {
      // Expected: (6.0 * 3.5 * 65 / 200) * 30 = 204.75
      final resultZero = CalorieCalculator.calculateCaloriesBurned(
        metValue: 6.0,
        weightKg: 0.0,
        durationMinutes: 30.0,
      );
      final resultNegative = CalorieCalculator.calculateCaloriesBurned(
        metValue: 6.0,
        weightKg: -50.0,
        durationMinutes: 30.0,
      );

      expect(resultZero, closeTo(204.75, 0.0001));
      expect(resultNegative, closeTo(204.75, 0.0001));
    });

    test('trả về 0.0 khi durationMinutes <= 0', () {
      final resultZero = CalorieCalculator.calculateCaloriesBurned(
        metValue: 8.0,
        weightKg: 70.0,
        durationMinutes: 0.0,
      );
      final resultNegative = CalorieCalculator.calculateCaloriesBurned(
        metValue: 8.0,
        weightKg: 70.0,
        durationMinutes: -15.0,
      );

      expect(resultZero, equals(0.0));
      expect(resultNegative, equals(0.0));
    });

    test('áp dụng đồng thời cả fallback MET (5.0) và weight (65.0) khi cả hai <= 0', () {
      // Expected: (5.0 * 3.5 * 65 / 200) * 40 = 227.5
      final result = CalorieCalculator.calculateCaloriesBurned(
        metValue: 0.0,
        weightKg: -10.0,
        durationMinutes: 40.0,
      );

      expect(result, closeTo(227.5, 0.0001));
    });
  });
}
