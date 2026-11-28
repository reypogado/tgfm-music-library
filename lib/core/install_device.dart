// Which phone and browser the web app is open in, so the install screen can
// show steps that match what's on screen (ported from DC Coop). The install
// state itself comes from pwa_install.dart.
import 'pwa_install.dart';

enum DeviceOs { ios, android, desktop }

enum DeviceBrowser { safari, chrome, samsung, firefox, edge, inApp, other }

class Device {
  final DeviceOs os;
  final DeviceBrowser browser;

  /// e.g. "Messenger", for in-app browsers.
  final String? inApp;

  const Device(this.os, this.browser, [this.inApp]);

  bool get isInApp => browser == DeviceBrowser.inApp;

  /// "iPhone · Safari", "Android · Chrome", "Messenger on iPhone".
  String get label {
    final osName = switch (os) {
      DeviceOs.ios => 'iPhone',
      DeviceOs.android => 'Android',
      DeviceOs.desktop => 'Computer',
    };
    final browserName = switch (browser) {
      DeviceBrowser.safari => 'Safari',
      DeviceBrowser.chrome => 'Chrome',
      DeviceBrowser.samsung => 'Samsung Internet',
      DeviceBrowser.firefox => 'Firefox',
      DeviceBrowser.edge => 'Edge',
      DeviceBrowser.inApp => 'app browser',
      DeviceBrowser.other => 'browser',
    };
    return isInApp ? '$inApp on $osName' : '$osName · $browserName';
  }
}

final _inAppBrowsers = <(RegExp, String)>[
  (RegExp(r'Messenger|MessengerForiOS|FB_IAB.*MESSENGER|\bOrca\b', caseSensitive: false), 'Messenger'),
  (RegExp(r'FBAN|FBAV|FB_IAB|FB4A', caseSensitive: false), 'Facebook'),
  (RegExp(r'Instagram', caseSensitive: false), 'Instagram'),
  (RegExp(r'musical_ly|TikTok|BytedanceWebview', caseSensitive: false), 'TikTok'),
  (RegExp(r'\bLine/', caseSensitive: false), 'LINE'),
  (RegExp(r'Viber', caseSensitive: false), 'Viber'),
];

bool _has(String ua, String pattern) =>
    RegExp(pattern, caseSensitive: false).hasMatch(ua);

/// The browser, from the user agent. [os] comes from [PwaStatus.platform].
Device classifyDevice(String ua, DeviceOs os) {
  for (final (re, name) in _inAppBrowsers) {
    if (re.hasMatch(ua)) return Device(os, DeviceBrowser.inApp, name);
  }
  // Android WebViews (other apps' built-in browsers) say "; wv)".
  if (os == DeviceOs.android && ua.contains('; wv)')) {
    return Device(os, DeviceBrowser.inApp, 'this app');
  }

  final browser = _has(ua, 'SamsungBrowser')
      ? DeviceBrowser.samsung
      : _has(ua, r'EdgA|EdgiOS|Edg/')
          ? DeviceBrowser.edge
          : _has(ua, 'Firefox|FxiOS')
              ? DeviceBrowser.firefox
              : _has(ua, r'OPR|OPiOS|OPT/')
                  ? DeviceBrowser.other
                  : _has(ua, 'CriOS|Chrome')
                      ? DeviceBrowser.chrome
                      : _has(ua, 'Safari')
                          ? DeviceBrowser.safari
                          : os == DeviceOs.ios
                              ? DeviceBrowser.inApp
                              : DeviceBrowser.other;
  return browser == DeviceBrowser.inApp
      ? Device(os, browser, 'this app')
      : Device(os, browser);
}

Device detectDevice(PwaStatus status) => classifyDevice(
      browserUserAgent(),
      switch (status.platform) {
        PwaPlatform.ios => DeviceOs.ios,
        PwaPlatform.android => DeviceOs.android,
        _ => DeviceOs.desktop,
      },
    );

/// A phone or tablet browser tab that should install the app before using it.
/// Always false on native builds and computers.
bool mustInstall(PwaStatus status) =>
    status.supported &&
    !status.standalone &&
    (status.platform == PwaPlatform.ios ||
        status.platform == PwaPlatform.android);
