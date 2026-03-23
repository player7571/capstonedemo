import 'package:flutter/material.dart';

import '../core/services/app_bootstrap_service.dart';
import '../core/widgets/loading_view.dart';
import 'router.dart';
import 'theme.dart';

class CapstoneDemoApp extends StatefulWidget {
  const CapstoneDemoApp({
    super.key,
    this.bootstrapFuture,
  });

  final Future<AppBootstrapResult>? bootstrapFuture;

  @override
  State<CapstoneDemoApp> createState() => _CapstoneDemoAppState();
}

class _CapstoneDemoAppState extends State<CapstoneDemoApp> {
  late final Future<AppBootstrapResult> _bootstrapFuture;

  @override
  void initState() {
    super.initState();
    _bootstrapFuture =
        widget.bootstrapFuture ?? const AppBootstrapService().initialize();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Life Archive',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: FutureBuilder<AppBootstrapResult>(
        future: _bootstrapFuture,
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Scaffold(
              body: LoadingView(message: '앱을 준비하는 중입니다...'),
            );
          }

          final result = snapshot.data!;
          if (result.isReady) {
            return AppRouter.buildHome();
          }

          return AppRouter.buildFirebaseSetup(
            errorMessage: result.errorMessage,
          );
        },
      ),
    );
  }
}
