export const VERSION = '1.0.6';

export const PilotExtensions = {
  interactiveElements: 'flutter_pilotkit.interactiveElements',
  elementTree: 'flutter_pilotkit.elementTree',
  assertElement: 'flutter_pilotkit.assertElement',
  waitForElement: 'flutter_pilotkit.waitForElement',
  tap: 'flutter_pilotkit.tap',
  enterText: 'flutter_pilotkit.enterText',
  scrollTo: 'flutter_pilotkit.scrollTo',
  getLogs: 'flutter_pilotkit.getLogs',
  clearLogs: 'flutter_pilotkit.clearLogs',
  takeScreenshots: 'flutter_pilotkit.takeScreenshots',
  drag: 'flutter_pilotkit.drag',
  swipe: 'flutter_pilotkit.swipe',
  longPress: 'flutter_pilotkit.longPress',
  doubleTap: 'flutter_pilotkit.doubleTap',
  navigate: 'flutter_pilotkit.navigate',
  rebuildSnapshot: 'flutter_pilotkit.rebuild.snapshot'
} as const;

export type Matcher = {
  uid?: string;
  path?: string;
  key?: string;
  text?: string;
  type?: string;
  x?: number;
  y?: number;
  focused?: boolean;
};
