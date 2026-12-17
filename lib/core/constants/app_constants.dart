/// Application-wide constants for Total-X.
class AppConstants {
  AppConstants._();

  static const String appName = 'TOTAL-X';
  static const String appIconAsset = 'assets/app_icon.png';
  static const String loginIllustrationAsset =
      'assets/Modern Digital Payment Illustration.png';
  static const String defaultLocation = 'Nilambur';

  /// Number of user records fetched per lazy-loading page.
  static const int usersPageSize = 10;

  /// Age threshold separating Younger (<= 60) and Older (> 60) categories.
  static const int olderAgeThreshold = 60;
}
