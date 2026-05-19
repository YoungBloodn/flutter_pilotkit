import 'dart:convert';

import 'package:flutter_pilotkit_mcp/src/server/tool_helpers.dart';
import 'package:flutter_pilotkit_mcp/src/vm/pilot_vm_client.dart';
import 'package:mcp_dart/mcp_dart.dart';

class PilotToolRegistry {
  PilotToolRegistry(this.client);

  final PilotVmClient client;

  void register(McpServer server) {
    server
      ..registerTool(
        'connect',
        description: 'Connect to a debug/profile Flutter app VM Service URI.',
        annotations: const ToolAnnotations(title: 'Connect'),
        inputSchema: ToolInputSchema(
          properties: {
            'uri': JsonSchema.string(description: 'ws://127.0.0.1:PORT/.../ws'),
          },
          required: ['uri'],
        ),
        callback: (args, _) async {
          try {
            final uri = args['uri'] as String;
            await client.connect(uri);
            return textResult('Connected to $uri');
          } catch (error) {
            return textResult(error.toString(), isError: true);
          }
        },
      )
      ..registerTool(
        'disconnect',
        description: 'Disconnect from the current Flutter app.',
        annotations: const ToolAnnotations(title: 'Disconnect'),
        inputSchema: const ToolInputSchema(properties: {}),
        callback: (_, __) async {
          await client.disconnect();
          return textResult('Disconnected');
        },
      )
      ..registerTool(
        'get_interactive_elements',
        description: 'Return visible interactive elements.',
        annotations: const ToolAnnotations(
          title: 'Get Interactive Elements',
          readOnlyHint: true,
          idempotentHint: true,
        ),
        inputSchema: const ToolInputSchema(properties: {}),
        callback: (_, __) => _guard(() async {
          final response = await client.getInteractiveElements();
          return jsonResult(response['elements'] ?? response);
        }),
      )
      ..registerTool(
        'get_element_tree',
        description:
            'Return structured Flutter element tree plus flat elements.',
        annotations: const ToolAnnotations(
          title: 'Get Element Tree',
          readOnlyHint: true,
          idempotentHint: true,
        ),
        inputSchema: const ToolInputSchema(properties: {}),
        callback: (_, __) =>
            _guard(() async => jsonResult(await client.getElementTree())),
      )
      ..registerTool(
        'tap',
        description:
            'Tap by uid, path, key, text, type, focused element, or coordinates.',
        annotations: const ToolAnnotations(title: 'Tap'),
        inputSchema: matcherSchema(),
        callback: (args, _) => _guard(() async {
          final response = await client.tap(matcherFrom(args));
          return textResult(response['message']?.toString() ?? 'Tapped');
        }),
      )
      ..registerTool(
        'enter_text',
        description: 'Enter text into a matched editable element.',
        annotations: const ToolAnnotations(title: 'Enter Text'),
        inputSchema: matcherSchema(
          extra: {
            'input': JsonSchema.string(description: 'Text to enter.'),
          },
          required: ['input'],
        ),
        callback: (args, _) => _guard(() async {
          final response = await client.enterText(
            matcherFrom(args),
            args['input'].toString(),
          );
          return textResult(response['message']?.toString() ?? 'Entered text');
        }),
      )
      ..registerTool(
        'scroll_to',
        description: 'Scroll until an element becomes visible.',
        annotations: const ToolAnnotations(title: 'Scroll To'),
        inputSchema: matcherSchema(),
        callback: (args, _) => _guard(() async {
          final response = await client.scrollTo(matcherFrom(args));
          return textResult(response['message']?.toString() ?? 'Scrolled');
        }),
      )
      ..registerTool(
        'assert_element',
        description: 'Assert that a matched element exists or is missing.',
        annotations: const ToolAnnotations(
          title: 'Assert Element',
          readOnlyHint: true,
        ),
        inputSchema: matcherSchema(
          extra: {
            'exists': JsonSchema.boolean(description: 'Defaults to true.'),
          },
        ),
        callback: (args, _) => _guard(() async {
          final response = await client.assertElement(
            matcherFrom(args),
            exists: args['exists'] is bool ? args['exists'] as bool : true,
          );
          return jsonResult(response, isError: response['passed'] != true);
        }),
      )
      ..registerTool(
        'wait_for_element',
        description: 'Wait for a matched element to appear or disappear.',
        annotations: const ToolAnnotations(title: 'Wait For Element'),
        inputSchema: matcherSchema(
          extra: {
            'exists': JsonSchema.boolean(description: 'Defaults to true.'),
            'timeoutMs': JsonSchema.number(description: 'Default 5000.'),
            'intervalMs': JsonSchema.number(description: 'Default 200.'),
          },
        ),
        callback: (args, _) => _guard(() async {
          final response = await client.waitForElement(
            matcherFrom(args),
            exists: args['exists'] is bool ? args['exists'] as bool : true,
            timeoutMs: intArg(args, 'timeoutMs', 5000),
            intervalMs: intArg(args, 'intervalMs', 200),
          );
          return jsonResult(response);
        }),
      )
      ..registerTool(
        'get_logs',
        description: 'Return in-app logs captured by FlutterPilotKitBinding.',
        annotations:
            const ToolAnnotations(title: 'Get Logs', readOnlyHint: true),
        inputSchema: const ToolInputSchema(properties: {}),
        callback: (_, __) =>
            _guard(() async => jsonResult(await client.getLogs())),
      )
      ..registerTool(
        'clear_logs',
        description: 'Clear the in-app log buffer.',
        annotations: const ToolAnnotations(title: 'Clear Logs'),
        inputSchema: const ToolInputSchema(properties: {}),
        callback: (_, __) =>
            _guard(() async => jsonResult(await client.clearLogs())),
      )
      ..registerTool(
        'take_screenshots',
        description: 'Capture current Flutter view screenshots as PNG images.',
        annotations: const ToolAnnotations(
          title: 'Take Screenshots',
          readOnlyHint: true,
        ),
        inputSchema: const ToolInputSchema(properties: {}),
        callback: (_, __) => _guard(() async {
          final response = await client.takeScreenshots();
          final shots =
              (response['screenshots'] as List<dynamic>? ?? <dynamic>[])
                  .cast<String>();
          return CallToolResult(
            content: shots
                .map((data) => ImageContent(data: data, mimeType: 'image/png'))
                .toList(),
          );
        }),
      )
      ..registerTool(
        'flutter_pilotkit_drag',
        description: 'Drag by matcher+delta or absolute from/to coordinates.',
        annotations: const ToolAnnotations(title: 'Drag'),
        inputSchema: matcherSchema(
          extra: {
            'deltaX': JsonSchema.number(description: 'Horizontal delta.'),
            'deltaY': JsonSchema.number(description: 'Vertical delta.'),
            'from': JsonSchema.object(properties: {
              'x': JsonSchema.number(description: 'x'),
              'y': JsonSchema.number(description: 'y'),
            }),
            'to': JsonSchema.object(properties: {
              'x': JsonSchema.number(description: 'x'),
              'y': JsonSchema.number(description: 'y'),
            }),
            'from_uid': JsonSchema.string(
                description: 'Cursor compatibility alias for key.'),
          },
        ),
        callback: (args, _) => _guard(() async {
          final callArgs = <String, dynamic>{...matcherFrom(args)};
          if (args['from_uid'] != null && callArgs['key'] == null) {
            callArgs['key'] = args['from_uid'];
          }
          callArgs['deltaX'] = doubleArg(args, 'deltaX', 0);
          callArgs['deltaY'] = doubleArg(args, 'deltaY', 0);
          final from = args['from'];
          final to = args['to'];
          if (from is Map && to is Map) {
            callArgs
              ..['fromX'] = from['x']
              ..['fromY'] = from['y']
              ..['toX'] = to['x']
              ..['toY'] = to['y'];
          }
          return jsonResult(await client.drag(callArgs));
        }),
      )
      ..registerTool(
        'swipe',
        description: 'Swipe from a matched element.',
        annotations: const ToolAnnotations(title: 'Swipe'),
        inputSchema: matcherSchema(
          extra: {
            'direction': JsonSchema.string(description: 'up/down/left/right'),
            'distance': JsonSchema.number(description: 'Default 200.'),
          },
          required: ['direction'],
        ),
        callback: (args, _) => _guard(() async {
          return jsonResult(await client.swipe(<String, dynamic>{
            ...matcherFrom(args),
            'direction': args['direction'],
            'distance': doubleArg(args, 'distance', 200),
          }));
        }),
      )
      ..registerTool(
        'long_press',
        description: 'Long press a matched element.',
        annotations: const ToolAnnotations(title: 'Long Press'),
        inputSchema: matcherSchema(
          extra: {
            'duration':
                JsonSchema.number(description: 'Milliseconds, default 500.'),
          },
        ),
        callback: (args, _) => _guard(() async {
          return jsonResult(await client.longPress(<String, dynamic>{
            ...matcherFrom(args),
            'duration': intArg(args, 'duration', 500),
          }));
        }),
      )
      ..registerTool(
        'double_tap',
        description: 'Double tap a matched element.',
        annotations: const ToolAnnotations(title: 'Double Tap'),
        inputSchema: matcherSchema(),
        callback: (args, _) => _guard(() async {
          return jsonResult(await client.doubleTap(matcherFrom(args)));
        }),
      )
      ..registerTool(
        'navigate',
        description:
            'Control Navigator: push, pop, replace, pushReplacement, popUntil.',
        annotations: const ToolAnnotations(title: 'Navigate'),
        inputSchema: ToolInputSchema(properties: {
          'action': JsonSchema.string(
              description: 'push/pop/replace/pushReplacement/popUntil'),
          'route': JsonSchema.string(description: 'Named route.'),
          'arguments': JsonSchema.object(description: 'Route arguments.'),
        }, required: [
          'action'
        ]),
        callback: (args, _) =>
            _guard(() async => jsonResult(await client.navigate(args))),
      )
      ..registerTool(
        'get_rebuild_snapshot',
        description: 'Return rebuild hotspot snapshot.',
        annotations: const ToolAnnotations(
          title: 'Get Rebuild Snapshot',
          readOnlyHint: true,
        ),
        inputSchema: ToolInputSchema(properties: {
          'topLimit': JsonSchema.integer(description: 'Default 20.'),
        }),
        callback: (args, _) => _guard(() async {
          return jsonResult(await client.rebuildSnapshot(
            topLimit: intArg(args, 'topLimit', 20),
          ));
        }),
      )
      ..registerTool(
        'hot_reload',
        description: 'Trigger Flutter hot reload.',
        annotations: const ToolAnnotations(title: 'Hot Reload'),
        inputSchema: const ToolInputSchema(properties: {}),
        callback: (_, __) => _guard(() async {
          final ok = await client.hotReload();
          return textResult(ok ? 'Hot reload completed' : 'Hot reload failed',
              isError: !ok);
        }),
      );
  }

  Future<CallToolResult> _guard(Future<CallToolResult> Function() run) async {
    try {
      return await run();
    } catch (error) {
      return textResult(error.toString(), isError: true);
    }
  }

  String pretty(Object value) =>
      const JsonEncoder.withIndent('  ').convert(value);
}
