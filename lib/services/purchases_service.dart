import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import '../config.dart';

/// Wraps RevenueCat. Prices ($7.99/month, $39.99/year) are set in App Store
/// Connect and shown here from the store, never typed into the app.
class PurchasesService extends ChangeNotifier {
  bool _configured = false;
  bool _isPro = false;
  Package? monthly;
  Package? annual;
  String? lastError;

  bool get isConfigured => _configured;
  bool get isPro => _isPro;

  Future<void> init() async {
    final key = Platform.isIOS
        ? AppConfig.revenueCatIosKey
        : AppConfig.revenueCatAndroidKey;
    if (key.isEmpty) {
      debugPrint('RevenueCat key missing: purchases are turned off.');
      return;
    }
    try {
      await Purchases.setLogLevel(kDebugMode ? LogLevel.debug : LogLevel.warn);
      await Purchases.configure(PurchasesConfiguration(key));
      _configured = true;
      Purchases.addCustomerInfoUpdateListener(_apply);
      _apply(await Purchases.getCustomerInfo());
      await loadOfferings();
    } catch (e) {
      lastError = '$e';
      debugPrint('RevenueCat setup failed: $e');
    }
  }

  Future<void> loadOfferings() async {
    if (!_configured) return;
    try {
      final current = (await Purchases.getOfferings()).current;
      monthly = current?.monthly;
      annual = current?.annual;
      notifyListeners();
    } catch (e) {
      lastError = '$e';
    }
  }

  void _apply(CustomerInfo info) {
    final pro = info.entitlements.active.containsKey(AppConfig.proEntitlement);
    if (pro != _isPro) {
      _isPro = pro;
      notifyListeners();
    }
  }

  /// Returns true if the person is now subscribed. A cancelled purchase
  /// returns false with no error.
  Future<bool> buy(Package package) async {
    lastError = null;
    try {
      final result = await Purchases.purchase(PurchaseParams.package(package));
      _apply(result.customerInfo);
      return _isPro;
    } on PlatformException catch (e) {
      final code = PurchasesErrorHelper.getErrorCode(e);
      if (code != PurchasesErrorCode.purchaseCancelledError) {
        lastError = e.message ?? 'The purchase did not go through.';
      }
      notifyListeners();
      return false;
    }
  }

  Future<bool> restore() async {
    lastError = null;
    try {
      _apply(await Purchases.restorePurchases());
      if (!_isPro) lastError = 'No active subscription was found.';
      notifyListeners();
      return _isPro;
    } on PlatformException catch (e) {
      lastError = e.message ?? 'Restore failed.';
      notifyListeners();
      return false;
    }
  }

  Future<String?> manageUrl() async {
    if (!_configured) return null;
    return (await Purchases.getCustomerInfo()).managementURL;
  }

  @visibleForTesting
  void debugSetPro(bool v) {
    _isPro = v;
    notifyListeners();
  }
}
