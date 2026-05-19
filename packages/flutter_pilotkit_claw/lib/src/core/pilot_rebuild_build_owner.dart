import 'package:flutter/widgets.dart';
import 'package:flutter_pilotkit_claw/src/diagnostics/rebuild_tracker.dart';
import 'package:flutter_pilotkit_claw/src/tree/element_tree_collector.dart';

class PilotRebuildBuildOwner extends BuildOwner {
  PilotRebuildBuildOwner({
    required this.realFocusManager,
    required super.onBuildScheduled,
  }) : super(focusManager: FocusManager());

  final FocusManager realFocusManager;

  @override
  FocusManager get focusManager => realFocusManager;

  @override
  void buildScope(Element context, [VoidCallback? callback]) {
    final widget = context.widget;
    RebuildTracker.instance?.record(
      widget.runtimeType.toString(),
      ElementTreeCollector.keyOf(widget.key),
    );
    super.buildScope(context, callback);
  }
}
