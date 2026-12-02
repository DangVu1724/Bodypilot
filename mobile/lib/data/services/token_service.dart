import 'package:core_shared/models/user_model.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Quản lý trạng thái người dùng và cấu hình cục bộ qua Hive ('user_box').
/// Dữ liệu của mỗi người dùng được lưu trong 1 Map duy nhất với key là `userId`,
/// giúp tối ưu hóa bộ nhớ, chống xung đột tài khoản và dọn dẹp tức thì khi đăng xuất.
class TokenService {
  static const String _boxName = 'user_box';
  static const String _activeUserIdKey = 'active_user_id';

  // Cấu hình lịch dọn dẹp lịch sử chat AI tự động (TTL 7 ngày, tối đa 50 tin nhắn)
  static const int _chatHistoryRetentionDays = 7;
  static const int _maxChatHistoryMessages = 50;

  static Box? get _boxOrNull {
    if (Hive.isBoxOpen(_boxName)) {
      return Hive.box(_boxName);
    }
    return null;
  }

  static Future<Box> _getBox() async {
    if (!Hive.isBoxOpen(_boxName)) {
      return await Hive.openBox(_boxName);
    }
    return Hive.box(_boxName);
  }

  /// Khởi tạo và dọn dẹp dữ liệu cũ quá hạn
  static Future<void> init() async {
    await _getBox();
    await cleanupExpiredChatHistories(activeUserId: getUserId());
  }

  /// Lấy toàn bộ dữ liệu cục bộ của User theo Map
  static Map<String, dynamic> _getUserMap([String? userId]) {
    final uid = userId ?? getUserId();
    if (uid == null || uid.isEmpty) return {};
    final box = _boxOrNull;
    if (box == null) return {};

    final raw = box.get(uid);
    if (raw is Map) {
      return Map<String, dynamic>.from(raw);
    }
    return {};
  }

  /// Cập nhật một hoặc nhiều trường trong Map của User
  static Future<void> _updateUserData(String? userId, Map<String, dynamic> Function(Map<String, dynamic> current) update) async {
    final uid = userId ?? getUserId();
    if (uid == null || uid.isEmpty) return;
    final box = await _getBox();
    final current = _getUserMap(uid);
    final updated = update(Map<String, dynamic>.from(current));
    await box.put(uid, updated);
  }

  /// Cập nhật nhanh một trường đơn lẻ
  static Future<void> _setUserField(String? userId, String key, dynamic value) async {
    await _updateUserData(userId, (current) => current..[key] = value);
  }

  /// Lưu trạng thái phiên đăng nhập của người dùng.
  /// Access Token và Refresh Token được quản lý tự động bởi Supabase Auth SDK.
  static Future<void> saveSession(String userId) async {
    final previousUserId = getUserId();
    if (previousUserId != null && previousUserId.isNotEmpty && previousUserId != userId) {
      await clearChatHistory(previousUserId);
    }

    final box = await _getBox();
    await box.put(_activeUserIdKey, userId);

    await _updateUserData(userId, (current) {
      return current
        ..['lastActivityAt'] = DateTime.now().millisecondsSinceEpoch;
    });

    await cleanupExpiredChatHistories(activeUserId: userId);
  }

  /// Tương thích ngược với các hàm gọi cũ
  static Future<void> saveToken([String? token, String? userId, bool? isAssessmentCompleted]) async {
    if (userId != null) {
      await saveSession(userId);
    }
  }

  /// Lấy Access Token còn hạn mới nhất trực tiếp từ phiên của Supabase
  static String? getToken() {
    try {
      return Supabase.instance.client.auth.currentSession?.accessToken;
    } catch (_) {
      return null;
    }
  }

  /// Lấy User ID của người dùng đang đăng nhập
  static String? getUserId() {
    try {
      final sessionUserId = Supabase.instance.client.auth.currentSession?.user.id;
      if (sessionUserId != null && sessionUserId.isNotEmpty) {
        return sessionUserId;
      }
    } catch (_) {}
    return _boxOrNull?.get(_activeUserIdKey) as String?;
  }

  /// Trạng thái khảo sát thể trạng: Kiểm tra trực tiếp từ Database qua hồ sơ người dùng
  static bool isAssessmentCompleted([String? userId]) {
    return getCachedUser(userId)?.profile?.isAssessmentCompleted ?? false;
  }

  static Future<void> setAssessmentCompleted(bool isCompleted) async {
    // Không cần lưu key riêng ở local nữa, trạng thái được Backend lưu và quản lý trực tiếp trong Database
  }

