import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:aegis_net/src/bridge/aegis_bridge.dart';
import 'package:aegis_net/src/i18n/app_strings.dart';
import 'package:aegis_net/src/providers/vpn_provider.dart';

const _channel = MethodChannel('com.aegisnet/vpn');

/// An app added to or taken off the split-tunneling list while protection is
/// on: the service keeps the list it built the tunnel with, so it is sent the
/// new one and rebuilds the tunnel in place. A stop followed by a start could
/// lose the start to the service's own shutdown and leave protection off.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final calls = <MethodCall>[];

  setUp(() {
    AppStrings.lang = 'en';
    SharedPreferences.setMockInitialValues({});
    AegisBridge.debugResetEngine();
    calls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, (call) async {
      calls.add(call);
      switch (call.method) {
        case 'startVpn':
        case 'stopVpn':
        case 'resumeVpn':
          return true;
        case 'getVpnDiagnostics':
          return <String, dynamic>{'sdkInt': 34};
      }
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, null);
  });

  List<String> methods() =>
      calls.map((c) => c.method).where((m) => m.endsWith('Vpn')).toList();

  List<String> lastSentList() => List<String>.from((calls
      .lastWhere((c) => c.method == 'resumeVpn')
      .arguments as Map)['bypassApps'] as List);

  test('taking an app off the list while protected sends the new list',
      () async {
    SharedPreferences.setMockInitialValues({
      'bypass_apps': ['com.example.bank', 'com.example.chat'],
    });
    final vpn = VpnProvider(enableSimulation: false);
    addTearDown(vpn.dispose);
    await vpn.ready;
    await vpn.toggleVpn();
    calls.clear();

    vpn.removeBypassApp('com.example.bank');
    await pumpEventQueue();

    expect(methods(), ['resumeVpn']);
    expect(lastSentList(), ['com.example.chat']);
    expect(vpn.isVpnActive, isTrue);
  });

  test('adding an app while protected sends the new list', () async {
    final vpn = VpnProvider(enableSimulation: false);
    addTearDown(vpn.dispose);
    await vpn.ready;
    await vpn.toggleVpn();
    calls.clear();

    vpn.addBypassApp('com.example.bank');
    await pumpEventQueue();

    expect(methods(), ['resumeVpn']);
    expect(lastSentList(), ['com.example.bank']);
  });

  test('two edits in a row leave the service on the last list', () async {
    final vpn = VpnProvider(enableSimulation: false);
    addTearDown(vpn.dispose);
    await vpn.ready;
    await vpn.toggleVpn();
    calls.clear();

    vpn.addBypassApp('com.example.bank');
    vpn.removeBypassApp('com.example.bank');
    await pumpEventQueue();

    expect(lastSentList(), isEmpty);
  });

  test('with the VPN off or paused the list is only saved', () async {
    final vpn = VpnProvider(enableSimulation: false);
    addTearDown(vpn.dispose);
    await vpn.ready;
    vpn.addBypassApp('com.example.bank');
    await pumpEventQueue();
    expect(methods(), isEmpty);

    await vpn.toggleVpn();
    await vpn.pauseProtection(const Duration(minutes: 5));
    calls.clear();
    vpn.removeBypassApp('com.example.bank');
    await pumpEventQueue();
    expect(methods(), isEmpty);

    // The pause ends with the list as it is now.
    await vpn.resumeProtection();
    expect(lastSentList(), isEmpty);
  });
}
