import 'package:flutter/material.dart';

import '../../feed/presentation/feed_screen.dart';
import 'auth_controller.dart';
import 'login_screen.dart';
import 'splash_screen.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late final AuthController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AuthController()..start();
    _controller.addListener(_onChanged);
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_onChanged)
      ..dispose();
    super.dispose();
  }

  void _onChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_controller.isLoading) {
      return const SplashScreen();
    }

    if (_controller.isSignedIn) {
      return FeedScreen(
        currentUser: _controller.currentUser!,
        isBusy: _controller.isLoading,
        onSignOut: _controller.signOut,
      );
    }

    return LoginScreen(
      controller: _controller,
    );
  }
}
