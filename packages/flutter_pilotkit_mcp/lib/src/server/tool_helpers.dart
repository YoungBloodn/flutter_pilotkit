import 'dart:convert';

import 'package:mcp_dart/mcp_dart.dart';

Map<String, dynamic> matcherFrom(Map<String, dynamic> args) {
  final matcher = <String, dynamic>{};
  for (final key in <String>['uid', 'path', 'key', 'text', 'type', 'focused']) {
    if (args.containsKey(key)) matcher[key] = args[key];
  }
  final coordinates = args['coordinates'];
  if (coordinates is Map) matcher['coordinates'] = coordinates;
  return matcher;
}

int intArg(Map<String, dynamic> args, String key, int fallback) {
  final value = args[key];
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}

double doubleArg(Map<String, dynamic> args, String key, double fallback) {
  final value = args[key];
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? fallback;
}

CallToolResult textResult(String text, {bool isError = false}) {
  return CallToolResult(isError: isError, content: [TextContent(text: text)]);
}

CallToolResult jsonResult(Object value, {bool isError = false}) {
  return textResult(
    const JsonEncoder.withIndent('  ').convert(value),
    isError: isError,
  );
}

ToolInputSchema matcherSchema({
  Map<String, JsonSchema> extra = const <String, JsonSchema>{},
  List<String> required = const <String>[],
}) {
  return ToolInputSchema(
    properties: {
      'uid':
          JsonSchema.string(description: 'Stable uid from get_element_tree.'),
      'path': JsonSchema.string(description: 'Path from get_element_tree.'),
      'key': JsonSchema.string(description: 'ValueKey<String>.'),
      'text': JsonSchema.string(description: 'Visible text.'),
      'type': JsonSchema.string(description: 'Flutter widget type.'),
      'focused': JsonSchema.boolean(description: 'Currently focused element.'),
      'coordinates': JsonSchema.object(
        description: 'Logical coordinates.',
        properties: {
          'x': JsonSchema.number(description: 'x'),
          'y': JsonSchema.number(description: 'y'),
        },
        required: ['x', 'y'],
      ),
      ...extra,
    },
    required: required,
  );
}
