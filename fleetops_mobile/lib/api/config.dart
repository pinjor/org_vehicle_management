/// Vehicle Management System API base URL.
///
/// Default = production. Override for local/LAN:
///   flutter run --dart-define=API_BASE=http://192.168.x.x:3000
///   flutter run --dart-define=API_BASE=http://10.0.2.2:3000   # Android emulator
class ApiConfig {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE',
    defaultValue: 'https://vms.apptriangle.com',
  );
}
