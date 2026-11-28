import 'package:flutter_test/flutter_test.dart';
import 'package:tgfm_music_library/core/install_device.dart';
import 'package:tgfm_music_library/core/pwa_install.dart';

PwaStatus _status(PwaPlatform platform, {bool standalone = false}) => PwaStatus(
      supported: true,
      standalone: standalone,
      installedHere: false,
      canPrompt: false,
      platform: platform,
    );

void main() {
  test('classifies browsers from the user agent', () {
    const iphoneSafari =
        'Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1';
    const androidChrome =
        'Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36';
    const samsung =
        'Mozilla/5.0 (Linux; Android 14; SM-S918B) AppleWebKit/537.36 (KHTML, like Gecko) SamsungBrowser/23.0 Chrome/115.0.0.0 Mobile Safari/537.36';
    const messengerIos =
        'Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Mobile/15E148 [FBAN/MessengerForiOS;FBAV/440.0]';
    const androidWebView =
        'Mozilla/5.0 (Linux; Android 14; Pixel 8; wv) AppleWebKit/537.36 (KHTML, like Gecko) Version/4.0 Chrome/120.0.0.0 Mobile Safari/537.36';

    expect(classifyDevice(iphoneSafari, DeviceOs.ios).label, 'iPhone · Safari');
    expect(classifyDevice(androidChrome, DeviceOs.android).label, 'Android · Chrome');
    expect(classifyDevice(samsung, DeviceOs.android).browser, DeviceBrowser.samsung);
    expect(classifyDevice(messengerIos, DeviceOs.ios).label, 'Messenger on iPhone');
    expect(classifyDevice(androidWebView, DeviceOs.android).label, 'this app on Android');
  });

  test('only phone browser tabs must install', () {
    expect(mustInstall(_status(PwaPlatform.ios)), isTrue);
    expect(mustInstall(_status(PwaPlatform.android)), isTrue);
    expect(mustInstall(_status(PwaPlatform.android, standalone: true)), isFalse);
    expect(mustInstall(_status(PwaPlatform.desktop)), isFalse);
    expect(mustInstall(_status(PwaPlatform.macSafari)), isFalse);
    expect(mustInstall(PwaStatus.unsupported), isFalse);
  });
}
