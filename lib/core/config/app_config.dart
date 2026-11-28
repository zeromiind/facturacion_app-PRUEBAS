class AppConfig {
  const AppConfig._();

  /// Base URL for API requests.
  /// On web, use relative paths (starting with /) so the dev proxy can forward them.
  /// On mobile/desktop, use the full base URL.
  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    // Descomenta SOLO una opción:
    //defaultValue: 'https://api.fycticonsulting.com', // PRODUCCIÓN
    //defaultValue: '', // Web: se usará rutas relativas con el proxy
    defaultValue: 'https://facturacionbackendapi-test.up.railway.app', // TEST (mobile/desktop)
    //defaultValue: 'http://10.0.2.2:8000', // LOCAL emulador Android
    //defaultValue: 'http://127.0.0.1:8000', // LOCAL celular físico (IP de tu PC)
  );

  static const loginTimeout = Duration(seconds: 60);
  static const apiTimeout = Duration(seconds: 20);
}