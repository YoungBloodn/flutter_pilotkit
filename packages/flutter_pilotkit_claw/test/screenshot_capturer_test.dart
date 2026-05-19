import 'dart:ui';

import 'package:flutter_pilotkit_claw/src/diagnostics/screenshot_capturer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('calculatePixelRatio keeps small sources at 1', () {
    expect(
        ScreenshotCapturer.calculatePixelRatio(
            const Size(100, 100), const Size(200, 200)),
        1);
  });

  test('calculatePixelRatio scales by limiting side', () {
    expect(
        ScreenshotCapturer.calculatePixelRatio(
            const Size(400, 200), const Size(200, 200)),
        0.5);
  });
}
