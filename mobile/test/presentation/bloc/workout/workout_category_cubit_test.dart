import 'package:bloc_test/bloc_test.dart';
import 'package:core_shared/models/workout_category_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/data/repositories/exercise_repository.dart';
import 'package:mobile/presentation/bloc/workout/workout_category_cubit.dart';
import 'package:mobile/presentation/bloc/workout/workout_category_state.dart';
import 'package:mocktail/mocktail.dart';

/// 1. Tạo Mock Repository bằng Mocktail (giả lập ExerciseRepository thật,
/// không cần gọi API hay mở SQLite).
class MockExerciseRepository extends Mock implements ExerciseRepository {}

void main() {
  late MockExerciseRepository mockRepository;

  // Dữ liệu giả (Fake/Fixture data) dùng chung cho các test case
  final sampleCategories = [
    WorkoutCategoryModel(id: 'cat-1', code: 'STRENGTH', name: 'Tăng sức mạnh'),
    WorkoutCategoryModel(id: 'cat-2', code: 'CARDIO', name: 'Đốt mỡ Cardio'),
  ];

  // setUp chạy trước MỖI test case để đảm bảo mock luôn sạch sẽ
  setUp(() {
    mockRepository = MockExerciseRepository();
  });

  group('WorkoutCategoryCubit', () {
    test('trạng thái khởi tạo phải là WorkoutCategoryInitial', () {
      final cubit = WorkoutCategoryCubit(mockRepository);
      expect(cubit.state, equals(WorkoutCategoryInitial()));
      cubit.close();
    });

    blocTest<WorkoutCategoryCubit, WorkoutCategoryState>(
      'emit [Loading, Loaded] khi fetchCategories thành công',
      setUp: () {
        // Giả lập: khi gọi getWorkoutCategories() -> trả về sampleCategories
        when(() => mockRepository.getWorkoutCategories())
            .thenAnswer((_) async => sampleCategories);
      },
      build: () => WorkoutCategoryCubit(mockRepository),
      act: (cubit) => cubit.fetchCategories(),
      expect: () => [
        WorkoutCategoryLoading(),
        WorkoutCategoryLoaded(sampleCategories),
      ],
      verify: (_) {
        // Kiểm tra hàm của repository được gọi đúng 1 lần
        verify(() => mockRepository.getWorkoutCategories()).called(1);
      },
    );

    blocTest<WorkoutCategoryCubit, WorkoutCategoryState>(
      'emit [Loading, Error] khi fetchCategories gặp lỗi',
      setUp: () {
        // Giả lập: repository ném ra Exception
        when(() => mockRepository.getWorkoutCategories())
            .thenThrow(Exception('Lỗi kết nối server'));
      },
      build: () => WorkoutCategoryCubit(mockRepository),
      act: (cubit) => cubit.fetchCategories(),
      expect: () => [
        WorkoutCategoryLoading(),
        const WorkoutCategoryError('Exception: Lỗi kết nối server'),
      ],
    );

    blocTest<WorkoutCategoryCubit, WorkoutCategoryState>(
      'không gọi lại API nếu đã Loaded và forceRefresh = false',
      build: () => WorkoutCategoryCubit(mockRepository),
      // seed: đặt sẵn trạng thái ban đầu trước khi chạy act
      seed: () => WorkoutCategoryLoaded(sampleCategories),
      act: (cubit) => cubit.fetchCategories(forceRefresh: false),
      expect: () => <WorkoutCategoryState>[],
      verify: (_) {
        // Đảm bảo không hề gọi xuống repository
        verifyNever(() => mockRepository.getWorkoutCategories());
      },
    );

    blocTest<WorkoutCategoryCubit, WorkoutCategoryState>(
      'emit [Initial] khi gọi clear()',
      build: () => WorkoutCategoryCubit(mockRepository),
      seed: () => WorkoutCategoryLoaded(sampleCategories),
      act: (cubit) => cubit.clear(),
      expect: () => [WorkoutCategoryInitial()],
    );
  });
}
