import 'package:bloc_test/bloc_test.dart';
import 'package:core_shared/models/daily_eating_model.dart';
import 'package:core_shared/models/daily_workout_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/data/repositories/nutrition_diary_repository.dart';
import 'package:mobile/data/repositories/workout_diary_repository.dart';
import 'package:mobile/presentation/bloc/metrics/metrics_detail_cubit.dart';
import 'package:mobile/presentation/bloc/metrics/metrics_detail_state.dart';
import 'package:mocktail/mocktail.dart';

class MockNutritionDiaryRepository extends Mock implements NutritionDiaryRepository {}

class MockWorkoutDiaryRepository extends Mock implements WorkoutDiaryRepository {}

void main() {
  late MockNutritionDiaryRepository mockNutritionRepo;
  late MockWorkoutDiaryRepository mockWorkoutRepo;

  setUp(() {
    mockNutritionRepo = MockNutritionDiaryRepository();
    mockWorkoutRepo = MockWorkoutDiaryRepository();
  });

  group('MetricsDetailCubit', () {
    blocTest<MetricsDetailCubit, MetricsDetailState>(
      'workoutsOnly: fetchData gọi workoutRepo và cập nhật workouts',
      setUp: () {
        when(() => mockWorkoutRepo.getDailyWorkoutRange(any(), any()))
            .thenAnswer((_) async => <DailyWorkoutModel>[]);
      },
      build: () => MetricsDetailCubit(
        source: MetricsDataSource.workoutsOnly,
        nutritionRepo: mockNutritionRepo,
        workoutRepo: mockWorkoutRepo,
      ),
      act: (cubit) => cubit.fetchData(),
      expect: () => [
        const MetricsDetailState(isLoading: true),
        const MetricsDetailState(isLoading: false, workouts: []),
      ],
      verify: (_) {
        verify(() => mockWorkoutRepo.getDailyWorkoutRange(any(), any())).called(1);
        verifyNever(() => mockNutritionRepo.getDailyEatingRange(any(), any()));
      },
    );

    blocTest<MetricsDetailCubit, MetricsDetailState>(
      'eatingsOnly: fetchData gọi nutritionRepo và cập nhật eatings',
      setUp: () {
        when(() => mockNutritionRepo.getDailyEatingRange(any(), any()))
            .thenAnswer((_) async => <DailyEatingModel>[]);
      },
      build: () => MetricsDetailCubit(
        source: MetricsDataSource.eatingsOnly,
        nutritionRepo: mockNutritionRepo,
        workoutRepo: mockWorkoutRepo,
      ),
      act: (cubit) => cubit.fetchData(),
      expect: () => [
        const MetricsDetailState(isLoading: true),
        const MetricsDetailState(isLoading: false, eatings: []),
      ],
      verify: (_) {
        verify(() => mockNutritionRepo.getDailyEatingRange(any(), any())).called(1);
        verifyNever(() => mockWorkoutRepo.getDailyWorkoutRange(any(), any()));
      },
    );

    blocTest<MetricsDetailCubit, MetricsDetailState>(
      'both: fetchData gọi song song cả nutritionRepo và workoutRepo',
      setUp: () {
        when(() => mockNutritionRepo.getDailyEatingRange(any(), any()))
            .thenAnswer((_) async => <DailyEatingModel>[]);
        when(() => mockWorkoutRepo.getDailyWorkoutRange(any(), any()))
            .thenAnswer((_) async => <DailyWorkoutModel>[]);
      },
      build: () => MetricsDetailCubit(
        source: MetricsDataSource.both,
        nutritionRepo: mockNutritionRepo,
        workoutRepo: mockWorkoutRepo,
      ),
      act: (cubit) => cubit.fetchData(),
      expect: () => [
        const MetricsDetailState(isLoading: true),
        const MetricsDetailState(isLoading: false, eatings: [], workouts: []),
      ],
      verify: (_) {
        verify(() => mockNutritionRepo.getDailyEatingRange(any(), any())).called(1);
        verify(() => mockWorkoutRepo.getDailyWorkoutRange(any(), any())).called(1);
      },
    );

    blocTest<MetricsDetailCubit, MetricsDetailState>(
      'setWeekly(false) chuyển sang 30 ngày và tự động tải lại dữ liệu',
      setUp: () {
        when(() => mockWorkoutRepo.getDailyWorkoutRange(any(), any()))
            .thenAnswer((_) async => <DailyWorkoutModel>[]);
      },
      build: () => MetricsDetailCubit(
        source: MetricsDataSource.workoutsOnly,
        nutritionRepo: mockNutritionRepo,
        workoutRepo: mockWorkoutRepo,
      ),
      seed: () => const MetricsDetailState(isWeekly: true, isLoading: false),
      act: (cubit) => cubit.setWeekly(false),
      expect: () => [
        const MetricsDetailState(isWeekly: false, isLoading: false),
        const MetricsDetailState(isWeekly: false, isLoading: true),
        const MetricsDetailState(isWeekly: false, isLoading: false, workouts: []),
      ],
    );

    blocTest<MetricsDetailCubit, MetricsDetailState>(
      'emit errorMessage khi repository ném lỗi',
      setUp: () {
        when(() => mockNutritionRepo.getDailyEatingRange(any(), any()))
            .thenThrow(Exception('Timeout'));
      },
      build: () => MetricsDetailCubit(
        source: MetricsDataSource.eatingsOnly,
        nutritionRepo: mockNutritionRepo,
        workoutRepo: mockWorkoutRepo,
      ),
      act: (cubit) => cubit.fetchData(),
      expect: () => [
        const MetricsDetailState(isLoading: true),
        const MetricsDetailState(
          isLoading: false,
          errorMessage: 'Không thể tải dữ liệu: Exception: Timeout',
        ),
      ],
    );
  });
}
