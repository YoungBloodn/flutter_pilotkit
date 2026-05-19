import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_pilotkit_claw/src/core/flutter_pilotkit_configuration.dart';
import 'package:flutter_pilotkit_claw/src/matching/element_lookup.dart';
import 'package:flutter_pilotkit_claw/src/matching/widget_matcher.dart';

class GestureDriver {
  GestureDriver({
    required this.lookup,
    required this.configuration,
    this.onTapPosition,
  });

  final ElementLookup lookup;
  final FlutterPilotKitConfiguration configuration;
  final void Function(Offset position)? onTapPosition;

  Future<void> tap(WidgetMatcher matcher) async {
    final position = _positionFor(matcher);
    await _sendPointerSequence(<Offset>[position], hold: Duration.zero);
    onTapPosition?.call(position);
  }

  Future<void> doubleTap(WidgetMatcher matcher) async {
    await tap(matcher);
    await Future<void>.delayed(const Duration(milliseconds: 120));
    await tap(matcher);
  }

  Future<void> longPress(WidgetMatcher matcher, Duration duration) async {
    final position = _positionFor(matcher);
    await _sendPointerSequence(<Offset>[position], hold: duration);
  }

  Future<void> drag({
    WidgetMatcher? matcher,
    Offset? from,
    Offset? to,
    Offset? delta,
  }) async {
    final start = from ?? _positionFor(matcher!);
    final end = to ?? start + (delta ?? Offset.zero);
    await _sendPointerSequence(_interpolate(start, end), hold: Duration.zero);
  }

  Future<void> swipe(
    WidgetMatcher matcher, {
    required String direction,
    required double distance,
  }) {
    final delta = switch (direction) {
      'up' => Offset(0, -distance),
      'down' => Offset(0, distance),
      'left' => Offset(-distance, 0),
      'right' => Offset(distance, 0),
      _ => throw ArgumentError('Unknown swipe direction: $direction'),
    };
    return drag(matcher: matcher, delta: delta);
  }

  Offset _positionFor(WidgetMatcher matcher) {
    if (matcher case CoordinateWidgetMatcher(:final offset)) return offset;
    final element = lookup.find(matcher);
    if (element == null) {
      throw StateError('No element matched ${matcher.toJson()}.');
    }
    return lookup.centerOf(element);
  }

  List<Offset> _interpolate(Offset from, Offset to) {
    final distance = (to - from).distance;
    final steps = math.max(
      2,
      (distance / configuration.gestureStepLogicalPixels).ceil(),
    );
    return List<Offset>.generate(steps + 1, (index) {
      final t = index / steps;
      return Offset.lerp(from, to, t)!;
    });
  }

  Future<void> _sendPointerSequence(
    List<Offset> points, {
    required Duration hold,
  }) async {
    if (points.isEmpty) return;
    final binding = WidgetsBinding.instance;
    final pointer = DateTime.now().microsecondsSinceEpoch & 0x7fffffff;
    binding.handlePointerEvent(PointerDownEvent(
      pointer: pointer,
      position: points.first,
      timeStamp: SchedulerBinding.instance.currentFrameTimeStamp,
    ));
    await Future<void>.delayed(configuration.gestureStepDelay);

    for (final point in points.skip(1)) {
      binding.handlePointerEvent(PointerMoveEvent(
        pointer: pointer,
        position: point,
        timeStamp: SchedulerBinding.instance.currentFrameTimeStamp,
      ));
      await Future<void>.delayed(configuration.gestureStepDelay);
    }

    if (hold > Duration.zero) {
      await Future<void>.delayed(hold);
    }

    binding.handlePointerEvent(PointerUpEvent(
      pointer: pointer,
      position: points.last,
      timeStamp: SchedulerBinding.instance.currentFrameTimeStamp,
    ));
    await Future<void>.delayed(const Duration(milliseconds: 16));
  }
}
