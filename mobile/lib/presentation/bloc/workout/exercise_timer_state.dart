import 'package:equatable/equatable.dart';

enum ExerciseTimerEventType { none, enteredRest, startedNextSet, completed }

class ExerciseTimerState extends Equatable {
  final int totalSets;
  final int reps;
  final int restDurationSeconds;
  final int workDurationPerSet;
  final int currentSetIndex;
  final bool isRestPhase;
  final int timeLeft;
  final int currentPhaseTotalSeconds;
  final bool isPaused;
  final ExerciseTimerEventType lastEvent;

  const ExerciseTimerState({
    required this.totalSets,
    required this.reps,
    required this.restDurationSeconds,
    required this.workDurationPerSet,
    this.currentSetIndex = 0,
    this.isRestPhase = false,
    required this.timeLeft,
    required this.currentPhaseTotalSeconds,
    this.isPaused = false,
    this.lastEvent = ExerciseTimerEventType.none,
  });

  ExerciseTimerState copyWith({
    int? currentSetIndex,
    bool? isRestPhase,
    int? timeLeft,
    int? currentPhaseTotalSeconds,
    bool? isPaused,
    ExerciseTimerEventType? lastEvent,
  }) {
    return ExerciseTimerState(
      totalSets: totalSets,
      reps: reps,
      restDurationSeconds: restDurationSeconds,
      workDurationPerSet: workDurationPerSet,
      currentSetIndex: currentSetIndex ?? this.currentSetIndex,
      isRestPhase: isRestPhase ?? this.isRestPhase,
      timeLeft: timeLeft ?? this.timeLeft,
      currentPhaseTotalSeconds: currentPhaseTotalSeconds ?? this.currentPhaseTotalSeconds,
      isPaused: isPaused ?? this.isPaused,
      lastEvent: lastEvent ?? this.lastEvent,
    );
  }

  @override
  List<Object?> get props => [
        totalSets,
        reps,
        restDurationSeconds,
        workDurationPerSet,
        currentSetIndex,
        isRestPhase,
        timeLeft,
        currentPhaseTotalSeconds,
        isPaused,
        lastEvent,
      ];
}
