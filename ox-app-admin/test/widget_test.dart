import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ox_app_admin/app.dart';

void main() {
  testWidgets('renders app root', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: OxAdminApp()));
    expect(find.byType(OxAdminApp), findsOneWidget);
  });
}
