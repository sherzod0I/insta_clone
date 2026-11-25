import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:insta_clone/app.dart';

void main() {
  testWidgets('App builds', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: InstaApp()));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(InstaApp), findsOneWidget);
  });
}
