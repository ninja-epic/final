import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';
import 'package:local_auth/error_codes.dart' as auth_error;

final authLockServiceProvider = Provider<AuthLockService>((ref) {
  return AuthLockService();
});

class AuthLockService {
  final LocalAuthentication _auth = LocalAuthentication();

  Future<bool> isBiometricsAvailable() async {
    try {
      final canAuthenticateWithBiometrics = await _auth.canCheckBiometrics;
      final canAuthenticate = canAuthenticateWithBiometrics || await _auth.isDeviceSupported();
      return canAuthenticate;
    } on PlatformException catch (e) {
      print('Biometrics check error: $e');
      return false;
    }
  }

  Future<bool> authenticate() async {
    final available = await isBiometricsAvailable();
    if (!available) return true; // Fail open if biometrics not supported

    try {
      final didAuthenticate = await _auth.authenticate(
        localizedReason: 'Please authenticate to access GeminiChat AI',
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: false,
        ),
      );
      return didAuthenticate;
    } on PlatformException catch (e) {
      if (e.code == auth_error.notEnrolled) {
        // Device doesn't have biometrics enrolled
        return true; 
      }
      return false;
    }
  }
}
