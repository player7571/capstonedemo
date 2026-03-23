import 'package:capstonedemo/app/app.dart';
import 'package:capstonedemo/core/services/app_bootstrap_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('setup screen is shown when firebase is unavailable',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      CapstoneDemoApp(
        bootstrapFuture: Future<AppBootstrapResult>.value(
          const AppBootstrapResult.failure('Firebase not configured'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Firebase 설정이 아직 연결되지 않았습니다.'), findsOneWidget);
  });
}
