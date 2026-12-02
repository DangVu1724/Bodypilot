import 'package:core_shared/models/daily_eating_model.dart';
import 'package:core_shared/models/daily_workout_model.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mobile/data/repositories/nutrition_diary_repository.dart';
import 'package:mobile/data/repositories/workout_diary_repository.dart';

import 'metrics_detail_state.dart';

enum MetricsDataSource { workoutsOnly, eatingsOnly, both }

class MetricsDetailCubit extends Cubit<MetricsDetailState> {
  final MetricsDataSource _source;
  final NutritionDiaryRepository _nutritionRepo;
  final WorkoutDiaryRepository _workoutRepo;

  MetricsDetailCubit({
    required MetricsDataSource source,
    NutritionDiaryRepository? nutritionRepo,
    WorkoutDiaryRepository? workoutRepo,
  })  : _source = source,
        _nutritionRepo = nutritionRepo ?? nutritionDiaryRepository,
        _workoutRepo = workoutRepo ?? workoutDiaryRepository,
        super(const MetricsDetailState());

  Future<void> setWeekly(bool isWeekly) async {
    if (state.isWeekly == isWeekly) return;
    emit(state.copyWith(isWeekly: isWeekly));
    await fetchData();
  }

  Future<void> fetchData() async {
    if (!isClosed) {
      emit(state.copyWith(isLoading: true, clearError: true));
    }

    final now = DateTime.now();
    final daysToFetch = state.isWeekly ? 7 : 30;
    final startDate = now.subtract(Duration(days: daysToFetch - 1));

    try {
      switch (_source) {
        case MetricsDataSource.workoutsOnly:
          final workouts = await _workoutRepo.getDailyWorkoutRange(startDate, now);
          if (!isClosed) {
            emit(state.copyWith(workouts: workouts, isLoading: false));
          }
          break;
        case MetricsDataSource.eatingsOnly:
          final eatings = await _nutritionRepo.getDailyEatingRange(startDate, now);
          if (!isClosed) {
            emit(state.copyWith(eatings: eatings, isLoading: false));
          }
          break;
        case MetricsDataSource.both:
          final results = await Future.wait([
            _nutritionRepo.getDailyEatingRange(startDate, now),
            _workoutRepo.getDailyWorkoutRange(startDate, now),
          ]);
          if (!isClosed) {
            emit(state.copyWith(
              eatings: results[0] as List<DailyEatingModel>,
              workouts: results[1] as List<DailyWorkoutModel>,
              isLoading: false,
            ));
          }
          break;
      }
    } catch (e) {
      if (!isClosed) {
        emit(state.copyWith(
          isLoading: false,
          errorMessage: 'Không thể tải dữ liệu: $e',
        ));
      }
    }
  }
}