  static bool isMealSurveyCompleted() {
    return _getUserMap()['isMealSurveyCompleted'] as bool? ?? false;
  }

  static Future<void> setMealSurveyCompleted(bool isCompleted) async {
    await _setUserField(null, 'isMealSurveyCompleted', isCompleted);
  }

  static bool isWorkoutSurveyCompleted() {
    return _getUserMap()['isWorkoutSurveyCompleted'] as bool? ?? false;
  }

  static Future<void> setWorkoutSurveyCompleted(bool isCompleted) async {
    await _setUserField(null, 'isWorkoutSurveyCompleted', isCompleted);
  }

  static Future<void> updateLastActivity() async {
    await _setUserField(null, 'lastActivityAt', DateTime.now().millisecondsSinceEpoch);
  }

  static bool isSessionValid() {
    final lastActivity = _getUserMap()['lastActivityAt'] as int?;
    if (lastActivity == null) return false;

    final lastActivityDate = DateTime.fromMillisecondsSinceEpoch(lastActivity);
    final now = DateTime.now();
    final difference = now.difference(lastActivityDate).inDays;

    return difference < 7;
  }

  /// Đăng xuất và dọn dẹp sạch toàn bộ cache của người dùng trong Hive
  static Future<void> removeToken() async {
    final currentUserId = getUserId();
    final box = await _getBox();
    await box.delete(_activeUserIdKey);

    if (currentUserId != null && currentUserId.isNotEmpty) {
      await box.delete(currentUserId);
    }

    try {
      if (Hive.isBoxOpen('assessment_box')) {
        await Hive.box('assessment_box').clear();
      }
      if (Hive.isBoxOpen('notification_box')) {
        await Hive.box('notification_box').clear();
      }
    } catch (_) {}
  }

  static bool hasToken() {
    try {
      return Supabase.instance.client.auth.currentSession != null;
    } catch (_) {
      return false;
    }
  }

  static Future<void> saveUserCache(UserModel user) async {
    await _setUserField(user.id, 'cachedUser', user.toJson());
  }

