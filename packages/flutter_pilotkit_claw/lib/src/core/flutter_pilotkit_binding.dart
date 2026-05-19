import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_pilotkit_claw/src/core/flutter_pilotkit_configuration.dart';
import 'package:flutter_pilotkit_claw/src/core/pilot_rebuild_build_owner.dart';
import 'package:flutter_pilotkit_claw/src/diagnostics/log_buffer.dart';
import 'package:flutter_pilotkit_claw/src/diagnostics/rebuild_tracker.dart';
import 'package:flutter_pilotkit_claw/src/diagnostics/screenshot_capturer.dart';
import 'package:flutter_pilotkit_claw/src/input/gesture_driver.dart';
import 'package:flutter_pilotkit_claw/src/input/scroll_driver.dart';
import 'package:flutter_pilotkit_claw/src/input/text_entry_driver.dart';
import 'package:flutter_pilotkit_claw/src/matching/element_lookup.dart';
import 'package:flutter_pilotkit_claw/src/matching/widget_matcher.dart';
import 'package:flutter_pilotkit_claw/src/navigation/navigation_driver.dart';
import 'package:flutter_pilotkit_claw/src/protocol/pilotkit_extensions.dart';
import 'package:flutter_pilotkit_claw/src/protocol/pilotkit_response.dart';
import 'package:flutter_pilotkit_claw/src/tree/element_tree_collector.dart';
import 'package:flutter_pilotkit_claw/src/ui/tap_feedback.dart';

class FlutterPilotKitBinding extends WidgetsFlutterBinding {
  static FlutterPilotKitBinding? _instance;

  static void ensureInitialized([
    FlutterPilotKitConfiguration configuration =
        const FlutterPilotKitConfiguration(),
  ]) {
    if (kReleaseMode) {
      WidgetsFlutterBinding.ensureInitialized();
      return;
    }
    if (_instance != null) return;
    FlutterPilotKitBinding._(configuration);
  }

  static FlutterPilotKitBinding get instance =>
      BindingBase.checkInstance(_instance);

  FlutterPilotKitBinding._(this.configuration);

  final FlutterPilotKitConfiguration configuration;
  BuildOwner? _originalBuildOwner;
  PilotRebuildBuildOwner? _rebuildBuildOwner;
  TapFeedbackController? _tapFeedbackController;
  OverlayEntry? _tapFeedbackEntry;

  late final LogBuffer _logs;
  late final ElementTreeCollector _tree;
  late final ElementLookup _lookup;
  late final GestureDriver _gestures;
  late final TextEntryDriver _textEntry;
  late final ScrollDriver _scrolling;
  late final ScreenshotCapturer _screenshots;
  late final NavigationDriver _navigation;

  @override
  void initInstances() {
    super.initInstances();
    _instance = this;

    _logs = LogBuffer(capacity: configuration.logCapacity)..install();
    _tree = ElementTreeCollector(configuration);
    _lookup = ElementLookup(configuration);
    _tapFeedbackController =
        configuration.showTapFeedback ? TapFeedbackController() : null;
    _gestures = GestureDriver(
      lookup: _lookup,
      configuration: configuration,
      onTapPosition: _tapFeedbackController?.show,
    );
    _textEntry = TextEntryDriver(
      lookup: _lookup,
      configuration: configuration,
    );
    _scrolling = ScrollDriver(
      lookup: _lookup,
      gestures: _gestures,
      configuration: configuration,
    );
    _screenshots = ScreenshotCapturer(configuration);
    _navigation = NavigationDriver();

    _installErrorHooks();
    _originalBuildOwner = super.buildOwner;
    if (configuration.enableRebuildTracking && !kIsWeb) {
      RebuildTracker.ensureInstalled();
      _rebuildBuildOwner = PilotRebuildBuildOwner(
        realFocusManager: _originalBuildOwner!.focusManager,
        onBuildScheduled: SchedulerBinding.instance.ensureVisualUpdate,
      );
    }
    if (_tapFeedbackController != null) {
      addPostFrameCallback((_) => _installTapFeedback());
    }
  }

  @override
  BuildOwner get buildOwner {
    return _rebuildBuildOwner ?? _originalBuildOwner ?? super.buildOwner!;
  }

  static R? captureLogs<R>(
    R Function() body, {
    void Function(Object error, StackTrace stack)? onError,
  }) {
    if (kReleaseMode) return body();
    return runZonedGuarded<R>(
      body,
      (error, stack) {
        LogBuffer.addStatic('Uncaught error: $error\n$stack', isError: true);
        if (onError != null) {
          onError(error, stack);
        } else {
          Zone.root.print('Uncaught error: $error\n$stack');
        }
      },
      zoneSpecification: ZoneSpecification(
        print: (self, parent, zone, line) {
          LogBuffer.addStatic(line);
          parent.print(zone, line);
        },
      ),
    );
  }

