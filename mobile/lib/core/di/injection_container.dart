import 'package:get_it/get_it.dart';
import 'package:mobile/data/local/drift/app_database.dart';
import 'package:mobile/data/repositories/auth_repository.dart';
import 'package:mobile/data/repositories/exercise_repository.dart';
import 'package:mobile/data/repositories/food_repository.dart';
import 'package:mobile/data/repositories/notification_repository.dart';
import 'package:mobile/data/repositories/nutrition_diary_repository.dart';
import 'package:mobile/data/repositories/smart_swap_repository.dart';
import 'package:mobile/data/repositories/step_repository.dart';
import 'package:mobile/data/repositories/user_repository.dart';
import 'package:mobile/data/repositories/workout_diary_repository.dart';
import 'package:mobile/data/repositories/workout_repository.dart';
import 'package:mobile/presentation/bloc/assessment/assessment_cubit.dart';
import 'package:mobile/presentation/bloc/auth/login_cubit.dart';
import 'package:mobile/presentation/bloc/auth/signup_cubit.dart';
import 'package:mobile/presentation/bloc/chat/chatbot_cubit.dart';
import 'package:mobile/presentation/bloc/checkin/checkin_cubit.dart';
import 'package:mobile/presentation/bloc/food/food_cubit.dart';
import 'package:mobile/presentation/bloc/food_list/food_list_cubit.dart';
import 'package:mobile/presentation/bloc/meal/ai_meal_cubit.dart';
import 'package:mobile/presentation/bloc/meal/meal_cubit.dart';
import 'package:mobile/presentation/bloc/metrics/metrics_detail_cubit.dart';
import 'package:mobile/presentation/bloc/notification/notification_cubit.dart';
import 'package:mobile/presentation/bloc/onboarding/onboarding_cubit.dart';
import 'package:mobile/presentation/bloc/smart_swap/smart_swap_cubit.dart';
import 'package:mobile/presentation/bloc/splash/splash_cubit.dart';
import 'package:mobile/presentation/bloc/step/step_cubit.dart';
import 'package:mobile/presentation/bloc/user/user_cubit.dart';
import 'package:mobile/presentation/bloc/workout/ai_workout_cubit.dart';
import 'package:mobile/presentation/bloc/workout/exercise_cubit.dart';
import 'package:mobile/presentation/bloc/workout/exercise_timer_cubit.dart';
import 'package:mobile/presentation/bloc/workout/workout_category_cubit.dart';
import 'package:mobile/presentation/bloc/workout/workout_diary_cubit.dart';
import 'package:mobile/presentation/bloc/workout/workout_execution_cubit.dart';
import 'package:mobile/presentation/bloc/workout/workout_plan_cubit.dart';

/// Service Locator toàn ứng dụng (GetIt)
final sl = GetIt.instance;

/// Khởi tạo và đăng ký toàn bộ Dependency Injection (Database, Repositories, Cubits)
void initDependencies() {
  if (sl.isRegistered<AppDatabase>()) return;

  // ==================== 1. LOCAL DATABASE (SINGLETON) ====================
  sl.registerLazySingleton<AppDatabase>(() => AppDatabase.instance);

  // ==================== 2. REPOSITORIES (LAZY SINGLETONS) ====================
  // Dùng chung 1 instance duy nhất cho mỗi Repository để chia sẻ RAM cache
  sl.registerLazySingleton<AuthRepository>(() => authRepository);
  sl.registerLazySingleton<UserRepository>(() => userRepository);
  sl.registerLazySingleton<FoodRepository>(() => foodRepository);
  sl.registerLazySingleton<ExerciseRepository>(() => exerciseRepository);
  sl.registerLazySingleton<WorkoutRepository>(() => workoutRepository);
  sl.registerLazySingleton<NutritionDiaryRepository>(() => nutritionDiaryRepository);
  sl.registerLazySingleton<WorkoutDiaryRepository>(() => workoutDiaryRepository);
  sl.registerLazySingleton<NotificationRepository>(() => NotificationRepository());
  sl.registerLazySingleton<StepRepository>(() => stepRepository);
  sl.registerLazySingleton<SmartSwapRepository>(() => smartSwapRepository);

  // ==================== 3. CUBITS (FACTORIES) ====================
  // Cubit luôn đăng ký dạng Factory để BlocProvider quản lý vòng đời (tự động close())

  // Global Cubits
  sl.registerFactory<UserCubit>(() => UserCubit(sl<UserRepository>()));
  sl.registerFactory<CheckInCubit>(() => CheckInCubit(sl<UserRepository>()));
  sl.registerFactory<FoodCubit>(() => FoodCubit(sl<FoodRepository>()));
  sl.registerFactory<WorkoutPlanCubit>(() => WorkoutPlanCubit(sl<WorkoutRepository>()));
  sl.registerFactory<ExerciseCubit>(() => ExerciseCubit(sl<ExerciseRepository>()));
  sl.registerFactory<WorkoutCategoryCubit>(() => WorkoutCategoryCubit(sl<ExerciseRepository>()));
  sl.registerFactory<MealCubit>(() => MealCubit(sl<NutritionDiaryRepository>()));
  sl.registerFactory<WorkoutDiaryCubit>(() => WorkoutDiaryCubit(sl<WorkoutDiaryRepository>()));
  sl.registerFactory<NotificationCubit>(
    () => NotificationCubit(repository: sl<NotificationRepository>()),
  );
  sl.registerFactory<StepCubit>(() => StepCubit());

  // Feature / Screen-scoped Cubits
  sl.registerFactory<FoodListCubit>(() => FoodListCubit(sl<FoodRepository>()));
  sl.registerFactory<AiMealCubit>(
    () => AiMealCubit(
      userRepository: sl<UserRepository>(),
      nutritionDiaryRepository: sl<NutritionDiaryRepository>(),
    ),
  );
  sl.registerFactory<AiWorkoutCubit>(
    () => AiWorkoutCubit(
      userRepository: sl<UserRepository>(),
      workoutDiaryRepository: sl<WorkoutDiaryRepository>(),
    ),
  );
  sl.registerFactory<ChatbotCubit>(() => ChatbotCubit());
  sl.registerFactory<SmartSwapCubit>(() => SmartSwapCubit(sl<SmartSwapRepository>()));
  sl.registerFactory<OnboardingCubit>(() => OnboardingCubit());
  sl.registerFactory<LoginCubit>(() => LoginCubit());
  sl.registerFactory<SignupCubit>(() => SignupCubit());
  sl.registerFactory<AssessmentCubit>(() => AssessmentCubit());

  // Parameterized Cubits
  sl.registerFactory<WorkoutExecutionCubit>(() => WorkoutExecutionCubit());
  sl.registerFactoryParam<ExerciseTimerCubit, ExerciseTimerParams, void>(
    (params, _) => ExerciseTimerCubit(params),
  );
  sl.registerFactoryParam<MetricsDetailCubit, MetricsDataSource, void>(
    (source, _) => MetricsDetailCubit(
      source: source,
      nutritionRepo: sl<NutritionDiaryRepository>(),
      workoutRepo: sl<WorkoutDiaryRepository>(),
    ),
  );
  sl.registerFactoryParam<SplashCubit, UserCubit, void>(
    (userCubit, _) => SplashCubit(userCubit),
  );
}
