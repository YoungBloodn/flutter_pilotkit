abstract final class PilotKitExtensions {
  static const prefix = 'flutter_pilotkit';
  static const rpcPrefix = 'ext.flutter.$prefix';

  static const interactiveElements = '$prefix.interactiveElements';
  static const elementTree = '$prefix.elementTree';
  static const assertElement = '$prefix.assertElement';
  static const waitForElement = '$prefix.waitForElement';
  static const tap = '$prefix.tap';
  static const enterText = '$prefix.enterText';
  static const scrollTo = '$prefix.scrollTo';
  static const getLogs = '$prefix.getLogs';
  static const clearLogs = '$prefix.clearLogs';
  static const takeScreenshots = '$prefix.takeScreenshots';
  static const drag = '$prefix.drag';
  static const swipe = '$prefix.swipe';
  static const longPress = '$prefix.longPress';
  static const doubleTap = '$prefix.doubleTap';
  static const navigate = '$prefix.navigate';
  static const rebuildSnapshot = '$prefix.rebuild.snapshot';

  static const probeRpc = 'ext.flutter.$interactiveElements';
}
