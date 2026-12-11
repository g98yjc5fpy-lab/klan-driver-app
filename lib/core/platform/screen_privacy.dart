import 'package:flutter/services.dart';

abstract class ScreenPrivacy {
  Future<void> protect(bool on);
}

class AndroidScreenPrivacy implements ScreenPrivacy {
  const AndroidScreenPrivacy();

  static const MethodChannel _channel = MethodChannel(
    'com.klandriver.klan_driver/privacy',
  );

  @override
  Future<void> protect(bool on) async {
    try {
      await _channel.invokeMethod<void>('setProtected', {'on': on});
    } on PlatformException {
      return;
    } on MissingPluginException {
      return;
    }
  }
}
