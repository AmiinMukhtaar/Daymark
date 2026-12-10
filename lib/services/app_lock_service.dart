import 'dart:convert';
import 'dart:math' as math;

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A PIN (and optionally fingerprint or face) lock for the whole app.
/// The PIN is never stored: only a salted hash of it.
class AppLock extends ChangeNotifier {
  late SharedPreferences _prefs;

  bool _enabled = false;
  bool _biometric = false;
  String? _hash;
  String? _salt;

  /// True while the lock screen should cover the app.
  bool locked = false;

  bool get enabled => _enabled;
  bool get biometric => _biometric;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();

    _hash = _prefs.getString('lock_hash');
    _salt = _prefs.getString('lock_salt');
    _enabled = (_prefs.getBool('lock_enabled') ?? false) && _hash != null;
    _biometric = _prefs.getBool('lock_biometric') ?? false;

    // Opening the app while the lock is on starts locked.
    locked = _enabled;
  }

  String _hashPin(String pin, String salt) =>
      sha256.convert(utf8.encode('$salt:$pin')).toString();

  bool verify(String pin) =>
      _hash != null && _salt != null && _hashPin(pin, _salt!) == _hash;

  Future<void> setPin(String pin) async {
    final rnd = math.Random.secure();
    _salt = base64UrlEncode(List<int>.generate(16, (_) => rnd.nextInt(256)));
    _hash = _hashPin(pin, _salt!);
    _enabled = true;

    await _prefs.setString('lock_hash', _hash!);
    await _prefs.setString('lock_salt', _salt!);
    await _prefs.setBool('lock_enabled', true);
    notifyListeners();
  }

  Future<void> disable() async {
    _enabled = false;
    _biometric = false;
    _hash = null;
    _salt = null;
    locked = false;

    await _prefs.remove('lock_hash');
    await _prefs.remove('lock_salt');
    await _prefs.setBool('lock_enabled', false);
    await _prefs.setBool('lock_biometric', false);
    notifyListeners();
  }

  Future<void> setBiometric(bool value) async {
    _biometric = value;
    await _prefs.setBool('lock_biometric', value);
    notifyListeners();
  }

  void lock() {
    if (!_enabled || locked) return;
    locked = true;
    notifyListeners();
  }

  void unlock() {
    if (!locked) return;
    locked = false;
    notifyListeners();
  }

  /// Can this phone unlock with a fingerprint or face?
  Future<bool> biometricsAvailable() async {
    if (kIsWeb) return false;

    try {
      final auth = LocalAuthentication();
      final supported =
          await auth.isDeviceSupported() && await auth.canCheckBiometrics;
      if (!supported) return false;

      final enrolled = await auth.getAvailableBiometrics();
      return enrolled.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  /// Asks for a fingerprint or face. Returns true when it matches.
  Future<bool> authenticateBiometric(String reason) async {
    try {
      return await LocalAuthentication().authenticate(
        localizedReason: reason,
        biometricOnly: true,
        persistAcrossBackgrounding: true,
      );
    } on LocalAuthException {
      return false;
    } on PlatformException {
      return false;
    } catch (_) {
      return false;
    }
  }
}

final AppLock appLock = AppLock();
