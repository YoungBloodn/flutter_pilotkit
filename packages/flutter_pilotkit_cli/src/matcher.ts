import type { Matcher } from './protocol.js';

export type MatcherOptions = {
  uid?: string;
  path?: string;
  key?: string;
  text?: string;
  type?: string;
  x?: string | number;
  y?: string | number;
  focused?: boolean;
};

export function buildMatcher(options: MatcherOptions): Matcher {
  const matcher: Matcher = {};
  for (const field of ['uid', 'path', 'key', 'text', 'type'] as const) {
    const value = options[field];
    if (value !== undefined) matcher[field] = value;
  }
  if (options.x !== undefined) matcher.x = numberOption(options.x, 'x');
  if (options.y !== undefined) matcher.y = numberOption(options.y, 'y');
  if (options.focused === true) matcher.focused = true;
  return matcher;
}

export function isMatcherEmpty(matcher: Matcher): boolean {
  return Object.keys(matcher).length === 0;
}

function numberOption(value: string | number, name: string): number {
  const n = typeof value === 'number' ? value : Number(value);
  if (!Number.isFinite(n)) throw new Error(`Invalid --${name}: ${value}`);
  return n;
}
