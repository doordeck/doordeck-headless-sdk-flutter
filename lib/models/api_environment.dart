/// The Doordeck backend the SDK talks to.
enum ApiEnvironment {
  /// https://api.dev.doordeck.com
  dev,

  /// https://api.staging.doordeck.com
  staging,

  /// https://api.doordeck.com
  prod;

  /// The name the native SDKs use for this environment.
  String get nativeName => name.toUpperCase();
}
