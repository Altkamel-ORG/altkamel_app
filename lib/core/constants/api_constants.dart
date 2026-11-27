class ApiConstants {
  /// The mobile app talks only to the Altkamel Laravel API.
  ///
  /// Production is the safe default. Staging builds must explicitly provide
  /// API_BASE_URL, preventing an accidental store release from connecting to
  /// staging when a publisher runs a plain release build.
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://api.altkamel.ly/api/v1',
  );

  /// A stalled upstream must never leave the mobile UI on an infinite loader.
  static const requestTimeout = Duration(seconds: 15);
  static const secureStorageTimeout = Duration(seconds: 5);
}
