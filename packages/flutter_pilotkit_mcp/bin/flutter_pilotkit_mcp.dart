import 'dart:async';
import 'dart:io';

import 'package:args/args.dart';
import 'package:flutter_pilotkit_mcp/src/server/pilot_tool_registry.dart';
import 'package:flutter_pilotkit_mcp/src/transport/lenient_stdio_transport.dart';
import 'package:flutter_pilotkit_mcp/src/version.g.dart';
import 'package:flutter_pilotkit_mcp/src/vm/pilot_vm_client.dart';
import 'package:logging/logging.dart' as logging;
import 'package:mcp_dart/mcp_dart.dart';

ArgParser buildParser() {
  return ArgParser()
    ..addFlag('help', abbr: 'h', negatable: false)
    ..addFlag('version', negatable: false)
    ..addOption('log-level', abbr: 'l', defaultsTo: 'INFO')
    ..addOption('log-file')
    ..addOption('sse-port');
}

Future<int> main(List<String> arguments) async {
  final parser = buildParser();
  final results = parser.parse(arguments);
  if (results.flag('help')) {
    stderr.writeln('Usage: flutter_pilotkit_mcp [options]\n${parser.usage}');
    return 0;
  }
  if (results.flag('version')) {
    stdout.writeln(version);
    return 0;
  }

  _setupLogging(
      results.option('log-level') ?? 'INFO', results.option('log-file'));

  final client = PilotVmClient();
  final server = McpServer(
    const Implementation(name: 'flutter-pilotkit-mcp', version: version),
    options: const McpServerOptions(
      capabilities: ServerCapabilities(tools: ServerCapabilitiesTools()),
      instructions: '''
Connect to a debug/profile Flutter app with the connect tool, then inspect and drive it through Flutter PilotKit. Prefer ValueKey<String>, uid, or path based targeting for stable automation.
''',
    ),
  );
  PilotToolRegistry(client).register(server);

  final ssePort = int.tryParse(results.option('sse-port') ?? '');
  return ssePort == null ? _runStdio(server) : _runSse(server, ssePort);
}

Future<int> _runStdio(McpServer server) async {
  final transport = LenientStdioTransport();
  await server.connect(transport);
  await _ExitSignal().wait;
  await server.close();
  await transport.close();
  return 0;
}

Future<int> _runSse(McpServer server, int port) async {
  final manager = SseServerManager(server);
  final httpServer = await HttpServer.bind(InternetAddress.loopbackIPv4, port);
  unawaited(_ExitSignal().wait.then((_) => httpServer.close()));
  await for (final request in httpServer) {
    unawaited(manager.handleRequest(request));
  }
  await server.close();
  return 0;
}

void _setupLogging(String levelName, String? logFile) {
  logging.Logger.root.level = logging.Level.LEVELS.firstWhere(
    (level) => level.name == levelName.toUpperCase(),
    orElse: () => logging.Level.INFO,
  );
  final sink =
      logFile == null ? stderr : File(logFile).openWrite(mode: FileMode.append);
  logging.Logger.root.onRecord.listen((record) {
    sink.writeln(
        '[${record.level.name}][${record.loggerName}] ${record.message}');
  });
}

class _ExitSignal {
  _ExitSignal() {
    if (!Platform.isWindows) {
      _term = ProcessSignal.sigterm.watch().listen(_complete);
    }
    _int = ProcessSignal.sigint.watch().listen(_complete);
  }

  final _completer = Completer<ProcessSignal>();
  StreamSubscription<ProcessSignal>? _term;
  late final StreamSubscription<ProcessSignal> _int;

  Future<ProcessSignal> get wait => _completer.future;

  void _complete(ProcessSignal signal) {
    if (!_completer.isCompleted) _completer.complete(signal);
    _term?.cancel();
    _int.cancel();
  }
}
