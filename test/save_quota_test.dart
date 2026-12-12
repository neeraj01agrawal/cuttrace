import 'package:cuttrace/services/save_quota.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('3 free saves, then blocked', () async {
    final q = SaveQuota(MemoryStore());
    await q.load();
    for (var i = 0; i < 3; i++) {
      expect(q.canSave(isPro: false, alreadyCounted: false), isTrue);
      expect(await q.recordSave(isPro: false, alreadyCounted: false), isTrue);
    }
    expect(q.remaining, 0);
    expect(q.canSave(isPro: false, alreadyCounted: false), isFalse);
  });

  test('saving the same design again is free', () async {
    final q = SaveQuota(MemoryStore());
    await q.load();
    await q.recordSave(isPro: false, alreadyCounted: false);
    expect(await q.recordSave(isPro: false, alreadyCounted: true), isFalse);
    expect(q.used, 1);
  });

  test('subscribers never use up saves', () async {
    final q = SaveQuota(MemoryStore(), limit: 0);
    await q.load();
    expect(q.canSave(isPro: true, alreadyCounted: false), isTrue);
    expect(await q.recordSave(isPro: true, alreadyCounted: false), isFalse);
    expect(q.used, 0);
  });

  test('count survives a restart', () async {
    final store = MemoryStore();
    final a = SaveQuota(store);
    await a.load();
    await a.recordSave(isPro: false, alreadyCounted: false);
    final b = SaveQuota(store);
    await b.load();
    expect(b.remaining, 2);
  });
}
