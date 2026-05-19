import 'dart:async';

import 'package:flutter_pilotkit_mcp/src/vm/pilotkit_extensions.dart';
import 'package:logging/logging.dart';
import 'package:vm_service/vm_service.dart';
import 'package:vm_service/vm_service_io.dart';

class PilotNotConnected implements Exception {
  const PilotNotConnected();

  @override
  String toString() => 'No Flutter app is connected. Call connect first.';
}

class PilotExtensionFailure implements Exception {
  PilotExtensionFailure(this.extension, this.message, this.stackTrace);

  final String extension;
  final String message;
  final String? stackTrace;

  @override
  String toString() => stackTrace == null
      ? '$extension failed: $message'
      : '$extension failed: $message\n$stackTrace';
}

class PilotVmClient {
  PilotVmClient({Logger? logger}) : _logger = logger ?? Logger('PilotVmClient');

  final Logger _logger;
  VmService? _service;
  String? _isolateId;
  StreamSubscription<Event>? _serviceEvents;
  final Map<String, String?> _registeredServices = <String, String?>{};

  bool get isConnected => _service != null && _isolateId != null;

  Future<void> connect(String uri) async {
    if (isConnected) await disconnect();
    _logger.info('Connecting to $uri');
    final service = await vmServiceConnectUri(uri);
    _service = service;
    _serviceEvents = service.onServiceEvent.listen(_onServiceEvent);
    await service.streamListen(EventStreams.kService);
    _isolateId = await _findPilotIsolate(service);
  }

  Future<void> disconnect() async {
    await _serviceEvents?.cancel();
    _serviceEvents = null;
    await _service?.dispose();
    _service = null;
    _isolateId = null;
    _registeredServices.clear();
  }

  Future<Map<String, dynamic>> call(
    String extension, [
    Map<String, dynamic> args = const <String, dynamic>{},
  ]) async {
    final service = _service;
    final isolateId = _isolateId;
    if (service == null || isolateId == null) throw const PilotNotConnected();
    final response = await service.callServiceExtension(
      'ext.flutter.$extension',
      isolateId: isolateId,
      args: args,
    );
    final json = response.json;
    if (json == null) {
      throw PilotExtensionFailure(extension, 'Null extension response', null);
    }
    if (json['status'] == 'Error') {
      throw PilotExtensionFailure(
        extension,
        json['error']?.toString() ?? 'Unknown error',
        json['stackTrace']?.toString(),
      );
    }
    return json;
  }

  Future<Map<String, dynamic>> getInteractiveElements() =>
      call(PilotKitExtensions.interactiveElements);

  Future<Map<String, dynamic>> getElementTree() =>
      call(PilotKitExtensions.elementTree);

  Future<Map<String, dynamic>> tap(Map<String, dynamic> matcher) =>
      call(PilotKitExtensions.tap, matcher);

  Future<Map<String, dynamic>> enterText(
    Map<String, dynamic> matcher,
    String input,
  ) =>
      call(PilotKitExtensions.enterText, <String, dynamic>{
        ...matcher,
        'input': input,
      });

  Future<Map<String, dynamic>> scrollTo(Map<String, dynamic> matcher) =>
      call(PilotKitExtensions.scrollTo, matcher);

  Future<Map<String, dynamic>> assertElement(
    Map<String, dynamic> matcher, {
    required bool exists,
  }) =>
      call(PilotKitExtensions.assertElement, <String, dynamic>{
        ...matcher,
        'exists': exists,
      });

  Future<Map<String, dynamic>> waitForElement(
    Map<String, dynamic> matcher, {
    required bool exists,
    required int timeoutMs,
    required int intervalMs,
  }) =>
      call(PilotKitExtensions.waitForElement, <String, dynamic>{
        ...matcher,
        'exists': exists,
        'timeoutMs': timeoutMs,
        'intervalMs': intervalMs,
      });

  Future<Map<String, dynamic>> getLogs() => call(PilotKitExtensions.getLogs);

  Future<Map<String, dynamic>> clearLogs() =>
      call(PilotKitExtensions.clearLogs);

  Future<Map<String, dynamic>> takeScreenshots() =>
      call(PilotKitExtensions.takeScreenshots);

  Future<Map<String, dynamic>> drag(Map<String, dynamic> args) =>
      call(PilotKitExtensions.drag, args);

  Future<Map<String, dynamic>> swipe(Map<String, dynamic> args) =>
      call(PilotKitExtensions.swipe, args);

  Future<Map<String, dynamic>> longPress(Map<String, dynamic> args) =>
      call(PilotKitExtensions.longPress, args);

  Future<Map<String, dynamic>> doubleTap(Map<String, dynamic> matcher) =>
      call(PilotKitExtensions.doubleTap, matcher);

  Future<Map<String, dynamic>> navigate(Map<String, dynamic> args) =>
      call(PilotKitExtensions.navigate, args);

  Future<Map<String, dynamic>> rebuildSnapshot({int topLimit = 20}) =>
      call(PilotKitExtensions.rebuildSnapshot, <String, dynamic>{
        'topLimit': topLimit,
      });

  Future<bool> hotReload() async {
    final service = _service;
    final isolateId = _isolateId;
    if (service == null || isolateId == null) throw const PilotNotConnected();

    final method = _registeredServices['reloadSources'];
    if (method != null) {
      final result = await service.callMethod(method, isolateId: isolateId);
      return result.json?['type'] == 'Success';
    }
    final report = await service.reloadSources(isolateId);
    return report.success ?? false;
  }

  void _onServiceEvent(Event event) {
    if (event.kind == EventKind.kServiceRegistered) {
      _registeredServices[event.service!] = event.method;
    } else if (event.kind == EventKind.kServiceUnregistered) {
      _registeredServices.remove(event.service);
    }
  }

  Future<String> _findPilotIsolate(VmService service) async {
    final vm = await service.getVM();
    for (final isolateRef in vm.isolates ?? <IsolateRef>[]) {
      final id = isolateRef.id;
      if (id == null) continue;
      final isolate = await service.getIsolate(id);
      final extensions = isolate.extensionRPCs ?? <String>[];
      if (extensions.contains(PilotKitExtensions.probeRpc)) return id;
    }
    throw StateError(
      'No isolate exposes ${PilotKitExtensions.probeRpc}. '
      'Make sure FlutterPilotKitBinding.ensureInitialized() ran.',
    );
  }
}
