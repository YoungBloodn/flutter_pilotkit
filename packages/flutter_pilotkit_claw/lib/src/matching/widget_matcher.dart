import 'dart:ui';

sealed class WidgetMatcher {
  const WidgetMatcher();

  factory WidgetMatcher.fromJson(Map<String, dynamic> json) {
    if (json['uid'] != null) {
      return UidWidgetMatcher(json['uid'].toString());
    }
    if (json['path'] != null) {
      return PathWidgetMatcher(json['path'].toString());
    }
    if (json['key'] != null) {
      return KeyWidgetMatcher(json['key'].toString());
    }
    if (json['text'] != null) {
      return TextWidgetMatcher(json['text'].toString());
    }
    if (json['type'] != null) {
      return TypeWidgetMatcher(json['type'].toString());
    }
    if (json['focused'] == true) {
      return const FocusedWidgetMatcher();
    }
    final coordinates = json['coordinates'];
    if (coordinates is Map) {
      return CoordinateWidgetMatcher(
        _number(coordinates['x']),
        _number(coordinates['y']),
      );
    }
    if (json.containsKey('x') && json.containsKey('y')) {
      return CoordinateWidgetMatcher(_number(json['x']), _number(json['y']));
    }
    throw ArgumentError(
      'Matcher requires one of uid, path, key, text, type, focused, or coordinates.',
    );
  }

  Map<String, dynamic> toJson();

  static double _number(Object? value) {
    if (value is num) return value.toDouble();
    return double.parse(value.toString());
  }
}

class UidWidgetMatcher extends WidgetMatcher {
  const UidWidgetMatcher(this.uid);

  final String uid;

  @override
  Map<String, dynamic> toJson() => <String, dynamic>{'uid': uid};
}

class PathWidgetMatcher extends WidgetMatcher {
  const PathWidgetMatcher(this.path);

  final String path;

  @override
  Map<String, dynamic> toJson() => <String, dynamic>{'path': path};
}

class KeyWidgetMatcher extends WidgetMatcher {
  const KeyWidgetMatcher(this.key);

  final String key;

  @override
  Map<String, dynamic> toJson() => <String, dynamic>{'key': key};
}

class TextWidgetMatcher extends WidgetMatcher {
  const TextWidgetMatcher(this.text);

  final String text;

  @override
  Map<String, dynamic> toJson() => <String, dynamic>{'text': text};
}

class TypeWidgetMatcher extends WidgetMatcher {
  const TypeWidgetMatcher(this.type);

  final String type;

  @override
  Map<String, dynamic> toJson() => <String, dynamic>{'type': type};
}

class FocusedWidgetMatcher extends WidgetMatcher {
  const FocusedWidgetMatcher();

  @override
  Map<String, dynamic> toJson() => <String, dynamic>{'focused': true};
}

class CoordinateWidgetMatcher extends WidgetMatcher {
  const CoordinateWidgetMatcher(this.x, this.y);

  final double x;
  final double y;

  Offset get offset => Offset(x, y);

  @override
  Map<String, dynamic> toJson() => <String, dynamic>{'x': x, 'y': y};
}
