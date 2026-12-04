import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msgpack_dart/msgpack_dart.dart';
import 'package:remote_shutdown_desktop/core/network/protocol.dart';
import 'package:remote_shutdown_desktop/core/theme/app_theme.dart';
import 'package:remote_shutdown_desktop/screens/mouse/widgets/mouse_header.dart';

void main() {
  test('Protocol.encode encodes Command.reboot with 0x08 and empty map', () {
    final encoded = Protocol.encode(Command.reboot);

    expect(encoded.first, 0x08);
    expect(deserialize(encoded.sublist(1)), isEmpty);
  });

  testWidgets('MouseHeader shows Reboot and Shut down buttons and fires onReboot',
      (tester) async {
    var rebootCalls = 0;
    var shutdownCalls = 0;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: MouseHeader(
            address: '192.168.1.10',
            onBack: () {},
            onReboot: () => rebootCalls++,
            onShutdown: () => shutdownCalls++,
          ),
        ),
      ),
    );

    final rebootButton = find.byIcon(Icons.restart_alt_rounded);
    final shutdownButton = find.byIcon(Icons.power_settings_new_rounded);

    expect(rebootButton, findsOneWidget);
    expect(shutdownButton, findsOneWidget);
    expect(find.byTooltip('Reboot'), findsOneWidget);
    expect(find.byTooltip('Shut down'), findsOneWidget);

    await tester.tap(rebootButton);
    await tester.pump();

    expect(rebootCalls, 1);
    expect(shutdownCalls, 0);
  });
}
