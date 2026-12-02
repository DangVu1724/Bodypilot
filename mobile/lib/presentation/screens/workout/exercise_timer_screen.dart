import 'package:core_shared/models/exercise_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mobile/core/di/injection_container.dart';
import 'package:mobile/presentation/bloc/workout/exercise_timer_cubit.dart';
import 'package:mobile/presentation/bloc/workout/exercise_timer_state.dart';
import 'package:mobile/presentation/bloc/workout/workout_diary_cubit.dart';

import '../../../../core/theme/app_theme.dart';

class ExerciseTimerScreen extends StatelessWidget {
  final ExerciseModel exercise;
  final String? dailyWorkoutItemId;
  final DateTime? selectedDate;
  final int? sets;
  final int? reps;
  final int? restSeconds;

  const ExerciseTimerScreen({
    super.key,
    required this.exercise,
    this.dailyWorkoutItemId,
    this.selectedDate,
    this.sets,
    this.reps,
    this.restSeconds,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<ExerciseTimerCubit>(
        param1: ExerciseTimerParams(exercise: exercise, sets: sets, reps: reps, restSeconds: restSeconds),
      )..start(),
      child: _ExerciseTimerView(exercise: exercise, dailyWorkoutItemId: dailyWorkoutItemId, selectedDate: selectedDate),
    );
  }
}

class _ExerciseTimerView extends StatelessWidget {
  final ExerciseModel exercise;
  final String? dailyWorkoutItemId;
  final DateTime? selectedDate;

  const _ExerciseTimerView({required this.exercise, this.dailyWorkoutItemId, this.selectedDate});

