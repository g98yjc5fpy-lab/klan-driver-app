import 'package:klan_driver/core/platform/screen_privacy.dart';

class RecordingPrivacy implements ScreenPrivacy {
  final List<bool> calls = [];

  @override
  Future<void> protect(bool on) async => calls.add(on);
}
