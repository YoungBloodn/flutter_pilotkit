import 'package:flutter/widgets.dart';

class ElementNode {
  ElementNode({
    required this.uid,
    required this.path,
    required this.type,
    required this.bounds,
    required this.visible,
    required this.interesting,
    this.key,
    this.text,
    this.tooltip,
    this.routeName,
    List<ElementNode>? children,
  }) : children = children ?? <ElementNode>[];

  final String uid;
  final String path;
  final String type;
  final String? key;
  final String? text;
  final String? tooltip;
  final String? routeName;
  final Rect? bounds;
  final bool visible;
  final bool interesting;
  final List<ElementNode> children;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'uid': uid,
      'path': path,
      'type': type,
      if (key != null) 'key': key,
      if (text != null && text!.isNotEmpty) 'text': text,
      if (tooltip != null && tooltip!.isNotEmpty) 'tooltip': tooltip,
      if (routeName != null) 'routeName': routeName,
      if (bounds != null)
        'bounds': <String, dynamic>{
          'x': bounds!.left,
          'y': bounds!.top,
          'width': bounds!.width,
          'height': bounds!.height,
        },
      'visible': visible,
      'interesting': interesting,
      if (children.isNotEmpty)
        'children': children.map((child) => child.toJson()).toList(),
    };
  }
}
