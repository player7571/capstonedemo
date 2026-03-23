import 'package:flutter/material.dart';

import '../features/app_setup/presentation/firebase_setup_screen.dart';
import '../features/auth/presentation/auth_gate.dart';

class AppRouter {
  const AppRouter._();

  static Widget buildHome() {
    return const AuthGate();
  }

  static Widget buildFirebaseSetup({String? errorMessage}) {
    return FirebaseSetupScreen(errorMessage: errorMessage);
  }
}
