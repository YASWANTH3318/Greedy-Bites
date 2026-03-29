import 'package:shared_preferences/shared_preferences.dart';

class SessionService {
  static const String _keyLastPaused = 'last_paused_timestamp';
  static const int _timeoutSeconds = 120; // 2 minutes

  /// Called when the app goes to background (paused lifecycle state).
  static Future<void> recordPauseTime() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyLastPaused, DateTime.now().toIso8601String());
  }

  /// Called when the app comes back to foreground or on fresh launch.
  static Future<void> clearPauseTime() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyLastPaused);
  }

  /// Returns true ONLY if there is a recorded pause time AND the 2-minute
  /// window has elapsed — meaning the user left the app in the background
  /// for too long and then resumed it. On a fresh cold launch, the caller
  /// must first call [clearPauseTime] so this always returns false.
  static Future<bool> isSessionExpired() async {
    final prefs = await SharedPreferences.getInstance();
    final lastPausedStr = prefs.getString(_keyLastPaused);

    if (lastPausedStr == null) {
      return false; // No pause time recorded → not expired
    }

    final lastPausedTime = DateTime.parse(lastPausedStr);
    final difference = DateTime.now().difference(lastPausedTime);

    return difference.inSeconds > _timeoutSeconds;
  }
}
