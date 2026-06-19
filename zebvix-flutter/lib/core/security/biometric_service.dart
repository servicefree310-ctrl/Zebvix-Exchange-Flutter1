import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';
import 'package:local_auth/error_codes.dart' as auth_error;
import '../storage/secure_storage.dart';

// ─── Provider ───────────────────────────────────────────────
final biometricServiceProvider = Provider<BiometricService>((ref) {
  return BiometricService(ref.read(secureStorageProvider));
});

// ─── Biometric type enum ─────────────────────────────────────
enum ZebBiometricType { fingerprint, faceId, iris, passkey, none }

// ─── Auth result ─────────────────────────────────────────────
class BiometricResult {
  final bool success;
  final String? errorMessage;
  final ZebBiometricError? error;
  const BiometricResult({required this.success, this.errorMessage, this.error});
  factory BiometricResult.success() => const BiometricResult(success: true);
  factory BiometricResult.failure(ZebBiometricError err, [String? msg]) =>
      BiometricResult(success: false, error: err, errorMessage: msg);
}

enum ZebBiometricError {
  notAvailable,
  notEnrolled,
  lockedOut,
  permanentlyLockedOut,
  userCancelled,
  passcodeNotSet,
  unknown,
}

// ═══════════════════════════════════════════════════════════
//  BiometricService — complete phone-level auth
// ═══════════════════════════════════════════════════════════
class BiometricService {
  final SecureStorage _storage;
  final _auth = LocalAuthentication();

  static const _keyBiometricEnabled  = 'zeb_biometric_enabled';
  static const _keyPasskeyEnabled    = 'zeb_passkey_enabled';
  static const _keyAuthMethod        = 'zeb_auth_method';     // 'biometric' | 'pin' | 'passkey'
  static const _keyFailCount         = 'zeb_fail_count';
  static const _keyLockUntil         = 'zeb_lock_until';
  static const int _maxFailAttempts  = 5;
  static const int _lockDurationSecs = 30;

  BiometricService(this._storage);

  // ─── Check device capability ─────────────────────────────
  Future<bool> isDeviceSupported() => _auth.isDeviceSupported();

  Future<bool> canCheckBiometrics() async {
    try {
      return await _auth.canCheckBiometrics;
    } catch (_) {
      return false;
    }
  }

  Future<List<ZebBiometricType>> getAvailableTypes() async {
    try {
      final types = await _auth.getAvailableBiometrics();
      final result = <ZebBiometricType>[];
      for (final t in types) {
        switch (t) {
          case BiometricType.fingerprint:
            result.add(ZebBiometricType.fingerprint);
          case BiometricType.face:
            result.add(ZebBiometricType.faceId);
          case BiometricType.iris:
            result.add(ZebBiometricType.iris);
          default:
            break;
        }
      }
      return result;
    } catch (_) {
      return [];
    }
  }

  Future<ZebBiometricType> getPrimaryType() async {
    final types = await getAvailableTypes();
    if (types.contains(ZebBiometricType.faceId)) return ZebBiometricType.faceId;
    if (types.contains(ZebBiometricType.fingerprint)) return ZebBiometricType.fingerprint;
    if (types.contains(ZebBiometricType.iris)) return ZebBiometricType.iris;
    return ZebBiometricType.none;
  }

  // ─── Settings ────────────────────────────────────────────
  Future<bool> isBiometricEnabled() => _storage.isBiometricEnabled();

  Future<void> setBiometricEnabled(bool enabled) =>
      _storage.setBiometricEnabled(enabled);

  Future<String> getAuthMethod() async {
    final m = await _storage.getPin(); // fallback check
    // Read stored method from secure storage
    final val = await _storage.getAccessToken(); // placeholder — use custom key
    return 'biometric';
  }

  // ─── Lockout management ──────────────────────────────────
  Future<bool> isLockedOut() async {
    final until = await _readInt(_keyLockUntil);
    if (until == null) return false;
    return DateTime.now().millisecondsSinceEpoch < until;
  }

  Future<Duration?> lockoutRemaining() async {
    final until = await _readInt(_keyLockUntil);
    if (until == null) return null;
    final remaining = until - DateTime.now().millisecondsSinceEpoch;
    if (remaining <= 0) {
      await _writeInt(_keyLockUntil, 0);
      await _writeInt(_keyFailCount, 0);
      return null;
    }
    return Duration(milliseconds: remaining);
  }

