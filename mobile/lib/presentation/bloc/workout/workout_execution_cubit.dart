import 'dart:async';

import 'package:core_shared/models/workout_session_model.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mobile/core/utils/calorie_calculator.dart';

import 'workout_execution_state.dart';

class WorkoutExecutionCubit extends Cubit<WorkoutExecutionState> {
  Timer? _workoutTimer;
  Timer? _restTimer;

  WorkoutExecutionCubit({double userWeightKg = 65.0})
      : super(WorkoutExecutionState(userWeightKg: userWeightKg));

  void startWorkoutTimer() {
    _workoutTimer?.cancel();
    _workoutTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!state.isPaused && !state.isResting && !isClosed) {
        emit(state.copyWith(workoutSecondsElapsed: state.workoutSecondsElapsed + 1));
      }
    });
  }

  void togglePause() {
    emit(state.copyWith(isPaused: !state.isPaused));
  }

  void startRestTimer({int durationSeconds = 60}) {
    _restTimer?.cancel();
    emit(state.copyWith(isResting: true, restSecondsLeft: durationSeconds));

    _restTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (isClosed) return;
      if (state.restSecondsLeft > 1) {
        emit(state.copyWith(restSecondsLeft: state.restSecondsLeft - 1));
      } else {
        stopRestTimer();
      }
    });
  }

  void stopRestTimer() {
    _restTimer?.cancel();
    if (!isClosed) {
      emit(state.copyWith(isResting: false));
    }
  }

  void addRestTime(int seconds) {
    emit(state.copyWith(restSecondsLeft: state.restSecondsLeft + seconds));
  }

  void toggleSetCompletion(int exerciseIdx, int setIdx) {
    final updatedMap = <int, Set<int>>{
      for (final entry in state.completedSetsMap.entries) entry.key: Set<int>.from(entry.value),
    };
    final setSet = updatedMap.putIfAbsent(exerciseIdx, () => <int>{});
    final bool wasCompleted = setSet.contains(setIdx);
    if (wasCompleted) {
      setSet.remove(setIdx);
    } else {
      setSet.add(setIdx);
    }
    emit(state.copyWith(completedSetsMap: updatedMap));

    if (!wasCompleted) {
      startRestTimer(durationSeconds: 60);
    }
  }

  void selectExercise(int index) {
    emit(state.copyWith(currentExerciseIndex: index));
  }

  double calculateTotalCaloriesBurned(WorkoutSessionModel session) {
    double totalCalories = 0.0;
    final exercises = session.exercises ?? [];
    if (exercises.isEmpty) return 0.0;

    final totalMins = state.workoutSecondsElapsed / 60.0;
    final minsPerExercise = totalMins / exercises.length;

    for (final exItem in exercises) {
      final met = exItem.exercise.metValue ?? 5.0;
      totalCalories += CalorieCalculator.calculateCaloriesBurned(
        metValue: met,
        weightKg: state.userWeightKg,
        durationMinutes: minsPerExercise,
      );
    }
    return totalCalories;
  }

  int getCompletedSetsCount() {
    int count = 0;
    for (final setSet in state.completedSetsMap.values) {
      count += setSet.length;
    }
    return count;
  }

  int getTotalSetsCount(WorkoutSessionModel session) {
    int count = 0;
    final exercises = session.exercises ?? [];
    for (final exItem in exercises) {
      count += exItem.sets ?? 4;
    }
    return count;
  }

  void stopAllTimers() {
    _workoutTimer?.cancel();
    _restTimer?.cancel();
  }

  @override
  Future<void> close() {
    stopAllTimers();
    return super.close();
  }
}
