import 'package:flutter/material.dart';
import 'package:flutter_pilotkit_claw/src/core/flutter_pilotkit_configuration.dart';
import 'package:flutter_pilotkit_claw/src/matching/widget_matcher.dart';
import 'package:flutter_pilotkit_claw/src/tree/element_tree_collector.dart';

class ElementLookup {
  ElementLookup(this.configuration);

  final FlutterPilotKitConfiguration configuration;

  Element? find(WidgetMatcher matcher) {
    if (matcher case CoordinateWidgetMatcher(:final offset)) {
      return _findByCoordinate(offset);
    }
    if (matcher is FocusedWidgetMatcher) {
      return _focusedElement();
    }

    Element? result;
    void visit(Element element, String path, int depth) {
      if (result != null || depth > configuration.maxElementDepth) return;
      if (_matches(element, path, matcher)) {
        result = element;
        return;
      }
      var index = 0;
      element.visitChildren((child) {
        visit(child, '$path.$index', depth + 1);
        index++;
      });
    }

    final root = WidgetsBinding.instance.rootElement;
    if (root == null) return null;
    visit(root, '0', 0);
    return result;
  }

  Rect? boundsOf(Element element) {
    final renderObject = element.renderObject;
    if (renderObject is! RenderBox || !renderObject.hasSize) return null;
    try {
      return renderObject.localToGlobal(Offset.zero) & renderObject.size;
    } catch (_) {
      return null;
    }
  }

  Offset centerOf(Element element) {
    final rect = boundsOf(element);
    if (rect == null) {
      throw StateError('Matched element has no measurable RenderBox.');
    }
    return rect.center;
  }

  bool _matches(Element element, String path, WidgetMatcher matcher) {
    final widget = element.widget;
    final type = widget.runtimeType.toString();
    final key = ElementTreeCollector.keyOf(widget.key);
    final text = ElementTreeCollector.textOf(widget);
    final bounds = boundsOf(element);
    final uid = key != null && key.isNotEmpty ? '$type#$key' : '$type@$path';

    return switch (matcher) {
      UidWidgetMatcher(uid: final target) => uid == target,
      PathWidgetMatcher(path: final target) => path == target,
      KeyWidgetMatcher(key: final target) => key == target,
      TextWidgetMatcher(text: final target) => text?.contains(target) ?? false,
      TypeWidgetMatcher(type: final target) => type == target,
      CoordinateWidgetMatcher(offset: final offset) =>
        bounds?.contains(offset) ?? false,
      FocusedWidgetMatcher() => false,
    };
  }

  Element? _findByCoordinate(Offset offset) {
    Element? deepest;
    void visit(Element element) {
      final bounds = boundsOf(element);
      if (bounds?.contains(offset) ?? false) deepest = element;
      element.visitChildren(visit);
    }

    WidgetsBinding.instance.rootElement?.visitChildren(visit);
    return deepest;
  }

  Element? _focusedElement() {
    final context = FocusManager.instance.primaryFocus?.context;
    if (context is Element) return context;
    return null;
  }
}
