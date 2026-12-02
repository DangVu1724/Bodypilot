import 'package:bloc_test/bloc_test.dart';
import 'package:core_shared/models/exercise_model.dart';
import 'package:core_shared/models/paginated_response.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/data/repositories/exercise_repository.dart';
import 'package:mobile/presentation/bloc/workout/exercise_cubit.dart';
import 'package:mobile/presentation/bloc/workout/exercise_state.dart';
import 'package:mocktail/mocktail.dart';

class MockExerciseRepository extends Mock implements ExerciseRepository {}

void main() {
  late MockExerciseRepository mockRepository;

  final sampleExercisesPage0 = [
    ExerciseModel(id: 'ex-1', code: 'PUSH_UP', name: 'Hít đất'),
    ExerciseModel(id: 'ex-2', code: 'SQUAT', name: 'Squat cơ bản'),
  ];

  final sampleExercisesPage1 = [
    ExerciseModel(id: 'ex-3', code: 'PLANK', name: 'Plank'),
  ];

  setUp(() {
    mockRepository = MockExerciseRepository();
  });

  group('ExerciseCubit', () {
    blocTest<ExerciseCubit, ExerciseState>(
      'fetchStrengthExercises thành công -> emit [Loading, Loaded]',
      setUp: () {
        when(() => mockRepository.searchExercises(size: 10)).thenAnswer(
          (_) async => PaginatedResponse<ExerciseModel>(
            content: sampleExercisesPage0,
            pageNumber: 0,
            pageSize: 10,
            totalElements: 2,
            totalPages: 1,
            last: true,
          ),
        );
      },
      build: () => ExerciseCubit(mockRepository),
      act: (cubit) => cubit.fetchStrengthExercises(),
      expect: () => [
        ExerciseLoading(),
        ExerciseLoaded(
          exercises: sampleExercisesPage0,
          totalElements: 2,
          hasMore: false,
        ),
      ],
      verify: (_) {
        verify(() => mockRepository.searchExercises(size: 10)).called(1);
      },
    );

    blocTest<ExerciseCubit, ExerciseState>(
      'fetchStrengthExercises lỗi mạng -> emit thông báo mất kết nối',
      setUp: () {
        when(() => mockRepository.searchExercises(size: 10))
            .thenThrow(Exception('SocketException: Failed host lookup'));
      },
      build: () => ExerciseCubit(mockRepository),
      act: (cubit) => cubit.fetchStrengthExercises(),
      expect: () => [
        ExerciseLoading(),
        const ExerciseError('Không có kết nối mạng. Vui lòng kiểm tra lại Wifi/4G.'),
      ],
    );

    blocTest<ExerciseCubit, ExerciseState>(
      'fetchStrengthExercises lỗi hệ thống -> emit thông báo lỗi chung',
      setUp: () {
        when(() => mockRepository.searchExercises(size: 10))
            .thenThrow(Exception('Internal Server Error 500'));
      },
      build: () => ExerciseCubit(mockRepository),
      act: (cubit) => cubit.fetchStrengthExercises(),
      expect: () => [
        ExerciseLoading(),
        const ExerciseError('Không thể tải danh sách bài tập. Vui lòng thử lại sau.'),
      ],
    );

    blocTest<ExerciseCubit, ExerciseState>(
      'fetchExercisesByCategory truyền đúng tham số và emit [Loading, Loaded]',
      setUp: () {
        when(
          () => mockRepository.searchExercises(
            categoryId: 'cat-1',
            page: 0,
            size: 20,
            forceRefresh: false,
          ),
        ).thenAnswer(
          (_) async => PaginatedResponse<ExerciseModel>(
            content: sampleExercisesPage0,
            pageNumber: 0,
            pageSize: 20,
            totalElements: 2,
            totalPages: 1,
            last: true,
          ),
        );
      },
      build: () => ExerciseCubit(mockRepository),
      act: (cubit) => cubit.fetchExercisesByCategory('cat-1'),
      expect: () => [
        ExerciseLoading(),
        ExerciseLoaded(
          exercises: sampleExercisesPage0,
          totalElements: 2,
          hasMore: false,
          currentPage: 0,
        ),
      ],
    );

    blocTest<ExerciseCubit, ExerciseState>(
      'loadMoreExercises tải trang tiếp theo và nối thêm vào danh sách cũ',
      setUp: () {
        when(
          () => mockRepository.searchExercises(
            categoryId: 'cat-1',
            page: 1,
            size: 20,
          ),
        ).thenAnswer(
          (_) async => PaginatedResponse<ExerciseModel>(
            content: sampleExercisesPage1,
            pageNumber: 1,
            pageSize: 20,
            totalElements: 3,
            totalPages: 2,
            last: true,
          ),
        );
      },
      build: () => ExerciseCubit(mockRepository),
      seed: () => ExerciseLoaded(
        exercises: sampleExercisesPage0,
        totalElements: 3,
        hasMore: true,
        currentPage: 0,
      ),
      act: (cubit) => cubit.loadMoreExercises('cat-1'),
      expect: () => [
        // 1. Bật cờ isLoadingMore = true
        ExerciseLoaded(
          exercises: sampleExercisesPage0,
          totalElements: 3,
          hasMore: true,
          isLoadingMore: true,
          currentPage: 0,
        ),
        // 2. Gộp bài tập cũ + mới, tắt isLoadingMore, tăng currentPage lên 1
        ExerciseLoaded(
          exercises: [...sampleExercisesPage0, ...sampleExercisesPage1],
          totalElements: 3,
          hasMore: false,
          isLoadingMore: false,
          currentPage: 1,
        ),
      ],
    );
  });
}
