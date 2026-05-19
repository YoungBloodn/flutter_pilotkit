import { describe, expect, it } from 'vitest';
import { buildMatcher, isMatcherEmpty } from '../src/matcher.js';

describe('buildMatcher', () => {
  it('builds stable matcher fields', () => {
    expect(buildMatcher({ key: 'submit', x: '2', y: 3 })).toEqual({ key: 'submit', x: 2, y: 3 });
  });

  it('detects empty matcher', () => {
    expect(isMatcherEmpty(buildMatcher({}))).toBe(true);
  });
});
