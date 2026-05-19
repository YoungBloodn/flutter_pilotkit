import 'package:flutter_pilotkit_mcp/src/server/tool_helpers.dart';
import 'package:test/test.dart';

void main() {
  group('matcherFrom', () {
    test('keeps matcher fields and ignores unrelated arguments', () {
      expect(
        matcherFrom(<String, dynamic>{
          'key': 'submit',
          'input': 'hello',
          'coordinates': {'x': 1, 'y': 2},
        }),
        <String, dynamic>{
          'key': 'submit',
          'coordinates': {'x': 1, 'y': 2},
        },
      );
    });
  });

  test('numeric helpers parse strings', () {
    expect(intArg(<String, dynamic>{'n': '3'}, 'n', 0), 3);
    expect(doubleArg(<String, dynamic>{'n': '2.5'}, 'n', 0), 2.5);
  });
}
