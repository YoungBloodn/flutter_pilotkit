import 'dart:ui';

class FlutterPilotKitConfiguration {
  const FlutterPilotKitConfiguration({
    this.maxElementDepth = 80,
    this.maxInteractiveElements = 300,
    this.maxScreenshotSize = const Size(1440, 1440),
    this.enableRebuildTracking = false,
    this.showTapFeedback = false,
    this.gestureStepLogicalPixels = 36,
    this.gestureStepDelay = const Duration(milliseconds: 8),
    this.scrollStep = 72,
    this.maxScrollAttempts = 60,
    this.logCapacity = 1000,
  });

  final int maxElementDepth;
  final int maxInteractiveElements;
  final Size maxScreenshotSize;
  final bool enableRebuildTracking;
  final bool showTapFeedback;
  final double gestureStepLogicalPixels;
  final Duration gestureStepDelay;
  final double scrollStep;
  final int maxScrollAttempts;
  final int logCapacity;
}
