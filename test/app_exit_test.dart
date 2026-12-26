import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:play_music_app/core/app_exit.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('resonar/system');

  void mockNative(Future<Object?>? Function(MethodCall call)? handler) =>
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, handler);

  tearDown(() => mockNative(null));

  test('termina el proceso aunque no haya lado nativo (sin pantalla)', () async {
    final codes = <int>[];
    AppExit.exitProcess = codes.add;
    await AppExit.close();
    expect(codes, [0]);
  });

  test('avisa al lado nativo y termina el proceso', () async {
    final calls = <String>[];
    mockNative((call) async {
      calls.add(call.method);
      return true;
    });
    final codes = <int>[];
    AppExit.exitProcess = codes.add;
    await AppExit.close();
    expect(calls, ['closeApp']);
    expect(codes, [0]);
  });

  test('si el lado nativo falla o no contesta, igual termina', () async {
    mockNative((call) => Future<Object?>.delayed(const Duration(seconds: 2)));
    final codes = <int>[];
    AppExit.exitProcess = codes.add;
    await AppExit.close();
    expect(codes, [0]);
  });
}