  static void addLog(String message, {bool isError = false}) {
    if (kReleaseMode) return;
    LogBuffer.addStatic(message, isError: isError);
  }

  @override
  void initServiceExtensions() {
    super.initServiceExtensions();
    _register(PilotKitExtensions.interactiveElements, (_) async {
      return PilotKitResponse.ok(<String, dynamic>{
        'elements': _tree.interactiveElements(),
      });
    });
    _register(PilotKitExtensions.elementTree, (_) async {
      return PilotKitResponse.ok(<String, dynamic>{
        'tree': _tree.collect()?.toJson(),
        'elements': _tree.interactiveElements(),
      });
    });
    _register(PilotKitExtensions.assertElement, (params) async {
      final matcher = WidgetMatcher.fromJson(params);
      final expected = _bool(params['exists']) ?? true;
      final exists = _lookup.find(matcher) != null;
      final passed = exists == expected;
      final payload = <String, dynamic>{
        'passed': passed,
        'exists': exists,
        'expected': expected,
        'matcher': matcher.toJson(),
      };
      if (passed) return PilotKitResponse.ok(payload);
      return PilotKitResponse.error(
        'Element assertion failed: expected exists=$expected, got $exists',
      )..addAll(payload);
    });
    _register(PilotKitExtensions.waitForElement, _waitForElement);
    _register(PilotKitExtensions.tap, (params) async {
      final matcher = WidgetMatcher.fromJson(params);
      await _gestures.tap(matcher);
      return PilotKitResponse.ok(<String, dynamic>{
        'message': 'Tapped ${matcher.toJson()}',
      });
    });
    _register(PilotKitExtensions.enterText, (params) async {
      final matcher = WidgetMatcher.fromJson(params);
      final input = params['input']?.toString();
      if (input == null) throw ArgumentError('Missing required input.');
      await _textEntry.enterText(matcher, input);
      return PilotKitResponse.ok(<String, dynamic>{
        'message': 'Entered text into ${matcher.toJson()}',
      });
    });
    _register(PilotKitExtensions.scrollTo, (params) async {
      final matcher = WidgetMatcher.fromJson(params);
      await _scrolling.scrollUntilVisible(matcher);
      return PilotKitResponse.ok(<String, dynamic>{
        'message': 'Scrolled to ${matcher.toJson()}',
      });
    });
    _register(PilotKitExtensions.getLogs, (_) async {
      final logs = _logs.snapshot();
      return PilotKitResponse.ok(<String, dynamic>{
        'logs': logs,
        'count': logs.length,
      });
    });
    _register(PilotKitExtensions.clearLogs, (_) async {
      _logs.clear();
      return PilotKitResponse.ok(<String, dynamic>{'message': 'Logs cleared.'});
    });
    _register(PilotKitExtensions.takeScreenshots, (_) async {
      return PilotKitResponse.ok(<String, dynamic>{
        'screenshots': await _screenshots.captureAllViews(),
      });
    });
    _register(PilotKitExtensions.drag, _drag);
    _register(PilotKitExtensions.swipe, _swipe);
    _register(PilotKitExtensions.longPress, _longPress);
    _register(PilotKitExtensions.doubleTap, (params) async {
      final matcher = WidgetMatcher.fromJson(params);
      await _gestures.doubleTap(matcher);
      return PilotKitResponse.ok(<String, dynamic>{
        'message': 'Double tapped ${matcher.toJson()}',
      });
    });
    _register(PilotKitExtensions.navigate, (params) async {
      final data = await _navigation.navigate(
        params['action']?.toString() ?? 'pop',
        route: params['route']?.toString(),
        arguments: params['arguments'] is Map
            ? Map<String, dynamic>.from(params['arguments'] as Map)
            : null,
      );
      return PilotKitResponse.ok(data);
    });
    _register(PilotKitExtensions.rebuildSnapshot, (params) async {
      final tracker = RebuildTracker.instance;
      if (tracker == null) {
        return PilotKitResponse.ok(<String, dynamic>{
          'enabled': false,
          'message':
              'Rebuild tracking is disabled. Pass FlutterPilotKitConfiguration(enableRebuildTracking: true).',
        });
      }
      return PilotKitResponse.ok(
        tracker.snapshot(topLimit: _int(params['topLimit']) ?? 20),
      );
    });
  }

