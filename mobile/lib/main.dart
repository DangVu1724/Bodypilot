import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:logger/logger.dart';
import 'package:mobile/core/constants/supabase_constants.dart';
import 'package:mobile/core/di/injection_container.dart';
import 'package:mobile/core/network/network_connectivity_service.dart';
import 'package:mobile/core/routes/app_pages.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/data/services/push_notification_service.dart';
import 'package:mobile/data/services/token_service.dart';
import 'package:mobile/presentation/bloc/checkin/checkin_cubit.dart';
import 'package:mobile/presentation/bloc/food/food_cubit.dart';
import 'package:mobile/presentation/bloc/meal/meal_cubit.dart';
import 'package:mobile/presentation/bloc/notification/notification_cubit.dart';
import 'package:mobile/presentation/bloc/step/step_cubit.dart';
import 'package:mobile/presentation/bloc/user/user_cubit.dart';
import 'package:mobile/presentation/bloc/workout/exercise_cubit.dart';
import 'package:mobile/presentation/bloc/workout/workout_category_cubit.dart';
import 'package:mobile/presentation/bloc/workout/workout_diary_cubit.dart';
import 'package:mobile/presentation/bloc/workout/workout_plan_cubit.dart';
import 'package:mobile/presentation/widgets/offline_banner_widget.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final _logger = Logger();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Khởi tạo Hive và mở các Box trước tiên
  await Hive.initFlutter();
  await Hive.openBox('assessment_box');
  await Hive.openBox('notification_box');
  await Hive.openBox('user_box');

  networkConnectivityService.init();
  await TokenService.init();

  // 2. Khởi tạo Firebase & PushNotificationService
  try {
    await Firebase.initializeApp();
    PushNotificationService.init().catchError((e) {
      _logger.e("PushNotificationService init error: $e");
    });
  } catch (e) {
    _logger.e("Firebase initialization failed: $e");
  }

  // 3. Khởi tạo Supabase Authentication
  if (SupabaseConstants.supabaseUrl.isNotEmpty && SupabaseConstants.supabaseAnonKey.isNotEmpty) {
    try {
      await Supabase.initialize(url: SupabaseConstants.supabaseUrl, anonKey: SupabaseConstants.supabaseAnonKey);
      _logger.i("Supabase initialized successfully.");
    } catch (e) {
      _logger.e("Supabase initialization failed: $e");
    }
  } else {
    _logger.w("Chưa cấu hình Supabase URL hoặc Anon Key trong file supabase_constants.dart");
  }

  // 4. Khởi tạo Dependency Injection (GetIt Service Locator)
  initDependencies();

  runApp(const BodyPilotApp());
}

class BodyPilotApp extends StatelessWidget {
  const BodyPilotApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Chỉ khởi tạo Cubit sạch (lazy: true), KHÔNG gọi API ở đây để tránh gọi đúp khi Login/Splash.
    // Dữ liệu người dùng được nạp tập trung 1 lần duy nhất khi vào MainScreen.
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => sl<UserCubit>()),
        BlocProvider(create: (_) => sl<CheckInCubit>()),
        BlocProvider(create: (_) => sl<FoodCubit>()),
        BlocProvider(create: (_) => sl<WorkoutPlanCubit>()),
        BlocProvider(create: (_) => sl<ExerciseCubit>()),
        BlocProvider(create: (_) => sl<WorkoutCategoryCubit>()),
        BlocProvider(create: (_) => sl<MealCubit>()),
        BlocProvider(create: (_) => sl<WorkoutDiaryCubit>()),
        BlocProvider(create: (_) => sl<NotificationCubit>()),
        BlocProvider(create: (_) => sl<StepCubit>()),
      ],
      child: MaterialApp.router(
        title: 'BodyPilot',
        routerConfig: AppPages.router,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: ThemeMode.light,
        builder: (context, child) {
          return OfflineBannerWidget(child: child ?? const SizedBox.shrink());
        },
      ),
    );
  }
}
