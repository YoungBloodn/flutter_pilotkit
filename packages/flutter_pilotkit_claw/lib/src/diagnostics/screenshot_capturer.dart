import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_pilotkit_claw/src/core/flutter_pilotkit_configuration.dart';

class ScreenshotCapturer {
  ScreenshotCapturer(this.configuration);

  final FlutterPilotKitConfiguration configuration;

  Future<List<String>> captureAllViews() async {
    await _waitForPaint();
    final boundaries = <RenderRepaintBoundary>[];
    void visit(Element element) {
      final renderObject = element.renderObject;
      if (renderObject is RenderRepaintBoundary && renderObject.hasSize) {
        boundaries.add(renderObject);
      }
      element.visitChildren(visit);
    }

    WidgetsBinding.instance.rootElement?.visitChildren(visit);
    if (boundaries.isEmpty) {
      throw StateError(
        'No RenderRepaintBoundary found. Wrap the app root or target view in a RepaintBoundary to enable screenshots.',
      );
    }

    final result = <String>[];
    for (final boundary in boundaries) {
      if (boundary.size.isEmpty) continue;
      if (boundary.debugNeedsPaint) {
        await _waitForPaint();
      }
      if (boundary.debugNeedsPaint) continue;
      final scaled = calculatePixelRatio(
        boundary.size,
        configuration.maxScreenshotSize,
      );
      final image = await boundary.toImage(pixelRatio: scaled);
      result.add(await _encode(image));
    }
    if (result.isEmpty) {
      throw StateError(
        'No painted RenderRepaintBoundary was ready for screenshot capture.',
      );
    }
    return result;
  }

  Future<void> _waitForPaint() async {
    for (var i = 0; i < 3; i++) {
      await WidgetsBinding.instance.endOfFrame;
      await Future<void>.delayed(const Duration(milliseconds: 16));
    }
  }

  static double calculatePixelRatio(Size source, Size maxSize) {
    if (source.width <= 0 || source.height <= 0) return 1;
    final widthRatio = maxSize.width / source.width;
    final heightRatio = maxSize.height / source.height;
    return widthRatio < heightRatio
        ? widthRatio.clamp(0.1, 1)
        : heightRatio.clamp(0.1, 1);
  }

  Future<String> _encode(ui.Image image) async {
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) throw StateError('Failed to encode screenshot.');
    return base64Encode(data.buffer.asUint8List());
  }
}
