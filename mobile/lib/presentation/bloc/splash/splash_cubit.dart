import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mobile/data/services/token_service.dart';
import 'package:mobile/presentation/bloc/user/user_cubit.dart';
import 'package:mobile/presentation/bloc/user/user_state.dart';

enum SplashStatus { loading, authenticated, needsAssessment, unauthenticated, error }

class SplashCubit extends Cubit<SplashStatus> {
  final UserCubit userCubit;
  bool _isStarting = false;

  SplashCubit(this.userCubit) : super(SplashStatus.loading);

  Future<void> startSplash() async {
    if (_isStarting) return;
    _isStarting = true;

    final minDuration = Future.delayed(const Duration(seconds: 2));

    try {
      if (!TokenService.hasToken()) {
        await minDuration;
        emit(SplashStatus.unauthenticated);
        return;
      }

      if (!TokenService.isSessionValid()) {
        await TokenService.removeToken();
        await minDuration;
        emit(SplashStatus.unauthenticated);
        return;
      }

      await TokenService.updateLastActivity();

      final isProfileFetched = await userCubit.fetchUserProfile();

      await minDuration;

      if (!isProfileFetched) {
        await TokenService.removeToken();
        emit(SplashStatus.unauthenticated);
        return;
      }

      final user = (userCubit.state is UserLoaded) ? (userCubit.state as UserLoaded).user : null;
      final isAssessmentCompleted = user?.profile?.isAssessmentCompleted ?? false;

      if (isAssessmentCompleted) {
        emit(SplashStatus.authenticated);
      } else {
        emit(SplashStatus.needsAssessment);
      }
    } catch (e) {
      await TokenService.removeToken();
      await minDuration;
      emit(SplashStatus.unauthenticated);
    } finally {
      _isStarting = false;
    }
  }

  void retry() {
    emit(SplashStatus.loading);
    startSplash();
  }
}