  static UserModel? getCachedUser([String? userId]) {
    final raw = _getUserMap(userId)['cachedUser'];
    if (raw is Map) {
      try {
        return UserModel.fromJson(Map<String, dynamic>.from(raw));
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  static List<Map<String, dynamic>> _pruneChatMessages(List<Map<String, dynamic>> messages) {
    final cutoff = DateTime.now().subtract(const Duration(days: _chatHistoryRetentionDays));
    final validMessages = messages.where((msg) {
      final rawTs = msg['timestamp']?.toString();
      if (rawTs == null || rawTs.isEmpty) return true;
      final parsed = DateTime.tryParse(rawTs);
      if (parsed == null) return true;
      return parsed.isAfter(cutoff);
    }).toList();

    if (validMessages.length > _maxChatHistoryMessages) {
      return validMessages.sublist(validMessages.length - _maxChatHistoryMessages);
    }
    return validMessages;
  }

  /// Tự động dọn các lịch sử chat đã quá hạn 7 ngày
  static Future<void> cleanupExpiredChatHistories({String? activeUserId}) async {
    final box = _boxOrNull;
    if (box == null) return;

    final now = DateTime.now();
    final allKeys = box.keys.toList();

    for (final key in allKeys) {
      if (key == _activeUserIdKey) continue;
      final uid = key.toString();

      final userMap = _getUserMap(uid);
      final updatedAtMs = userMap['chatHistoryUpdatedAt'] as int?;
      if (updatedAtMs != null) {
        final updatedAt = DateTime.fromMillisecondsSinceEpoch(updatedAtMs);
        if (now.difference(updatedAt).inDays >= _chatHistoryRetentionDays) {
          await clearChatHistory(uid);
        }
      }
    }
  }

  static Future<void> saveChatHistory(String userId, List<Map<String, dynamic>> messagesJson) async {
    final pruned = _pruneChatMessages(messagesJson);
    await _updateUserData(userId, (current) {
      return current
        ..['chatHistory'] = pruned
        ..['chatHistoryUpdatedAt'] = DateTime.now().millisecondsSinceEpoch;
    });
  }

  static List<Map<String, dynamic>> getChatHistory(String userId) {
    final userMap = _getUserMap(userId);
    final updatedAtMs = userMap['chatHistoryUpdatedAt'] as int?;
    if (updatedAtMs != null) {
      final updatedAt = DateTime.fromMillisecondsSinceEpoch(updatedAtMs);
      if (DateTime.now().difference(updatedAt).inDays >= _chatHistoryRetentionDays) {
        clearChatHistory(userId);
        return [];
      }
    }

    final raw = userMap['chatHistory'];
    if (raw is List) {
      try {
        final list = raw.map((e) => Map<String, dynamic>.from(e as Map)).toList();
        return _pruneChatMessages(list);
      } catch (_) {
        return [];
      }
    }
    return [];
  }

  static Future<void> clearChatHistory(String userId) async {
    await _updateUserData(userId, (current) {
      return current
        ..remove('chatHistory')
        ..remove('chatHistoryUpdatedAt');
    });
  }

  static Future<void> saveSelectedModel(String model, [String? userId]) async {
    await _setUserField(userId, 'selectedChatModel', model);
  }

  static String? getSelectedModel([String? userId]) {
    return _getUserMap(userId)['selectedChatModel'] as String?;
  }

  static Future<void> saveFocusBodyPart(String bodyPart, [String? userId]) async {
    await _setUserField(userId, 'focusBodyPart', bodyPart);
  }

  static String getFocusBodyPart([String? userId]) {
    return _getUserMap(userId)['focusBodyPart'] as String? ?? 'NONE';
  }

  static bool isMealCheckInDone([String? userId]) {
    return _getUserMap(userId)['isMealCheckInDone'] as bool? ?? false;
  }

  static Future<void> setMealCheckInDone(bool isDone, {Map<String, dynamic>? summary, String? userId}) async {
    await _updateUserData(userId, (current) {
      current['isMealCheckInDone'] = isDone;
      if (summary != null) {
        current['mealCheckInSummary'] = summary;
      }
      return current;
    });
  }

  static Map<String, dynamic>? getMealCheckInSummary([String? userId]) {
    final raw = _getUserMap(userId)['mealCheckInSummary'];
    if (raw is Map) {
      return Map<String, dynamic>.from(raw);
    }
    return null;
  }

  static bool isWorkoutCheckInDone([String? userId]) {
    return _getUserMap(userId)['isWorkoutCheckInDone'] as bool? ?? false;
  }

  static Future<void> setWorkoutCheckInDone(bool isDone, {Map<String, dynamic>? summary, String? userId}) async {
    await _updateUserData(userId, (current) {
      current['isWorkoutCheckInDone'] = isDone;
      if (summary != null) {
        current['workoutCheckInSummary'] = summary;
      }
      return current;
    });
  }

  static Map<String, dynamic>? getWorkoutCheckInSummary([String? userId]) {
    final raw = _getUserMap(userId)['workoutCheckInSummary'];
    if (raw is Map) {
      return Map<String, dynamic>.from(raw);
    }
    return null;
  }

  /// Cập nhật và lấy số ngày chuỗi đăng nhập (Streak) liên tiếp
  static int updateAndGetStreak([String? userId]) {
    final uid = userId ?? getUserId();
    final userMap = _getUserMap(uid);

    final now = DateTime.now();
    final todayStr = "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
    final lastDateStr = userMap['lastStreakDate'] as String?;
    int currentStreak = userMap['streakCount'] as int? ?? 0;

    if (lastDateStr == null || lastDateStr.isEmpty) {
      currentStreak = 1;
      _updateUserData(uid, (c) => c..['lastStreakDate'] = todayStr..['streakCount'] = currentStreak);
    } else if (lastDateStr == todayStr) {
      if (currentStreak < 1) {
        currentStreak = 1;
        _setUserField(uid, 'streakCount', currentStreak);
      }
    } else {
      try {
        final parts = lastDateStr.split('-').map(int.parse).toList();
        final lastDate = DateTime(parts[0], parts[1], parts[2]);
        final todayDate = DateTime(now.year, now.month, now.day);
        final differenceInDays = todayDate.difference(lastDate).inDays;

        if (differenceInDays == 1) {
          currentStreak += 1;
        } else if (differenceInDays > 1) {
          currentStreak = 1;
        } else {
          if (currentStreak < 1) currentStreak = 1;
        }

        _updateUserData(uid, (c) => c..['lastStreakDate'] = todayStr..['streakCount'] = currentStreak);
      } catch (e) {
        currentStreak = 1;
        _updateUserData(uid, (c) => c..['lastStreakDate'] = todayStr..['streakCount'] = currentStreak);
      }
    }

    return currentStreak;
  }

  static int getStreakCount([String? userId]) {
    return updateAndGetStreak(userId);
  }
}
