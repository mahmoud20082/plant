import 'package:flutter_test/flutter_test.dart';
import 'package:farm_mind/main.dart';

void main() {
  testWidgets('opens the sign-in screen after the splash screen', (
    tester,
  ) async {
    await tester.pumpWidget(const FarmMindApp());
    await tester.pump(const Duration(milliseconds: 950));
    await tester.pumpAndSettle();

    expect(find.text('Sign in'), findsOneWidget);
    expect(find.text('Welcome back'), findsOneWidget);
  });
}
