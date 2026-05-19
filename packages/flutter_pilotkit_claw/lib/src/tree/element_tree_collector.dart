import 'package:flutter/material.dart';
import 'package:flutter_pilotkit_claw/src/core/flutter_pilotkit_configuration.dart';
import 'package:flutter_pilotkit_claw/src/tree/element_node.dart';

class ElementTreeCollector {
  ElementTreeCollector(this.configuration);

  final FlutterPilotKitConfiguration configuration;

  ElementNode? collect() {
    final root = WidgetsBinding.instance.rootElement;
    if (root == null) return null;
    return _collectElement(root, '0', 0);
  }

  List<Map<String, dynamic>> interactiveElements() {
    final root = collect();
    if (root == null) return <Map<String, dynamic>>[];
    final result = <Map<String, dynamic>>[];
    void visit(ElementNode node) {
      if (result.length >= configuration.maxInteractiveElements) return;
      if (node.interesting) result.add(node.toJson()..remove('children'));
      for (final child in node.children) {
        visit(child);
      }
    }

    visit(root);
    return result;
  }

  ElementNode? _collectElement(Element element, String path, int depth) {
    if (depth > configuration.maxElementDepth) return null;

    final widget = element.widget;
    final type = widget.runtimeType.toString();
    final renderObject = element.renderObject;
    final bounds = _boundsOf(renderObject);
    final text = textOf(widget);
    final key = keyOf(widget.key);
    final tooltip = widget is Tooltip ? widget.message : null;
    final routeName = null;
    final visible = bounds == null || !bounds.isEmpty;
    final interesting = _isInteresting(widget, text, key, bounds);

    final children = <ElementNode>[];
    var index = 0;
    element.visitChildren((child) {
      final node = _collectElement(child, '$path.$index', depth + 1);
      if (node != null) children.add(node);
      index++;
    });

    final uid = key != null && key.isNotEmpty ? '$type#$key' : '$type@$path';
    return ElementNode(
      uid: uid,
      path: path,
      type: type,
      key: key,
      text: text,
      tooltip: tooltip,
      routeName: routeName,
      bounds: bounds,
      visible: visible,
      interesting: interesting,
      children: children,
    );
  }

  bool _isInteresting(Widget widget, String? text, String? key, Rect? bounds) {
    if (key != null && key.isNotEmpty) return true;
    if (widget is EditableText || widget is TextField) return true;
    if (widget is ButtonStyleButton || widget is IconButton) return true;
    if (widget is FloatingActionButton || widget is InkWell) return true;
    if (widget is GestureDetector && widget.onTap != null) return true;
    if (widget is Dismissible || widget is Draggable || widget is Slider) {
      return true;
    }
    if (text != null && text.trim().isNotEmpty && bounds != null) return true;
    return false;
  }

  static Rect? _boundsOf(RenderObject? renderObject) {
    if (renderObject is! RenderBox || !renderObject.hasSize) return null;
    try {
      final topLeft = renderObject.localToGlobal(Offset.zero);
      return topLeft & renderObject.size;
    } catch (_) {
      return null;
    }
  }

  static String? textOf(Widget widget) {
    if (widget is Text) return widget.data ?? widget.textSpan?.toPlainText();
    if (widget is EditableText) return widget.controller.text;
    if (widget is TextField) return widget.controller?.text;
    if (widget is RichText) return widget.text.toPlainText();
    return null;
  }

  static String? keyOf(Key? key) {
    if (key == null) return null;
    final text = key.toString();
    final valueKey = RegExp(r"\[<'(.+)'>\]").firstMatch(text);
    if (valueKey != null) return valueKey.group(1);
    return text;
  }
}
