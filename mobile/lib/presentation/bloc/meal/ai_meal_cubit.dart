import 'package:core_shared/models/daily_eating_model.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../data/repositories/nutrition_diary_repository.dart';
import '../../../data/repositories/user_repository.dart';
import '../../../data/services/token_service.dart';
import 'ai_meal_state.dart';

class AiMealCubit extends Cubit<AiMealState> {
  final UserRepository _userRepository;
  final NutritionDiaryRepository _nutritionDiaryRepository;

  AiMealCubit({
    UserRepository? userRepository,
    NutritionDiaryRepository? nutritionDiaryRepository,
  })  : _userRepository = userRepository ?? UserRepository(),
        _nutritionDiaryRepository = nutritionDiaryRepository ?? NutritionDiaryRepository(),
        super(AiMealInitial());

  Future<void> fetchAiMealSuggestion({required int days, required bool startTomorrow}) async {
    if (!isClosed) emit(AiMealLoading());
    try {
      final userId = TokenService.getUserId();
      if (userId == null) {
        throw Exception("Không tìm thấy thông tin tài khoản người dùng.");
      }
      final startDateStr = DateFormat(
        'yyyy-MM-dd',
      ).format(startTomorrow ? DateTime.now().add(const Duration(days: 1)) : DateTime.now());
      final suggestions = await _userRepository.getAiDietSuggestion(userId, days: days, startDate: startDateStr);

      final bool isFallback = suggestions.any((e) => !e.isAiGenerated);

      if (!isClosed) {
        emit(AiMealSuccess(suggestions: suggestions, isFallback: isFallback, isRegenerated: false));
      }
    } catch (e) {
      if (!isClosed) {
        final errMsg = e.toString().replaceAll("Exception: ", "");
        emit(AiMealError(errMsg));
      }
    }
  }

  Future<void> regenerateWithFeedback({
    required int days,
    required bool startTomorrow,
    required String userFeedback,
  }) async {
    if (!isClosed) emit(AiMealRegenerating(userFeedback));
    try {
      final userId = TokenService.getUserId();
      if (userId == null) {
        throw Exception("Không tìm thấy thông tin tài khoản người dùng.");
      }
      final startDateStr = DateFormat(
        'yyyy-MM-dd',
      ).format(startTomorrow ? DateTime.now().add(const Duration(days: 1)) : DateTime.now());
      final suggestions = await _userRepository.getAiDietSuggestion(
        userId,
        days: days,
        startDate: startDateStr,
        userFeedback: userFeedback,
      );

      final bool isFallback = suggestions.any((e) => !e.isAiGenerated);

      if (!isClosed) {
        emit(AiMealSuccess(suggestions: suggestions, isFallback: isFallback, isRegenerated: true));
      }
    } catch (e) {
      if (!isClosed) {
        final errMsg = e.toString().replaceAll("Exception: ", "");
        emit(AiMealError(errMsg));
      }
    }
  }

  Future<int> countExistingMealDays(DateTime startDate, DateTime endDate) async {
    final rangeList = await _nutritionDiaryRepository.getDailyEatingRange(startDate, endDate);
    return rangeList.where((day) => day.mealSlots.any((slot) => slot.items.isNotEmpty)).length;
  }

  Future<void> applyMealPlan(List<DailyEatingModel> suggestions) async {
    final List<Map<String, dynamic>> jsonData = suggestions.map((e) => e.toJson()).toList();
    await _nutritionDiaryRepository.addMultipleDailyEatings(jsonData);
  }

  void reset() {
    emit(AiMealInitial());
  }
}
