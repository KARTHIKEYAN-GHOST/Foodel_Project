import 'package:flutter/services.dart';

enum AppEnvironment {
  staging,
  production
}

class AppConfig {
  static const String flavor = String.fromEnvironment('APP_ENV', defaultValue: 'staging');
  static AppEnvironment get environment {
    switch (appFlavor) {
      case "staging":
        return AppEnvironment.staging;
      case "production":
        return AppEnvironment.production;
      default:
        throw StateError('Unknown Flutter flavor: $appFlavor');
    }
  }
  static String get baseUrl {
    switch (environment) {
      case AppEnvironment.staging:
        return "http://192.168.13.61:8000";
      case AppEnvironment.production:
        return "http://192.168.13.61:8000";
    }
  }
  static String get appName {
    if (flavor == 'staging') {
      return 'Foodel Staging';
    }
    if (flavor == 'production') {
      return 'Foodel';
    }
    return 'Foodel Development';
  }
  static void validateConfiguration() {
    if (flavor != environment.name) {
      throw StateError('Environment mismatch API_ENV: $flavor flavor: $environment.name');
    }
  }
  static bool get isProduction => environment == AppEnvironment.production;
  static bool get enableDebugLogging => !isProduction;
}