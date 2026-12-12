/// App-wide settings. Keys come from the build command, never from code:
///   flutter run --dart-define=REVENUECAT_IOS_KEY=appl_xxx
class AppConfig {
  static const revenueCatIosKey = String.fromEnvironment(
    'REVENUECAT_IOS_KEY',
    defaultValue: '',
  );
  static const revenueCatAndroidKey = String.fromEnvironment(
    'REVENUECAT_ANDROID_KEY',
    defaultValue: '',
  );

  /// Entitlement id set up in the RevenueCat dashboard.
  static const proEntitlement = 'pro';

  /// Number of SVG saves allowed before the paywall.
  static const freeSaves = 3;

  /// Longest side of the working image. Bigger = more detail, slower.
  static const workingMaxSide = 1600;

  static const privacyUrl = 'https://example.com/privacy'; // TODO: real page
  static const termsUrl =
      'https://www.apple.com/legal/internet-services/itunes/dev/stdeula/';
}
