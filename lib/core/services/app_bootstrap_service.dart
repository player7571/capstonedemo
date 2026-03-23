import 'package:firebase_core/firebase_core.dart';

class AppBootstrapResult {
  const AppBootstrapResult._({
    required this.isReady,
    this.errorMessage,
  });

  const AppBootstrapResult.ready()
      : this._(
          isReady: true,
        );

  const AppBootstrapResult.failure(String message)
      : this._(
          isReady: false,
          errorMessage: message,
        );

  final bool isReady;
  final String? errorMessage;
}

class AppBootstrapService {
  const AppBootstrapService();

  Future<AppBootstrapResult> initialize() async {
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      return const AppBootstrapResult.ready();
    } on FirebaseException catch (error) {
      return AppBootstrapResult.failure(
        'Firebase 초기화에 실패했습니다. ${error.message ?? error.code}',
      );
    } catch (error) {
      return AppBootstrapResult.failure(
        'Firebase 설정이 아직 연결되지 않았습니다. ${error.runtimeType}',
      );
    }
  }
}
