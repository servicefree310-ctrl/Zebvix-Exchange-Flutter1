import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'biometric_service.dart';
import '../storage/secure_storage.dart';

// ─── Lock state ──────────────────────────────────────────────
enum AppLockState { unlocked, locked, authenticating, lockedOut }

class AppLockNotifier extends StateNotifier<AppLockState> {
  final BiometricService _biometricService;
  final SecureStorage _storage;

  static const _backgroundThresholdSecs = 30; // lock after 30s in background
  DateTime? _backgroundedAt;
  Timer? _autoLockTimer;

  AppLockNotifier(this._biometricService, this._storage)
      : super(AppLockState.locked);

  // ─── App lifecycle ────────────────────────────────────────
  void onAppResumed() {
    _autoLockTimer?.cancel();
    final backgrounded = _backgroundedAt;
    if (backgrounded != null) {
      final elapsed = DateTime.now().difference(backgrounded).inSeconds;
      if (elapsed >= _backgroundThresholdSecs) {
        state = AppLockState.locked;
      }
    }
    _backgroundedAt = null;
  }

  void onAppPaused() {
    _backgroundedAt = DateTime.now();
    // Start auto-lock timer
    _autoLockTimer = Timer(
      const Duration(seconds: _backgroundThresholdSecs),
      () => state = AppLockState.locked,
    );
  }

  void onAppDetached() {
    state = AppLockState.locked;
  }

  // ─── Unlock ───────────────────────────────────────────────
  Future<BiometricResult> unlock() async {
    if (state == AppLockState.authenticating) {
      return BiometricResult.failure(ZebBiometricError.unknown, 'Already authenticating');
    }

    // Check if lockout applies
    if (await _biometricService.isLockedOut()) {
      state = AppLockState.lockedOut;
      final rem = await _biometricService.lockoutRemaining();
      return BiometricResult.failure(
        ZebBiometricError.lockedOut,
        'Locked out for ${rem?.inSeconds ?? 0}s',
      );
    }

    state = AppLockState.authenticating;

    final result = await _biometricService.authenticate(
      reason: 'Unlock Zebvix Exchange',
      biometricOnly: false,
      stickyAuth: true,
    );

    if (result.success) {
      state = AppLockState.unlocked;
    } else if (result.error == ZebBiometricError.lockedOut ||
        result.error == ZebBiometricError.permanentlyLockedOut) {
      state = AppLockState.lockedOut;
    } else {
      state = AppLockState.locked;
    }

    return result;
  }

  // ─── Lock immediately ─────────────────────────────────────
  void lockNow() {
    _autoLockTimer?.cancel();
    state = AppLockState.locked;
  }

  // ─── Skip lock (for first setup / no biometric ────────────
  void skipLock() {
    state = AppLockState.unlocked;
  }

  @override
  void dispose() {
    _autoLockTimer?.cancel();
    super.dispose();
  }
}

// ─── Provider ────────────────────────────────────────────────
final appLockProvider =
    StateNotifierProvider<AppLockNotifier, AppLockState>((ref) {
  return AppLockNotifier(
    ref.read(biometricServiceProvider),
    ref.read(secureStorageProvider),
  );
});
