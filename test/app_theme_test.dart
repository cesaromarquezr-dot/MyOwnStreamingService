import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:my_own_streaming_service/app_theme.dart';

void main() {
  test('Classic theme preference persists per profile', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final controller = ClassicThemeController.instance;

    await controller.ensureLoaded('theme-test-a');
    expect(controller.isLight, isFalse);

    await controller.toggle(profileId: 'theme-test-a');
    expect(controller.isLight, isTrue);

    await controller.ensureLoaded('theme-test-b');
    expect(controller.isLight, isFalse);

    await controller.ensureLoaded('theme-test-a');
    expect(controller.isLight, isTrue);
  });
}
