import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tv_remote_app/main.dart';

void main() {
  testWidgets('MiTvRemoteAppV11 smoke test renders Thai UI', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    const irChannel = MethodChannel('tv_remote/ir');
    const discoveryChannel = MethodChannel('tv_remote/discovery');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(irChannel, (call) async => false);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(discoveryChannel, (call) async => <dynamic>[]);
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(irChannel, null);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(discoveryChannel, null);
    });

    await tester.pumpWidget(const MiTvRemoteAppV11());
    await tester.pumpAndSettle();

    expect(find.text('รีโมททีวี'), findsOneWidget);
    expect(find.text('ตกลง'), findsOneWidget);
    expect(find.text('แอพ'), findsOneWidget);
  });
}