  String _formatTimer(int totalSeconds) {
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  void _handleCompleted(BuildContext context) {
    if (dailyWorkoutItemId != null && selectedDate != null) {
      context.read<WorkoutDiaryCubit>().toggleExerciseStatus(dailyWorkoutItemId!, true, selectedDate!);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Hoàn thành xuất sắc ${exercise.name}! 🎉'), backgroundColor: Colors.green),
      );
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<ExerciseTimerCubit, ExerciseTimerState>(
      listenWhen: (prev, curr) => prev.lastEvent != curr.lastEvent && curr.lastEvent != ExerciseTimerEventType.none,
      listener: (context, state) {
        switch (state.lastEvent) {
          case ExerciseTimerEventType.enteredRest:
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Hoàn thành Hiệp ${state.currentSetIndex + 1}! Bắt đầu nghỉ (${state.restDurationSeconds}s)',
                ),
                backgroundColor: Colors.blue,
                duration: const Duration(seconds: 2),
              ),
            );
            break;
          case ExerciseTimerEventType.startedNextSet:
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Bắt đầu Hiệp ${state.currentSetIndex + 1} / ${state.totalSets}!'),
                backgroundColor: AppTheme.primary,
                duration: const Duration(seconds: 2),
              ),
            );
            break;
          case ExerciseTimerEventType.completed:
            _handleCompleted(context);
            break;
          case ExerciseTimerEventType.none:
            break;
        }
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          fit: StackFit.expand,
          children: [
            // Background Image (chỉ đổi màu tint khi chuyển pha Work/Rest, KHÔNG rebuild mỗi giây)
            BlocSelector<ExerciseTimerCubit, ExerciseTimerState, bool>(
              selector: (state) => state.isRestPhase,
              builder: (context, isRestPhase) {
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    ColorFiltered(
                      colorFilter: ColorFilter.mode(
                        isRestPhase
                            ? Colors.blue.shade900.withValues(alpha: 0.5)
                            : Colors.black.withValues(alpha: 0.45),
                        BlendMode.darken,
                      ),
                      child: Image.network(exercise.displayImageUrl, fit: BoxFit.cover),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: isRestPhase
                              ? [
                                  Colors.blue.shade900.withValues(alpha: 0.5),
                                  Colors.transparent,
                                  Colors.black.withValues(alpha: 0.95),
                                ]
                              : [
                                  Colors.black.withValues(alpha: 0.4),
                                  Colors.transparent,
                                  Colors.black.withValues(alpha: 0.95),
                                ],
                          stops: const [0.0, 0.4, 1.0],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
            // Back Button
            Positioned(
              top: MediaQuery.of(context).padding.top + 10,
              left: 20,
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), shape: BoxShape.circle),
                  child: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
                ),
              ),
            ),
            // Content
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
              child: Column(
                children: [
                  const Spacer(),

                  // Work & Rest Phase Badges (chỉ rebuild khi đổi hiệp/pha)
                  BlocBuilder<ExerciseTimerCubit, ExerciseTimerState>(
                    buildWhen: (prev, curr) =>
                        prev.isRestPhase != curr.isRestPhase || prev.currentSetIndex != curr.currentSetIndex,
                    builder: (context, state) {
                      return Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                            decoration: BoxDecoration(
                              color: state.isRestPhase
                                  ? Colors.grey.withValues(alpha: 0.4)
                                  : Colors.orange.withValues(alpha: 0.9),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.fitness_center, color: Colors.white, size: 14),
                                const SizedBox(width: 6),
                                Text(
                                  'Tập Hiệp ${state.currentSetIndex + 1} / ${state.totalSets} (${state.reps} Reps)',
                                  style: AppTheme.semiboldStyle.copyWith(color: Colors.white, fontSize: 13),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                            decoration: BoxDecoration(
                              color: state.isRestPhase ? Colors.blue.shade600 : Colors.blue.withValues(alpha: 0.3),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.timer_outlined, color: Colors.white, size: 14),
                                const SizedBox(width: 6),
                                Text(
                                  'Nghỉ: ${state.restDurationSeconds}s',
                                  style: AppTheme.semiboldStyle.copyWith(color: Colors.white, fontSize: 13),
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 16),

                  // Exercise Name
                  Text(
                    exercise.name,
                    textAlign: TextAlign.center,
                    style: AppTheme.headlineStyle.copyWith(color: Colors.white, fontSize: 28, letterSpacing: -0.5),
                  ),
                  const SizedBox(height: 28),

                  // Segmented Timeline Bar & Bottom Control Bar (cập nhật theo timer)
                  BlocBuilder<ExerciseTimerCubit, ExerciseTimerState>(
                    builder: (context, state) {
                      final totalSegments = 2 * state.totalSets - 1;
                      final activeSegmentIndex = state.isRestPhase
                          ? (2 * state.currentSetIndex + 1)
                          : (2 * state.currentSetIndex);

                      return Column(
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    state.isRestPhase
                                        ? 'Nghỉ giữa hiệp (${_formatTimer(state.timeLeft)})'
                                        : 'Hiệp ${state.currentSetIndex + 1} / ${state.totalSets} (${state.reps} Reps)',
                                    style: AppTheme.semiboldStyle.copyWith(
                                      color: state.isRestPhase ? Colors.blueAccent : AppTheme.primary,
                                      fontSize: 13,
                                    ),
                                  ),
                                  Text(
                                    _formatTimer(state.timeLeft),
                                    style: AppTheme.bodyStyle.copyWith(color: Colors.white70, fontSize: 13),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),

                              // Alternating Work & Rest Timeline
                              Row(
                                children: List.generate(totalSegments, (idx) {
                                  final bool isRestSegment = (idx % 2 != 0);
                                  final bool isCompleted = idx < activeSegmentIndex;
                                  final bool isCurrent = idx == activeSegmentIndex;

                                  double segmentValue = 0.0;
                                  if (isCompleted) {
                                    segmentValue = 1.0;
                                  } else if (isCurrent) {
                                    segmentValue = state.currentPhaseTotalSeconds > 0
                                        ? (1.0 - (state.timeLeft / state.currentPhaseTotalSeconds)).clamp(0.0, 1.0)
                                        : 0.0;
                                  }

                                  final flexWidth = isRestSegment ? 1 : 3;

                                  return Expanded(
                                    flex: flexWidth,
                                    child: Container(
                                      margin: EdgeInsets.only(right: idx == totalSegments - 1 ? 0 : 4),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(4),
                                        child: LinearProgressIndicator(
                                          value: segmentValue,
                                          backgroundColor: isRestSegment
                                              ? Colors.blue.withValues(alpha: 0.12)
                                              : Colors.white12,
                                          valueColor: AlwaysStoppedAnimation<Color>(
                                            isRestSegment
                                                ? (isCurrent
                                                      ? Colors.blueAccent
                                                      : (isCompleted
                                                            ? Colors.blue.shade400.withValues(alpha: 0.7)
                                                            : Colors.white24))
                                                : (isCurrent
                                                      ? AppTheme.primary
                                                      : (isCompleted
                                                            ? AppTheme.primary.withValues(alpha: 0.75)
                                                            : Colors.white24)),
                                          ),
                                          minHeight: isRestSegment ? 6 : 9,
                                        ),
                                      ),
                                    ),
                                  );
                                }),
                              ),

                              const SizedBox(height: 6),

                              // Legend hint below progress bar
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        width: 8,
                                        height: 8,
                                        decoration: const BoxDecoration(
                                          color: AppTheme.primary,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        'Tập',
                                        style: AppTheme.bodyStyle.copyWith(color: Colors.white54, fontSize: 10),
                                      ),
                                      const SizedBox(width: 12),
                                      Container(
                                        width: 8,
                                        height: 8,
                                        decoration: const BoxDecoration(
                                          color: Colors.blueAccent,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        'Nghỉ giữa hiệp',
                                        style: AppTheme.bodyStyle.copyWith(color: Colors.white54, fontSize: 10),
                                      ),
                                    ],
                                  ),
                                  Text(
                                    'Tổng ${state.totalSets} hiệp',
                                    style: AppTheme.bodyStyle.copyWith(color: Colors.white54, fontSize: 10),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 28),

                          // Bottom Control Bar
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1A1A1A),
                              borderRadius: BorderRadius.circular(32),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.4),
                                  blurRadius: 20,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                // Circular Timer Indicator
                                Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    SizedBox(
                                      width: 64,
                                      height: 64,
                                      child: CircularProgressIndicator(
                                        value: state.currentPhaseTotalSeconds > 0
                                            ? state.timeLeft / state.currentPhaseTotalSeconds
                                            : 0,
                                        strokeWidth: 4,
                                        backgroundColor: Colors.white.withValues(alpha: 0.1),
                                        valueColor: AlwaysStoppedAnimation<Color>(
                                          state.isRestPhase ? Colors.blueAccent : AppTheme.primary,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      _formatTimer(state.timeLeft),
                                      style: AppTheme.headlineStyle.copyWith(
                                        color: Colors.white,
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(width: 16),
                                // Status Label
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        state.isRestPhase
                                            ? 'Nghỉ giữa hiệp'
                                            : (state.isPaused
                                                  ? 'Đã tạm dừng'
                                                  : 'Đang tập Hiệp ${state.currentSetIndex + 1}'),
                                        style: AppTheme.semiboldStyle.copyWith(
                                          color: state.isRestPhase ? Colors.blueAccent : Colors.white,
                                          fontSize: 15,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          Icon(
                                            state.isRestPhase ? Icons.timer : Icons.flash_on,
                                            color: state.isRestPhase ? Colors.blueAccent : AppTheme.primary,
                                            size: 14,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            state.isRestPhase
                                                ? 'Chuẩn bị Hiệp ${state.currentSetIndex + 2}'
                                                : 'Cố gắng hoàn thành',
                                            style: AppTheme.bodyStyle.copyWith(
                                              color: Colors.white.withValues(alpha: 0.6),
                                              fontSize: 12,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                // Pause / Play Button
                                GestureDetector(
                                  onTap: () => context.read<ExerciseTimerCubit>().togglePause(),
                                  child: Container(
                                    width: 52,
                                    height: 52,
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(18),
                                    ),
                                    child: Icon(
                                      state.isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                                      color: Colors.white,
                                      size: 28,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
