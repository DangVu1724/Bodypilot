import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mobile/data/repositories/auth_repository.dart';
import 'package:mobile/presentation/bloc/auth/signup_state.dart';

class SignupCubit extends Cubit<SignupState> {
  SignupCubit() : super(const SignupState());

  static final RegExp _passwordRegex = RegExp(r'^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[\W_]).{6,}$');

  bool _validatePassword(String value) {
    return _passwordRegex.hasMatch(value);
  }

  void fullNameChanged(String value) {
    emit(state.copyWith(fullName: value));
  }

  void emailChanged(String value) {
    final emailRegex = RegExp(r'^[\w-.]+@([\w-]+\.)+[\w-]{2,4}$');
    emit(state.copyWith(email: value, isValidEmail: emailRegex.hasMatch(value)));
  }

  void passwordChanged(String value) {
    emit(
      state.copyWith(
        password: value,
        isValidPassword: _validatePassword(value),
        doPasswordsMatch: value == state.confirmPassword,
      ),
    );
  }

  void confirmPasswordChanged(String value) {
    emit(state.copyWith(confirmPassword: value, doPasswordsMatch: value == state.password));
  }

  void togglePasswordVisibility() {
    emit(state.copyWith(isPasswordVisible: !state.isPasswordVisible));
  }

  void toggleConfirmPasswordVisibility() {
    emit(state.copyWith(isConfirmPasswordVisible: !state.isConfirmPasswordVisible));
  }

  void termsAcceptedChanged(bool? value) {
    emit(state.copyWith(isTermsAccepted: value ?? false));
  }

  Future<void> submit() async {
    if (!state.isFormValid) {
      emit(
        state.copyWith(
          status: SignupStatus.failure,
          errorMessage: 'Vui lòng điền đầy đủ và chính xác thông tin và đồng ý điều khoản.',
        ),
      );
      return;
    }

    emit(state.copyWith(status: SignupStatus.loading, errorMessage: null));

    try {
      final RegisterResult result = await authRepository.register(state.email, state.password, state.fullName);
      emit(
        state.copyWith(
          status: SignupStatus.success,
          requiresEmailConfirmation: result.requiresEmailConfirmation,
          isProfileComplete: result.isProfileComplete,
        ),
      );
    } catch (e) {
      emit(state.copyWith(status: SignupStatus.failure, errorMessage: _formatErrorMessage(e)));
    }
  }

  Future<void> verifyOtp(String otp) async {
    if (otp.trim().isEmpty) {
      emit(state.copyWith(otpErrorMessage: 'Vui lòng nhập mã xác thực OTP'));
      return;
    }

    emit(state.copyWith(isVerifyingOtp: true, otpErrorMessage: null));
    try {
      final isComplete = await authRepository.verifyEmailOtp(state.email, otp);
      emit(state.copyWith(
        isVerifyingOtp: false,
        isOtpVerified: true,
        isProfileComplete: isComplete,
      ));
    } catch (e) {
      emit(state.copyWith(
        isVerifyingOtp: false,
        otpErrorMessage: _formatErrorMessage(e),
      ));
    }
  }

  Future<void> resendVerificationEmail() async {
    emit(state.copyWith(isResendingOtp: true, resendSuccessMessage: null, otpErrorMessage: null));
    try {
      await authRepository.resendVerificationEmail(state.email);
      emit(state.copyWith(
        isResendingOtp: false,
        resendSuccessMessage: 'Mã xác nhận mới đã được gửi đến email của bạn.',
      ));
    } catch (e) {
      emit(state.copyWith(
        isResendingOtp: false,
        otpErrorMessage: _formatErrorMessage(e),
      ));
    }
  }

  String _formatErrorMessage(dynamic error) {
    final str = error.toString();
    if (str.contains('DioException') || str.contains('SocketException') || str.contains('connection error') || str.contains('Failed to connect') || str.contains('NetworkException') || str.contains('network_error')) {
      return 'Không có kết nối mạng. Vui lòng kiểm tra Wifi/4G và thử lại.';
    }
    if (str.toLowerCase().contains('user already registered') || str.toLowerCase().contains('email already')) {
      return 'Email này đã được đăng ký tài khoản. Vui lòng đăng nhập hoặc sử dụng email khác.';
    }
    if (str.toLowerCase().contains('token has expired') || str.toLowerCase().contains('invalid token') || str.toLowerCase().contains('otp expired')) {
      return 'Mã xác thực không đúng hoặc đã hết hạn. Vui lòng thử lại hoặc gửi lại mã.';
    }
    if (str.toLowerCase().contains('email not confirmed')) {
      return 'Email chưa được xác thực. Vui lòng kiểm tra hộp thư email của bạn để xác nhận.';
    }
    return str.replaceAll('Exception: ', '');
  }

  void reset() {
    emit(const SignupState());
  }
}
