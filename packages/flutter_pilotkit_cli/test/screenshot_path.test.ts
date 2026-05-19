import { describe, expect, it } from 'vitest';
import { screenshotPath } from '../src/commands/inspect.js';

describe('screenshotPath', () => {
  it('keeps single view path by default', () => {
    expect(screenshotPath('/tmp/a.png', 0, 1, false)).toBe('/tmp/a.png');
  });

  it('numbers additional views', () => {
    expect(screenshotPath('/tmp/a.png', 2, 3, false)).toBe('/tmp/a_2.png');
  });
});
