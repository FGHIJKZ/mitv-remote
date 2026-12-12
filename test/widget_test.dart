import 'package:flutter_test/flutter_test.dart';
import 'package:tv_remote_app/main.dart';

void main() {
  testWidgets('MiTvRemoteAppV16 smoke test renders Thai UI', (WidgetTester tester) async {
    await tester.pumpWidget(const MiTvRemoteAppV16());
    await tester.pump();
    expect(find.text('แอพ'), findsOneWidget);
  });
}
