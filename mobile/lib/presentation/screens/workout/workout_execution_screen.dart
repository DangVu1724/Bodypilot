import 'package:core_shared/models/workout_session_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mobile/core/di/injection_container.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/presentation/bloc/workout/workout_execution_cubit.dart';
import 'package:mobile/presentation/bloc/workout/workout_execution_state.dart';
import 'workout_summary_screen.dart';

class WorkoutExecutionScreen extends StatelessWidget {
  final WorkoutSessionModel session;

  const WorkoutExecutionScreen({
    super.key,
    required this.session,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<WorkoutExecutionCubit>()..startWorkoutTimer(),
      child: _WorkoutExecutionView(session: session),
    );
  }
}

class _WorkoutExecutionView extends StatelessWidget {
  final WorkoutSessionModel session;

  const _WorkoutExecutionView({required this.session});

  void _finishWorkout(BuildContext context) {
    final cubit = context.read<WorkoutExecutionCubit>();
    cubit.stopAllTimers();

    final totalCalories = cubit.calculateTotalCaloriesBurned(session);
    final completedSets = cubit.getCompletedSetsCount();
    final totalSets = cubit.getTotalSetsCount(session);

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (context) => WorkoutSummaryScreen(
          session: session,
          totalDurationSeconds: cubit.state.workoutSecondsElapsed,
          totalCaloriesBurned: totalCalories,
          completedSetsCount: completedSets,
          totalSetsCount: totalSets,
        ),
      ),
    );
  }

  String _formatTimer(int seconds) {
    final mins = (seconds ~/ 60).toString().padLeft(2, '0');
    final secs = (seconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) {
    final exercises = session.exercises ?? [];

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: Stack(
        children: [
          SafeArea(
            child: Column(
              children: [
                // Top Navigation Bar & Active Workout Timer (chỉ rebuild timer mỗi giây)
                _buildTopAppBar(context, exercises.length),

                // Main Workout Content (chỉ rebuild khi đổi bài hoặc tick set, KHÔNG rebuild mỗi giây)
                Expanded(
                  child: BlocBuilder<WorkoutExecutionCubit, WorkoutExecutionState>(
                    buildWhen: (prev, curr) =>
                        prev.currentExerciseIndex != curr.currentExerciseIndex ||
                        prev.completedSetsMap != curr.completedSetsMap,
                    builder: (context, state) {
                      final currentEx = exercises.isNotEmpty && state.currentExerciseIndex < exercises.length
                          ? exercises[state.currentExerciseIndex]
                          : null;
                      final totalSets = currentEx?.sets ?? 4;
                      final completedSetsForEx = state.completedSetsMap[state.currentExerciseIndex] ?? {};

                      if (currentEx == null) {
                        return const Center(child: Text('Không tìm thấy bài tập', style: TextStyle(color: Colors.white)));
                      }
                      return SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                        physics: const BouncingScrollPhysics(),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Exercise Thumbnail Card
                            _buildExerciseHeaderCard(currentEx, state.currentExerciseIndex),

                            const SizedBox(height: 20),

                            // Set Completion Tracker
                            _buildSetTrackerSection(
                              context,
                              state.currentExerciseIndex,
                              totalSets,
                              completedSetsForEx,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),

                // Bottom Navigation & Finish Bar
                BlocSelector<WorkoutExecutionCubit, WorkoutExecutionState, int>(
                  selector: (state) => state.currentExerciseIndex,
                  builder: (context, currentExerciseIndex) =>
                      _buildBottomActionBar(context, exercises.length, currentExerciseIndex),
                ),
              ],
            ),
          ),

          // Rest Timer Overlay (If active)
          BlocSelector<WorkoutExecutionCubit, WorkoutExecutionState, bool>(
            selector: (state) => state.isResting,
            builder: (context, isResting) => isResting ? _buildRestTimerOverlay(context) : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  Widget _buildTopAppBar(BuildContext context, int totalExercises) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Close / Exit Workout Button
          GestureDetector(
            onTap: () => _showExitConfirmation(context),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.close_rounded, color: Colors.white, size: 22),
            ),
          ),

          // Active Workout Timer Pill (chỉ rebuild khi giây hoặc trạng thái pause thay đổi)
          BlocBuilder<WorkoutExecutionCubit, WorkoutExecutionState>(
            buildWhen: (prev, curr) =>
                prev.workoutSecondsElapsed != curr.workoutSecondsElapsed || prev.isPaused != curr.isPaused,
            builder: (context, state) {
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E293B),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
                ),
                child: Row(
                  children: [
                    Icon(
                      state.isPaused ? Icons.pause_circle_filled_rounded : Icons.timer_outlined,
                      color: state.isPaused ? const Color(0xFFF59E0B) : const Color(0xFF38BDF8),
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _formatTimer(state.workoutSecondsElapsed),
                      style: GoogleFonts.plusJakartaSans(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),

          // Pause / Resume Toggle
          BlocSelector<WorkoutExecutionCubit, WorkoutExecutionState, bool>(
            selector: (state) => state.isPaused,
            builder: (context, isPaused) {
              return GestureDetector(
                onTap: () => context.read<WorkoutExecutionCubit>().togglePause(),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: isPaused
                        ? const Color(0xFF10B981).withValues(alpha: 0.2)
                        : Colors.white.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                    color: isPaused ? const Color(0xFF10B981) : Colors.white,
                    size: 22,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildExerciseHeaderCard(dynamic currentEx, int currentExerciseIndex) {
    final String name = currentEx.exercise.name;
    final String thumbUrl = currentEx.exercise.displayImageUrl;
    final double met = currentEx.exercise.metValue ?? 5.0;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Image / Video Container
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            child: SizedBox(
              height: 200,
              width: double.infinity,
              child: Image.network(
                thumbUrl,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(
                  color: const Color(0xFF64748B),
                  child: const Icon(Icons.fitness_center_rounded, color: Colors.white, size: 48),
                ),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppTheme.primary.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'Bài tập ${currentExerciseIndex + 1}/${session.exercises?.length ?? 1}',
                        style: GoogleFonts.plusJakartaSans(
                          color: AppTheme.primary,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        const Icon(Icons.local_fire_department_rounded, color: Color(0xFFF97316), size: 16),
                        const SizedBox(width: 4),
                        Text(
                          '$met METs',
                          style: GoogleFonts.plusJakartaSans(
                            color: Colors.white.withValues(alpha: 0.7),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  name,
                  style: GoogleFonts.plusJakartaSans(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSetTrackerSection(
    BuildContext context,
    int currentExerciseIndex,
    int totalSets,
    Set<int> completedSetsForEx,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Danh sách Hiệp (Sets)',
          style: GoogleFonts.plusJakartaSans(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: totalSets,
          itemBuilder: (context, setIndex) {
            final isCompleted = completedSetsForEx.contains(setIndex);

            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              decoration: BoxDecoration(
                color: isCompleted
                    ? const Color(0xFF10B981).withValues(alpha: 0.15)
                    : const Color(0xFF1E293B),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isCompleted
                      ? const Color(0xFF10B981).withValues(alpha: 0.5)
                      : Colors.white.withValues(alpha: 0.08),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: isCompleted
                          ? const Color(0xFF10B981)
                          : Colors.white.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        '${setIndex + 1}',
                        style: GoogleFonts.plusJakartaSans(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Hiệp ${setIndex + 1}',
                          style: GoogleFonts.plusJakartaSans(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '10 Reps • Mục tiêu chính xác',
                          style: GoogleFonts.plusJakartaSans(
                            color: Colors.white.withValues(alpha: 0.5),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: () => context.read<WorkoutExecutionCubit>().toggleSetCompletion(currentExerciseIndex, setIndex),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: isCompleted
                            ? const Color(0xFF10B981)
                            : Colors.white.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        isCompleted ? Icons.check_rounded : Icons.add_rounded,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildBottomActionBar(BuildContext context, int totalExercises, int currentExerciseIndex) {
    final isLastExercise = currentExerciseIndex >= totalExercises - 1;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: Row(
        children: [
          if (currentExerciseIndex > 0)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: IconButton(
                onPressed: () => context.read<WorkoutExecutionCubit>().selectExercise(currentExerciseIndex - 1),
                icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
              ),
            ),
          Expanded(
            child: ElevatedButton(
              onPressed: () {
                if (isLastExercise) {
                  _finishWorkout(context);
                } else {
                  context.read<WorkoutExecutionCubit>().selectExercise(currentExerciseIndex + 1);
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: isLastExercise ? const Color(0xFF10B981) : AppTheme.primary,
                minimumSize: const Size(double.infinity, 54),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    isLastExercise ? 'Hoàn Thành Buổi Tập 🏆' : 'Bài Tiếp Theo ➔',
                    style: GoogleFonts.plusJakartaSans(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRestTimerOverlay(BuildContext context) {
    final cubit = context.read<WorkoutExecutionCubit>();
    return Container(
      color: Colors.black.withValues(alpha: 0.85),
      width: double.infinity,
      height: double.infinity,
      child: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Spacer(),
            Text(
              'THỜI GIAN NGHỈ GIỮA SET 🧘',
              style: GoogleFonts.plusJakartaSans(
                color: Colors.white.withValues(alpha: 0.7),
                fontSize: 16,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 30),
            BlocSelector<WorkoutExecutionCubit, WorkoutExecutionState, int>(
              selector: (state) => state.restSecondsLeft,
              builder: (context, restSecondsLeft) {
                return Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 180,
                      height: 180,
                      child: CircularProgressIndicator(
                        value: restSecondsLeft / 60.0,
                        strokeWidth: 10,
                        backgroundColor: Colors.white10,
                        valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF38BDF8)),
                      ),
                    ),
                    Text(
                      _formatTimer(restSecondsLeft),
                      style: GoogleFonts.plusJakartaSans(
                        color: Colors.white,
                        fontSize: 42,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 40),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                OutlinedButton(
                  onPressed: () => cubit.addRestTime(10),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.white38),
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: Text(
                    '+10 giây',
                    style: GoogleFonts.plusJakartaSans(color: Colors.white, fontSize: 15),
                  ),
                ),
                const SizedBox(width: 16),
                ElevatedButton(
                  onPressed: cubit.stopRestTimer,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFF97316),
                    padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: Text(
                    'Bỏ qua (Skip)',
                    style: GoogleFonts.plusJakartaSans(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const Spacer(),
          ],
        ),
      ),
    );
  }

  void _showExitConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E293B),
        title: Text(
          'Thoát buổi tập?',
          style: GoogleFonts.plusJakartaSans(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        content: Text(
          'Tiến trình tập luyện hiện tại chưa được hoàn tất. Bạn có chắc muốn thoát không?',
          style: GoogleFonts.plusJakartaSans(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tiếp tục tập', style: TextStyle(color: Colors.white60)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            child: const Text('Thoát', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