  void _register(
    String name,
    Future<Map<String, dynamic>> Function(Map<String, dynamic> params) handler,
  ) {
    registerServiceExtension(
      name: name,
      callback: (params) async {
        try {
          return await handler(params);
        } catch (error, stack) {
          return PilotKitResponse.error(error, stack);
        }
      },
    );
  }

  Future<Map<String, dynamic>> _waitForElement(
      Map<String, dynamic> params) async {
    final matcher = WidgetMatcher.fromJson(params);
    final expected = _bool(params['exists']) ?? true;
    final timeout = Duration(milliseconds: _int(params['timeoutMs']) ?? 5000);
    final interval = Duration(milliseconds: _int(params['intervalMs']) ?? 200);
    final deadline = DateTime.now().add(timeout);
    var attempts = 0;
    while (DateTime.now().isBefore(deadline)) {
      attempts++;
      final exists = _lookup.find(matcher) != null;
      if (exists == expected) {
        return PilotKitResponse.ok(<String, dynamic>{
          'matched': true,
          'exists': exists,
          'expected': expected,
          'attempts': attempts,
          'matcher': matcher.toJson(),
        });
      }
      await Future<void>.delayed(interval);
    }
    return PilotKitResponse.error(
      'Timed out after ${timeout.inMilliseconds}ms waiting for exists=$expected',
    )..addAll(<String, dynamic>{
        'matched': false,
        'expected': expected,
        'attempts': attempts,
        'matcher': matcher.toJson(),
      });
  }

  Future<Map<String, dynamic>> _drag(Map<String, dynamic> params) async {
    Offset? from;
    Offset? to;
    if (params.containsKey('fromX') && params.containsKey('fromY')) {
      from =
          Offset(_double(params['fromX']) ?? 0, _double(params['fromY']) ?? 0);
    }
    if (params.containsKey('toX') && params.containsKey('toY')) {
      to = Offset(_double(params['toX']) ?? 0, _double(params['toY']) ?? 0);
    }
    final matcher =
        from == null || to == null ? WidgetMatcher.fromJson(params) : null;
    await _gestures.drag(
      matcher: matcher,
      from: from,
      to: to,
      delta: Offset(
          _double(params['deltaX']) ?? 0, _double(params['deltaY']) ?? 0),
    );
    return PilotKitResponse.ok(<String, dynamic>{'message': 'Drag completed.'});
  }

  Future<Map<String, dynamic>> _swipe(Map<String, dynamic> params) async {
    final matcher = WidgetMatcher.fromJson(params);
    await _gestures.swipe(
      matcher,
      direction: params['direction']?.toString() ?? 'up',
      distance: _double(params['distance']) ?? 200,
    );
    return PilotKitResponse.ok(
        <String, dynamic>{'message': 'Swipe completed.'});
  }

  Future<Map<String, dynamic>> _longPress(Map<String, dynamic> params) async {
    final matcher = WidgetMatcher.fromJson(params);
    await _gestures.longPress(
      matcher,
      Duration(milliseconds: _int(params['duration']) ?? 500),
    );
    return PilotKitResponse.ok(
        <String, dynamic>{'message': 'Long press completed.'});
  }

  void _installErrorHooks() {
    final previousFlutterError = FlutterError.onError;
    FlutterError.onError = (details) {
      _logs.add(details.exceptionAsString(), isError: true);
      previousFlutterError?.call(details);
    };
    final previousPlatformError = PlatformDispatcher.instance.onError;
    PlatformDispatcher.instance.onError = (error, stack) {
      _logs.add('Uncaught platform error: $error\n$stack', isError: true);
      return previousPlatformError?.call(error, stack) ?? false;
    };
  }

  void _installTapFeedback() {
    if (_tapFeedbackEntry != null || _tapFeedbackController == null) return;
    OverlayState? overlay;
    void visit(Element element) {
      if (overlay != null) return;
      if (element is StatefulElement && element.state is OverlayState) {
        overlay = element.state as OverlayState;
        return;
      }
      element.visitChildren(visit);
    }

    rootElement?.visitChildren(visit);
    if (overlay == null) {
      addPostFrameCallback((_) => _installTapFeedback());
      return;
    }
    _tapFeedbackEntry = OverlayEntry(
      builder: (_) => TapFeedbackOverlay(controller: _tapFeedbackController!),
    );
    overlay!.insert(_tapFeedbackEntry!);
  }

  static bool? _bool(Object? value) {
    if (value is bool) return value;
    if (value == null) return null;
    return value.toString() == 'true';
  }

  static int? _int(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value == null) return null;
    return int.tryParse(value.toString());
  }

  static double? _double(Object? value) {
    if (value is double) return value;
    if (value is num) return value.toDouble();
    if (value == null) return null;
    return double.tryParse(value.toString());
  }
}
