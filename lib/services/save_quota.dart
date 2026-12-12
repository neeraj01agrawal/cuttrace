import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../config.dart';

/// Small key-value store, so tests can swap out the Keychain.
abstract class KeyValueStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
}

/// Stored in the iOS Keychain, which survives deleting and reinstalling the
/// app, so the 3 free saves can't be reset that way.
class KeychainStore implements KeyValueStore {
  final _s = const FlutterSecureStorage(
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
  );
  @override
  Future<String?> read(String key) => _s.read(key: key);
  @override
  Future<void> write(String key, String value) =>
      _s.write(key: key, value: value);
}

class MemoryStore implements KeyValueStore {
  final Map<String, String> values = {};
  @override
  Future<String?> read(String key) async => values[key];
  @override
  Future<void> write(String key, String value) async => values[key] = value;
}

/// Counts free saves. Rules:
/// * Subscribers save without limit.
/// * Everyone else gets [AppConfig.freeSaves] saves.
/// * Saving or sharing the same design again doesn't use another save.
class SaveQuota extends ChangeNotifier {
  static const _key = 'free_saves_used';
  final KeyValueStore store;
  final int limit;
  int _used = 0;

  SaveQuota(this.store, {this.limit = AppConfig.freeSaves});

  int get used => _used;
  int get remaining => (limit - _used).clamp(0, limit);

  Future<void> load() async {
    _used = int.tryParse(await store.read(_key) ?? '') ?? 0;
    notifyListeners();
  }

  bool canSave({required bool isPro, required bool alreadyCounted}) =>
      isPro || alreadyCounted || _used < limit;

  /// Call after a successful save. Returns true if a free save was used.
  Future<bool> recordSave({
    required bool isPro,
    required bool alreadyCounted,
  }) async {
    if (isPro || alreadyCounted) return false;
    _used++;
    await store.write(_key, '$_used');
    notifyListeners();
    return true;
  }
}
