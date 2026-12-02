import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:core_shared/models/exercise_model.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'exercise_timer_state.dart';

class ExerciseTimerParams {
  final ExerciseModel exercise;
  final int? sets;
  final int? reps;
  final int? restSeconds;

  const ExerciseTimerParams({
    required this.exercise,
    this.sets,
    this.reps,
    this.restSeconds,
  });
}

class ExerciseTimerCubit extends Cubit<ExerciseTimerState> {
  final AudioPlayer _audioPlayer = AudioPlayer();
  Timer? _timer;
  bool _hasStartedMusic = false;

  ExerciseTimerCubit(ExerciseTimerParams params) : super(_buildInitialState(params)) {
    _audioPlayer.setReleaseMode(ReleaseMode.loop);
    _audioPlayer.setVolume(1.0);
  }

  static ExerciseTimerState _buildInitialState(ExerciseTimerParams params) {
    final totalSets = params.sets ?? 3;
    final reps = params.reps ?? 20;
    final restDurationSeconds = params.restSeconds ?? 60;
    final totalExerciseSeconds = _calculateTotalSeconds(params.exercise);
    final workDurationPerSet = totalSets > 0 ? (totalExerciseSeconds / totalSets).round().clamp(10, 3600) : 60;

    return ExerciseTimerState(
      totalSets: totalSets,
      reps: reps,
      restDurationSeconds: restDurationSeconds,
      workDurationPerSet: workDurationPerSet,
      timeLeft: workDurationPerSet,
      currentPhaseTotalSeconds: workDurationPerSet,
    );
  }

  static int _calculateTotalSeconds(ExerciseModel exercise) {
    final duration = exercise.defaultDuration ?? 10;
    final unit = exercise.durationUnit?.toLowerCase() ?? 'min';

    if (unit == 'sec' || unit == 'seconds') {
      return duration;
    } else if (unit == 'hour' || unit == 'hours') {
      return duration * 3600;
    }
    return duration * 60;
  }

  void start() {
    resumeWorkout();
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!state.isPaused && !isClosed) {
        if (state.timeLeft > 1) {
          emit(state.copyWith(timeLeft: state.timeLeft - 1, lastEvent: ExerciseTimerEventType.none));
        } else {
          _handlePhaseCompletion();
        }
      }
    });
  }

  Future<void> resumeWorkout() async {
    if (!isClosed) {
      emit(state.copyWith(isPaused: false, lastEvent: ExerciseTimerEventType.none));
    }
    try {
      if (!_hasStartedMusic) {
        _hasStartedMusic = true;
        await _audioPlayer.play(UrlSource('https://cdn.pixabay.com/download/audio/2022/05/27/audio_1808fbf07a.mp3'));
      } else {
        await _audioPlayer.resume();
      }
    } catch (e) {
      debugPrint('[ExerciseTimerCubit Audio Error]: $e');
    }
  }

  Future<void> pauseWorkout() async {
    if (!isClosed) {
      emit(state.copyWith(isPaused: true, lastEvent: ExerciseTimerEventType.none));
    }
    try {
      await _audioPlayer.pause();
    } catch (e) {
      debugPrint('[ExerciseTimerCubit Pause Error]: $e');
    }
  }

  void togglePause() {
    if (state.isPaused) {
      resumeWorkout();
    } else {
      pauseWorkout();
    }
  }

  void _handlePhaseCompletion() {
    if (!state.isRestPhase) {
      if (state.currentSetIndex < state.totalSets - 1) {
        emit(state.copyWith(
          isRestPhase: true,
          timeLeft: state.restDurationSeconds,
          currentPhaseTotalSeconds: state.restDurationSeconds,
          lastEvent: ExerciseTimerEventType.enteredRest,
        ));
      } else {
        stopAll();
        emit(state.copyWith(timeLeft: 0, lastEvent: ExerciseTimerEventType.completed));
      }
    } else {
      emit(state.copyWith(
        isRestPhase: false,
        currentSetIndex: state.currentSetIndex + 1,
        timeLeft: state.workDurationPerSet,
        currentPhaseTotalSeconds: state.workDurationPerSet,
        lastEvent: ExerciseTimerEventType.startedNextSet,
      ));
    }
  }

  void stopAll() {
    _timer?.cancel();
    _audioPlayer.stop();
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    _audioPlayer.dispose();
    return super.close();
  }
}
