import 'package:equatable/equatable.dart';

class WorkoutExecutionState extends Equatable {
  final int workoutSecondsElapsed;
  final bool isPaused;
  final int currentExerciseIndex;
  final Map<int, Set<int>> completedSetsMap;
  final bool isResting;
  final int restSecondsLeft;
  final double userWeightKg;

  const WorkoutExecutionState({
    this.workoutSecondsElapsed = 0,
    this.isPaused = false,
    this.currentExerciseIndex = 0,
    this.completedSetsMap = const {},
    this.isResting = false,
    this.restSecondsLeft = 60,
    this.userWeightKg = 65.0,
  });

  WorkoutExecutionState copyWith({
    int? workoutSecondsElapsed,
    bool? isPaused,
    int? currentExerciseIndex,
    Map<int, Set<int>>? completedSetsMap,
    bool? isResting,
    int? restSecondsLeft,
    double? userWeightKg,
  }) {
    return WorkoutExecutionState(
      workoutSecondsElapsed: workoutSecondsElapsed ?? this.workoutSecondsElapsed,
      isPaused: isPaused ?? this.isPaused,
      currentExerciseIndex: currentExerciseIndex ?? this.currentExerciseIndex,
      completedSetsMap: completedSetsMap ?? this.completedSetsMap,
      isResting: isResting ?? this.isResting,
      restSecondsLeft: restSecondsLeft ?? this.restSecondsLeft,
      userWeightKg: userWeightKg ?? this.userWeightKg,
    );
  }

  @override
  List<Object?> get props => [
        workoutSecondsElapsed,
        isPaused,
        currentExerciseIndex,
        completedSetsMap,
        isResting,
        restSecondsLeft,
        userWeightKg,
      ];
}
