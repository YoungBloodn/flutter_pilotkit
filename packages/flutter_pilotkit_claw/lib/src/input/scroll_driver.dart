import 'package:flutter/widgets.dart';
import 'package:flutter_pilotkit_claw/src/core/flutter_pilotkit_configuration.dart';
import 'package:flutter_pilotkit_claw/src/input/gesture_driver.dart';
import 'package:flutter_pilotkit_claw/src/matching/element_lookup.dart';
import 'package:flutter_pilotkit_claw/src/matching/widget_matcher.dart';

class ScrollDriver {
  ScrollDriver({
    required this.lookup,
    required this.gestures,
    required this.configuration,
  });

  final ElementLookup lookup;
  final GestureDriver gestures;
  final FlutterPilotKitConfiguration configuration;

  Future<void> scrollUntilVisible(WidgetMatcher matcher) async {
    if (lookup.find(matcher) != null) return;
    final scrollables = _scrollableCenters();
    if (scrollables.isEmpty) {
      throw StateError(
          'No Scrollable found while searching ${matcher.toJson()}.');
    }

    for (var attempt = 0;
        attempt < configuration.maxScrollAttempts;
        attempt++) {
      final center = scrollables.first;
      await gestures.drag(
        from: center,
        to: center.translate(0, -configuration.scrollStep),
      );
      await Future<void>.delayed(const Duration(milliseconds: 32));
      if (lookup.find(matcher) != null) return;
    }

    throw StateError(
      'Element ${matcher.toJson()} did not become visible after '
      '${configuration.maxScrollAttempts} scroll attempts.',
    );
  }

  List<Offset> _scrollableCenters() {
    final result = <Offset>[];
    void visit(Element element) {
      if (element.widget is Scrollable) {
        final rect = lookup.boundsOf(element);
        if (rect != null && !rect.isEmpty) result.add(rect.center);
      }
      element.visitChildren(visit);
    }

    WidgetsBinding.instance.rootElement?.visitChildren(visit);
    return result;
  }
}
