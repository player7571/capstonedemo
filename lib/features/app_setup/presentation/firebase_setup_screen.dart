import 'package:flutter/material.dart';

class FirebaseSetupScreen extends StatelessWidget {
  const FirebaseSetupScreen({
    super.key,
    this.errorMessage,
  });

  final String? errorMessage;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Firebase 설정 필요')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            'Firebase 설정이 아직 연결되지 않았습니다.',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 12),
          const Text(
            '현재 앱 구조와 인증 흐름은 준비되어 있지만, 실제 로그인과 데이터 저장을 위해 Firebase 프로젝트 연결이 먼저 필요합니다.',
          ),
          if (errorMessage != null) ...[
            const SizedBox(height: 16),
            Text(
              errorMessage!,
              style: TextStyle(
                color: Theme.of(context).colorScheme.error,
              ),
            ),
          ],
          const SizedBox(height: 24),
          const _StepCard(
            title: '1. Firebase 프로젝트 생성',
            description: 'Authentication, Firestore, Functions를 사용할 프로젝트를 준비합니다.',
          ),
          const _StepCard(
            title: '2. Android 설정 파일 추가',
            description: 'google-services.json 파일을 android/app/ 아래에 넣습니다.',
          ),
          const _StepCard(
            title: '3. iOS 설정 파일 추가',
            description: 'GoogleService-Info.plist 파일을 ios/Runner/ 아래에 넣습니다.',
          ),
          const _StepCard(
            title: '4. Firebase 기능 활성화',
            description: '이메일/비밀번호 로그인, Cloud Firestore, Cloud Functions를 콘솔에서 켭니다.',
          ),
          const SizedBox(height: 12),
          const Text(
            '설정이 끝나면 앱을 다시 실행하면 로그인 화면으로 진입합니다.',
          ),
        ],
      ),
    );
  }
}

class _StepCard extends StatelessWidget {
  const _StepCard({
    required this.title,
    required this.description,
  });

  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        title: Text(title),
        subtitle: Text(description),
      ),
    );
  }
}
