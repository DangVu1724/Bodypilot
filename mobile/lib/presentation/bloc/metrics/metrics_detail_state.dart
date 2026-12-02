import 'package:core_shared/models/daily_eating_model.dart';
import 'package:core_shared/models/daily_workout_model.dart';
import 'package:equatable/equatable.dart';

class MetricsDetailState extends Equatable {
  final bool isWeekly;
  final bool isLoading;
  final String? errorMessage;
  final List<DailyEatingModel> eatings;
  final List<DailyWorkoutModel> workouts;

  const MetricsDetailState({
    this.isWeekly = true,
    this.isLoading = true,
    this.errorMessage,
    this.eatings = const [],
    this.workouts = const [],
  });

  MetricsDetailState copyWith({
    bool? isWeekly,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
    List<DailyEatingModel>? eatings,
    List<DailyWorkoutModel>? workouts,
  }) {
    return MetricsDetailState(
      isWeekly: isWeekly ?? this.isWeekly,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      eatings: eatings ?? this.eatings,
      workouts: workouts ?? this.workouts,
    );
  }

  @override
  List<Object?> get props => [isWeekly, isLoading, errorMessage, eatings, workouts];
}
