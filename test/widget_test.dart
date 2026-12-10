import 'package:flutter_test/flutter_test.dart';
import 'package:tv_remote_app/main.dart';

void main() {
  testWidgets('MiTvRemoteAppV15 smoke test renders Thai UI', (WidgetTester tester) async {
    await tester.pumpWidget(const MiTvRemoteAppV15());
    await tester.pump();
    expect(find.text('แอพ'), findsOneWidget);
  });
}
