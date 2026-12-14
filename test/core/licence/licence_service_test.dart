import 'dart:convert';

import 'package:atlasims/core/licence/licence_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final t0 = DateTime(2026, 12, 1);

  Future<LicenceService> withCached(
    Map<String, dynamic>? licence,
    DateTime Function() clock, {
    int? latestSeen,
  }) async {
    SharedPreferences.setMockInitialValues({
      if (licence != null) 'licence_v1': jsonEncode(licence),
      if (latestSeen != null) 'licence_latest_time': latestSeen,
    });
    final prefs = await SharedPreferences.getInstance();
    return LicenceService(prefs, clock: clock)..load();
  }

  Map<String, dynamic> lic({
    required DateTime expires,
    String plan = 'trial',
    bool blocked = false,
    String? latest,
  }) => {
    'email': 'a@b.com',
    'name': 'A',
    'shop': 'S',
    'phone': '1',
    'plan': plan,
    'blocked': blocked,
    'expires_at': expires.millisecondsSinceEpoch,
    'pay_info': '',
    'contact_url': '',
    'price_npr': 15000,
    'latest_version': latest,
  };

  test('no cached licence means the sign-up screen', () async {
    final s = await withCached(null, () => t0);
    expect(s.status, LicenceStatus.unregistered);
  });

  test('trial is active with days left, then expires', () async {
    var now = t0;
    final s = await withCached(
      lic(expires: t0.add(const Duration(days: 14))),
      () => now,
    );
    expect(s.status, LicenceStatus.active);
    expect(s.daysLeft, 14);
    now = t0.add(const Duration(days: 14, minutes: 1));
    expect(s.status, LicenceStatus.expired);
    expect(s.daysLeft, 0);
  });

  test('setting the clock back does not revive an expired licence', () async {
    final expires = t0.add(const Duration(days: 14));
    final s = await withCached(
      lic(expires: expires),
      () => t0,
      latestSeen: expires.add(const Duration(days: 1)).millisecondsSinceEpoch,
    );
    expect(s.status, LicenceStatus.expired);
  });

  test('blocked wins over a valid expiry', () async {
    final s = await withCached(
      lic(
        expires: t0.add(const Duration(days: 300)),
        plan: 'paid',
        blocked: true,
      ),
      () => t0,
    );
    expect(s.status, LicenceStatus.blocked);
  });

  test('disabled service is always active', () async {
    SharedPreferences.setMockInitialValues({});
    final s = LicenceService.disabled(await SharedPreferences.getInstance());
    expect(s.status, LicenceStatus.active);
  });

  test('update offered only for a newer version', () async {
    final s = await withCached(
      lic(expires: t0.add(const Duration(days: 9)), latest: '9.0.0'),
      () => t0,
    );
    expect(s.updateAvailable, isTrue);
    expect(compareVersions('1.0.10', '1.0.9'), greaterThan(0));
    expect(compareVersions('1.0.0', '1.0.0+5'), 0);
    expect(compareVersions('0.9', '1.0.0'), lessThan(0));
  });
}
