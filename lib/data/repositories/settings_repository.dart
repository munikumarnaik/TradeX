import 'package:shared_preferences/shared_preferences.dart';

class SettingsRepository {
  SettingsRepository(this._prefs);

  static const _onboardedKey = 'onboarding_done_v1';
  final SharedPreferences _prefs;

  bool get hasCompletedOnboarding => _prefs.getBool(_onboardedKey) ?? false;

  Future<void> markOnboardingComplete() => _prefs.setBool(_onboardedKey, true);
}
