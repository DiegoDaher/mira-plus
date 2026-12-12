import 'package:flutter/foundation.dart';
import 'package:screen_brightness/screen_brightness.dart';

/// PLUS · turns the screen up while a QR is shown, so the door scanner reads it
/// even with the phone dimmed, and gives it back on the way out.
abstract class BrightnessBooster {
  Future<void> boost();
  Future<void> restore();
}

/// Changes only this app's brightness (not the system setting).
/// Web has no such control: there it does nothing.
class DeviceBrightnessBooster implements BrightnessBooster {
  @override
  Future<void> boost() async {
    if (kIsWeb) return;
    try {
      await ScreenBrightness.instance.setApplicationScreenBrightness(1);
    } on Object {
      // A platform without the control: the QR still shows.
    }
  }

  @override
  Future<void> restore() async {
    if (kIsWeb) return;
    try {
      await ScreenBrightness.instance.resetApplicationScreenBrightness();
    } on Object {
      // Nothing to restore.
    }
  }
}