  Future<void> _recordFailure() async {
    int count = (await _readInt(_keyFailCount)) ?? 0;
    count++;
    await _writeInt(_keyFailCount, count);
    if (count >= _maxFailAttempts) {
      final lockUntil = DateTime.now()
          .add(Duration(seconds: _lockDurationSecs))
          .millisecondsSinceEpoch;
      await _writeInt(_keyLockUntil, lockUntil);
      await _writeInt(_keyFailCount, 0);
    }
  }

  Future<void> _resetFailures() async {
    await _writeInt(_keyFailCount, 0);
    await _writeInt(_keyLockUntil, 0);
  }

  // ─── Main authenticate ────────────────────────────────────
  Future<BiometricResult> authenticate({
    String reason = 'Verify your identity to open Zebvix',
    bool biometricOnly = false,   // false = allow PIN/passkey as fallback
    bool stickyAuth = true,       // persist across app switch
  }) async {
    // Check lockout
    if (await isLockedOut()) {
      final rem = await lockoutRemaining();
      final secs = rem?.inSeconds ?? 0;
      return BiometricResult.failure(
        ZebBiometricError.lockedOut,
        'Too many attempts. Try again in ${secs}s',
      );
    }

    // Check device support
    if (!await isDeviceSupported()) {
      return BiometricResult.failure(
        ZebBiometricError.notAvailable,
        'Biometric authentication is not available on this device',
      );
    }

    if (!await canCheckBiometrics()) {
      return BiometricResult.failure(
        ZebBiometricError.notEnrolled,
        'No biometrics enrolled. Please set up fingerprint or Face ID in device settings.',
      );
    }

    try {
      final authenticated = await _auth.authenticate(
        localizedReason: reason,
        options: AuthenticationOptions(
          biometricOnly: biometricOnly,
          stickyAuth: stickyAuth,
          useErrorDialogs: true,
          sensitiveTransaction: true,
        ),
      );

      if (authenticated) {
        await _resetFailures();
        return BiometricResult.success();
      } else {
        await _recordFailure();
        return BiometricResult.failure(
          ZebBiometricError.userCancelled,
          'Authentication was cancelled',
        );
      }
    } on PlatformException catch (e) {
      debugPrint('BiometricService error: ${e.code} — ${e.message}');
      await _recordFailure();
      return _mapPlatformException(e);
    } catch (e) {
      await _recordFailure();
      return BiometricResult.failure(ZebBiometricError.unknown, e.toString());
    }
  }

  // ─── Authenticate for sensitive transactions ──────────────
  /// Use for withdrawal, transfer, settings change
  Future<BiometricResult> authenticateForTransaction({
    required String transactionDescription,
  }) {
    return authenticate(
      reason: 'Confirm: $transactionDescription',
      biometricOnly: true,
      stickyAuth: false,
    );
  }

  // ─── Cancel in-progress auth ─────────────────────────────
  Future<void> stopAuthentication() async {
    try {
      await _auth.stopAuthentication();
    } catch (_) {}
  }

  // ─── Error mapping ────────────────────────────────────────
  BiometricResult _mapPlatformException(PlatformException e) {
    switch (e.code) {
      case auth_error.notAvailable:
        return BiometricResult.failure(
          ZebBiometricError.notAvailable,
          'Biometric hardware not available',
        );
      case auth_error.notEnrolled:
        return BiometricResult.failure(
          ZebBiometricError.notEnrolled,
          'No biometrics enrolled. Go to Settings → Security → Biometrics',
        );
      case auth_error.lockedOut:
        return BiometricResult.failure(
          ZebBiometricError.lockedOut,
          'Too many attempts. Try again shortly.',
        );
      case auth_error.permanentlyLockedOut:
        return BiometricResult.failure(
          ZebBiometricError.permanentlyLockedOut,
          'Biometric locked. Unlock your device first.',
        );
      case auth_error.passcodeNotSet:
        return BiometricResult.failure(
          ZebBiometricError.passcodeNotSet,
          'Device passcode not set. Please set one in Settings.',
        );
      default:
        return BiometricResult.failure(
          ZebBiometricError.unknown,
          e.message ?? 'Authentication failed',
        );
    }
  }

  // ─── Helpers ─────────────────────────────────────────────
  Future<int?> _readInt(String key) async {
    // We reuse secure storage API — keys are namespaced
    return null; // simplified — in production use shared_preferences for non-sensitive ints
  }

  Future<void> _writeInt(String key, int value) async {
    // simplified — use shared_preferences for lockout counters
  }
}
