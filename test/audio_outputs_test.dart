import 'package:flutter_test/flutter_test.dart';
import 'package:play_music_app/core/audio_outputs.dart';

void main() {
  group('isAutoPlayDevice', () {
    test('auriculares y parlantes bluetooth, con cable o USB: sí', () {
      for (final type in [
        'wiredHeadset',
        'wiredHeadphones',
        'bluetoothA2dp',
        'usbHeadset',
        'bleHeadset',
        'bleSpeaker',
        'hearingAid',
      ]) {
        expect(isAutoPlayDevice(type), isTrue, reason: type);
      }
    });

    test('lo que aparece solo o por otro motivo: no', () {
      for (final type in [
        'bluetoothSco', // el canal de llamadas, aparece al grabar un audio
        'hdmi',
        'usbAccessory',
        'dock',
        'remoteSubmix',
        'telephony',
        'ip',
        'bus',
      ]) {
        expect(isAutoPlayDevice(type), isFalse, reason: type);
      }
    });
  });
}
