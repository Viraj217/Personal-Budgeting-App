import 'package:local_auth/local_auth.dart';

class AuthService {
  AuthService._();

  static final _auth = LocalAuthentication();

  /// Returns true if authentication succeeded, false if failed or cancelled.
  /// If device has no lock configured, always returns true.
  static Future<bool> authenticate() async {
    try {
      final canAuth = await _auth.canCheckBiometrics || await _auth.isDeviceSupported();
      if (!canAuth) return true; // Device has no lock — let through

      return await _auth.authenticate(
        localizedReason: 'Unlock your Budget App',
        options: const AuthenticationOptions(
          biometricOnly: false, // CRITICAL: allows PIN/pattern fallback
          stickyAuth: true,     // Persist auth prompt if app goes background
        ),
      );
    } catch (_) {
      return false;
    }
  }

  /// Check if device supports any form of authentication.
  static Future<bool> isDeviceSecure() async {
    return await _auth.isDeviceSupported();
  }
}
