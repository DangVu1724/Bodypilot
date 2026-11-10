import 'package:core_shared/models/user_model.dart';
import 'package:mobile/data/repositories/user_repository.dart';
import 'package:mobile/data/services/token_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class RegisterResult {
  final bool requiresEmailConfirmation;
  final bool isProfileComplete;

  RegisterResult({
    required this.requiresEmailConfirmation,
    this.isProfileComplete = false,
  });
}

class AuthRepository {
  SupabaseClient get _client {
    try {
      return Supabase.instance.client;
    } catch (_) {
      throw Exception(
        'Supabase chưa được khởi tạo. Vui lòng điền thông tin URL và Key vào mobile/lib/core/constants/supabase_constants.dart',
      );
    }
  }

  Future<bool> login(String email, String password) async {
    try {
      final AuthResponse response = await _client.auth.signInWithPassword(
        email: email,
        password: password,
      );

      final session = response.session;
      final user = response.user;
      if (session == null || user == null) {
        throw Exception('Đăng nhập thất bại: Không tìm thấy phiên làm việc.');
      }

      final token = session.accessToken;
      final userId = user.id;

      bool isComplete = false;
      try {
        await TokenService.saveToken(token, userId, false);
        UserModel userModel;
        try {
          userModel = await UserRepository().getCurrentUser();
        } catch (_) {
          userModel = await UserRepository().getUserDetails(userId);
        }
        isComplete = userModel.profile?.isAssessmentCompleted ?? false;
        await TokenService.saveUserCache(userModel);
      } catch (_) {
        isComplete = TokenService.isAssessmentCompleted();
      }

      await TokenService.saveToken(token, userId, isComplete);
      return isComplete;
    } on AuthException catch (e) {
      throw Exception(e.message);
    } catch (e) {
      throw Exception(e.toString().replaceAll('Exception: ', ''));
    }
  }

  Future<bool> loginWithGoogle(String idToken) async {
    try {
      final AuthResponse response = await _client.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
      );

      final session = response.session;
      final user = response.user;
      if (session == null || user == null) {
        throw Exception('Đăng nhập Google thất bại: Không nhận được phiên làm việc.');
      }

      final token = session.accessToken;
      final userId = user.id;

      bool isComplete = false;
      try {
        await TokenService.saveToken(token, userId, false);
        UserModel userModel;
        try {
          userModel = await UserRepository().getCurrentUser();
        } catch (_) {
          userModel = await UserRepository().getUserDetails(userId);
        }
        isComplete = userModel.profile?.isAssessmentCompleted ?? false;
        await TokenService.saveUserCache(userModel);
      } catch (_) {
        isComplete = TokenService.isAssessmentCompleted();
      }

      await TokenService.saveToken(token, userId, isComplete);
      return isComplete;
    } on AuthException catch (e) {
      throw Exception(e.message);
    } catch (e) {
      throw Exception(e.toString().replaceAll('Exception: ', ''));
    }
  }

  Future<RegisterResult> register(String email, String password, String fullName) async {
    try {
      final AuthResponse response = await _client.auth.signUp(
        email: email,
        password: password,
        data: {'full_name': fullName},
      );

      final user = response.user;
      if (user == null) {
        throw Exception('Đăng ký không thành công. Vui lòng kiểm tra lại thông tin.');
      }

      final session = response.session;
      final bool requiresConfirmation = session == null || user.emailConfirmedAt == null;

      bool isComplete = false;
      if (session != null) {
        final token = session.accessToken;
        final userId = user.id;
        try {
          await TokenService.saveToken(token, userId, false);
          UserModel userModel;
          try {
            userModel = await UserRepository().getCurrentUser();
          } catch (_) {
            userModel = await UserRepository().getUserDetails(userId);
          }
          isComplete = userModel.profile?.isAssessmentCompleted ?? false;
          await TokenService.saveUserCache(userModel);
        } catch (_) {
          isComplete = TokenService.isAssessmentCompleted();
        }
        await TokenService.saveToken(token, userId, isComplete);
      }

      return RegisterResult(
        requiresEmailConfirmation: requiresConfirmation,
        isProfileComplete: isComplete,
      );
    } on AuthException catch (e) {
      throw Exception(e.message);
    } catch (e) {
      throw Exception(e.toString().replaceAll('Exception: ', ''));
    }
  }

  Future<bool> verifyEmailOtp(String email, String token) async {
    try {
      final AuthResponse response = await _client.auth.verifyOTP(
        email: email.trim(),
        token: token.trim(),
        type: OtpType.signup,
      );

      final session = response.session;
      final user = response.user;
      if (session == null || user == null) {
        throw Exception('Xác thực mã không thành công hoặc phiên làm việc không tồn tại.');
      }

      final accessToken = session.accessToken;
      final userId = user.id;
      bool isComplete = false;
      try {
        await TokenService.saveToken(accessToken, userId, false);
        UserModel userModel;
        try {
          userModel = await UserRepository().getCurrentUser();
        } catch (_) {
          userModel = await UserRepository().getUserDetails(userId);
        }
        isComplete = userModel.profile?.isAssessmentCompleted ?? false;
        await TokenService.saveUserCache(userModel);
      } catch (_) {
        isComplete = TokenService.isAssessmentCompleted();
      }
      await TokenService.saveToken(accessToken, userId, isComplete);
      return isComplete;
    } on AuthException catch (e) {
      throw Exception(e.message);
    } catch (e) {
      throw Exception(e.toString().replaceAll('Exception: ', ''));
    }
  }

  Future<void> resendVerificationEmail(String email) async {
    try {
      await _client.auth.resend(
        type: OtpType.signup,
        email: email.trim(),
      );
    } on AuthException catch (e) {
      throw Exception(e.message);
    } catch (e) {
      throw Exception(e.toString().replaceAll('Exception: ', ''));
    }
  }

  Future<void> logout() async {
    try {
      await _client.auth.signOut();
    } catch (_) {}
    await TokenService.removeToken();
  }
}

final authRepository = AuthRepository();
