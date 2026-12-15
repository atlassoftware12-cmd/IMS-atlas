import 'dart:convert';
import 'dart:math';

import 'package:atlasims/core/utils/app_constants.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Where this copy of AtlasIMS stands with its licence.
enum LicenceStatus { unregistered, active, expired, blocked }

/// The licence as last confirmed by the AtlasIMS licence server.
@immutable
class Licence {
  const Licence({
    required this.email,
    required this.name,
    required this.shop,
    required this.phone,
    required this.plan,
    required this.blocked,
    required this.expiresAt,
    required this.payInfo,
    required this.contactUrl,
    required this.priceNpr,
    this.latestVersion,
    this.updateUrl,
    this.updateNote,
    this.downloadBase = AppConstants.downloadBase,
    this.supportPhone,
  });

  factory Licence.fromJson(Map<String, dynamic> j) => Licence(
    email: j['email'] as String? ?? '',
    name: j['name'] as String? ?? '',
    shop: j['shop'] as String? ?? '',
    phone: j['phone'] as String? ?? '',
    plan: j['plan'] as String? ?? 'trial',
    blocked: j['status'] == 'blocked' || j['blocked'] == true,
    expiresAt: DateTime.fromMillisecondsSinceEpoch(
      (j['expires_at'] as num?)?.toInt() ?? 0,
    ),
    payInfo: j['pay_info'] as String? ?? '',
    contactUrl: j['contact_url'] as String? ?? '',
    priceNpr: (j['price_npr'] as num?)?.toInt() ?? 15000,
    latestVersion: j['latest_version'] as String?,
    updateUrl: j['update_url'] as String?,
    updateNote: j['update_note'] as String?,
    downloadBase: j['download_base'] as String? ?? AppConstants.downloadBase,
    supportPhone: (j['support_phone'] as String?)?.trim().isEmpty ?? true
        ? null
        : (j['support_phone'] as String).trim(),
  );

  final String email;
  final String name;
  final String shop;
  final String phone;

  /// `trial` or `paid`.
  final String plan;
  final bool blocked;
  final DateTime expiresAt;
  final String payInfo;
  final String contactUrl;
  final int priceNpr;
  final String? latestVersion;
  final String? updateUrl;
  final String? updateNote;

  /// Folder URL holding the release files (see `updateAssetName`).
  final String downloadBase;

  /// Support WhatsApp/phone number, set on the licence server.
  final String? supportPhone;

  bool get isTrial => plan != 'paid';

  Map<String, dynamic> toJson() => {
    'email': email,
    'name': name,
    'shop': shop,
    'phone': phone,
    'plan': plan,
    'blocked': blocked,
    'expires_at': expiresAt.millisecondsSinceEpoch,
    'pay_info': payInfo,
    'contact_url': contactUrl,
    'price_npr': priceNpr,
    'latest_version': latestVersion,
    'update_url': updateUrl,
    'update_note': updateNote,
    'download_base': downloadBase,
    'support_phone': supportPhone,
  };
}

/// Thrown by [LicenceService.register] with a message to show the user.
class LicenceException implements Exception {
  const LicenceException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Registers this copy with the licence server and decides whether the app
/// is unlocked.
///
/// The last licence is cached on the device, so opening the app never waits
/// for the network and works offline until the licence's expiry date. Each
/// launch then re-checks the server in the background, which is how a
/// payment, extension or block from the Super Admin page reaches the app.
class LicenceService extends ChangeNotifier {
  LicenceService(
    this._prefs, {
    Dio? dio,
    String baseUrl = AppConstants.licenceServerUrl,
    DateTime Function()? clock,
  }) : _enabled = true,
       _clock = clock ?? DateTime.now,
       _dio =
           dio ??
           Dio(
             BaseOptions(
               baseUrl: baseUrl,
               connectTimeout: const Duration(seconds: 10),
               receiveTimeout: const Duration(seconds: 15),
               headers: const {'Content-Type': 'application/json'},
             ),
           );

  /// Always unlocked and never touches the network. For tests.
  LicenceService.disabled(this._prefs)
    : _enabled = false,
      _clock = DateTime.now,
      _dio = Dio();

  static const _kLicence = 'licence_v1';
  static const _kDeviceId = 'licence_device_id';
  static const _kLatestTime = 'licence_latest_time';

  final SharedPreferences _prefs;
  final Dio _dio;
  final bool _enabled;
  final DateTime Function() _clock;

  Licence? _licence;
  bool _checking = false;
  DateTime? _lastChecked;
  bool _lastCheckFailed = false;

  Licence? get licence => _licence;
  bool get enabled => _enabled;
  bool get checking => _checking;

  /// When the server last answered a check (this session).
  DateTime? get lastChecked => _lastChecked;

  /// True when the last check couldn't reach the server.
  bool get lastCheckFailed => _lastCheckFailed;

