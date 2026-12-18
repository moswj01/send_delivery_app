/// Where the SENd backend (send_server) lives. One place for every API call in the app.
///
/// Override at build time:
///   flutter build apk --dart-define=SEND_API_ORIGIN=https://api.example.com
class ApiConfig {
  /// Scheme + host, no trailing slash. Uploaded images are served from here (`$origin/uploads/...`).
  static const String origin = String.fromEnvironment(
    'SEND_API_ORIGIN',
    defaultValue: 'https://157-85-105-232.sslip.io',
  );

  /// REST API base, e.g. `$api/orders`.
  static const String api = '$origin/api';
}