  /// "Now", never earlier than the latest time this device has seen, so
  /// turning the computer's clock back doesn't extend a licence.
  DateTime get _now {
    final seen = _prefs.getInt(_kLatestTime) ?? 0;
    final now = _clock();
    if (now.millisecondsSinceEpoch > seen) {
      _prefs.setInt(_kLatestTime, now.millisecondsSinceEpoch);
      return now;
    }
    return DateTime.fromMillisecondsSinceEpoch(seen);
  }

  LicenceStatus get status {
    if (!_enabled) return LicenceStatus.active;
    final l = _licence;
    if (l == null) return LicenceStatus.unregistered;
    if (l.blocked) return LicenceStatus.blocked;
    return l.expiresAt.isAfter(_now)
        ? LicenceStatus.active
        : LicenceStatus.expired;
  }

  /// Whole days until the licence ends, rounded up (0 once it has ended).
  int get daysLeft {
    final l = _licence;
    if (l == null) return 0;
    final ms = l.expiresAt.difference(_now).inMilliseconds;
    return ms <= 0 ? 0 : (ms / Duration.millisecondsPerDay).ceil();
  }

  /// True when the server lists a newer version than this one.
  bool get updateAvailable {
    final latest = _licence?.latestVersion;
    return latest != null &&
        compareVersions(latest, AppConstants.appVersion) > 0;
  }

  String get deviceId {
    final existing = _prefs.getString(_kDeviceId);
    if (existing != null) return existing;
    final r = Random.secure();
    final id = List.generate(
      16,
      (_) => r.nextInt(256),
    ).map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    _prefs.setString(_kDeviceId, id);
    return id;
  }

  static String get platformName =>
      kIsWeb ? 'web' : defaultTargetPlatform.name.toLowerCase();

  /// Loads the cached licence. Fast and offline; call once at startup.
  void load() {
    if (!_enabled) return;
    final raw = _prefs.getString(_kLicence);
    if (raw != null) {
      try {
        _licence = Licence.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      } on Object {
        _licence = null;
      }
    }
  }

  Map<String, dynamic> _deviceInfo() => {
    'device_id': deviceId,
    'platform': platformName,
    'version': AppConstants.appVersion,
  };

  Future<void> _save(Map<String, dynamic> json) async {
    _licence = Licence.fromJson(json);
    // Trust the server's clock over the device's.
    final serverTime = (json['server_time'] as num?)?.toInt();
    if (serverTime != null && serverTime > (_prefs.getInt(_kLatestTime) ?? 0)) {
      await _prefs.setInt(_kLatestTime, serverTime);
    }
    await _prefs.setString(_kLicence, jsonEncode(_licence!.toJson()));
    notifyListeners();
  }

  /// First run: tells the server who is using AtlasIMS and starts the trial.
  /// Registering again with the same email keeps its existing trial or
  /// paid expiry, so reinstalling never resets anything.
  Future<void> register({
    required String name,
    required String shop,
    required String phone,
    required String email,
    String address = '',
  }) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        '/v1/register',
        data: {
          'name': name.trim(),
          'shop': shop.trim(),
          'phone': phone.trim(),
          'email': email.trim().toLowerCase(),
          'address': address.trim(),
          ..._deviceInfo(),
        },
      );
      await _save(res.data!);
    } on DioException catch (e) {
      final msg = e.response?.data is Map
          ? (e.response!.data as Map)['error'] as String?
          : null;
      throw LicenceException(
        msg ??
            "Couldn't reach the AtlasIMS server. Check your internet "
                'connection and try again.',
      );
    }
  }

  /// Asks the server for the current licence. Silent when offline: the
  /// cached licence keeps working until it expires.
  Future<void> refresh() async {
    final l = _licence;
    if (!_enabled || l == null || _checking) return;
    _checking = true;
    notifyListeners();
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        '/v1/check',
        data: {'email': l.email, ..._deviceInfo()},
      );
      await _save(res.data!);
      _lastChecked = _clock();
      _lastCheckFailed = false;
    } on DioException catch (e) {
      _lastCheckFailed = e.response == null;
      // The server no longer knows this email: register it again with the
      // details we already have rather than locking the shop out.
      if (e.response?.statusCode == 404) {
        try {
          await register(
            name: l.name,
            shop: l.shop,
            phone: l.phone,
            email: l.email,
          );
        } on LicenceException {
          // Stay on the cached licence.
        }
      }
    } finally {
      _checking = false;
      notifyListeners();
    }
  }
}

/// Compares dotted versions like `1.2.10` and `1.2.9`: >0 if [a] is newer.
int compareVersions(String a, String b) {
  List<int> parts(String v) => v
      .split('+')
      .first
      .split('.')
      .map((p) => int.tryParse(p.trim()) ?? 0)
      .toList();
  final x = parts(a), y = parts(b);
  for (var i = 0; i < max(x.length, y.length); i++) {
    final d = (i < x.length ? x[i] : 0) - (i < y.length ? y[i] : 0);
    if (d != 0) return d;
  }
  return 0;
}
