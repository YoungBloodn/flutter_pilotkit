import { describe, expect, it } from 'vitest';
import {
  buildBugReport,
  pickInterestingLines,
  redactSecrets,
  sanitizeForDisk
} from '../src/commands/debug_session.js';

describe('pickInterestingLines', () => {
  it('matches lines case-insensitively', () => {
    expect(pickInterestingLines(['abc', 'Failed assertion', 'GET /api/user'], ['failed', '/API/'])).toEqual([
      'Failed assertion',
      'GET /api/user'
    ]);
  });
});

describe('buildBugReport', () => {
  it('summarizes captured logs and screenshots', () => {
    const report = buildBugReport(
      {
        outDir: '/tmp/pilotkit',
        label: 'profile bug',
        createdAt: '2026-05-19T00:00:00.000Z',
        logs: {
          ok: true,
          value: {
            logs: [
              { message: 'data tracker eid:bottom_tab_click' },
              { message: 'GET /api/user/info response 200' }
            ]
          }
        },
        interactiveElements: { ok: true, value: { elements: [{ text: 'mine' }] } },
        elementTree: { ok: true, value: {} },
        rebuildSnapshot: { ok: true, value: {} },
        screenshots: { ok: true, value: { screenshots: ['abc'] } },
        screenshotFiles: ['/tmp/pilotkit/screenshot_0.png']
      },
      20
    );

    expect(report).toContain('Label: profile bug');
    expect(report).toContain('Interactive elements: 1');
    expect(report).toContain('screenshot_0.png');
    expect(report).toContain('/api/user/info');
  });
});

describe('redactSecrets', () => {
  it('redacts auth headers and sensitive query params', () => {
    const text = "curl -H 'Authorization: InkeV1 abc' 'https://a.test/path?sid=secret&smid=device&uid=1'";
    const redacted = redactSecrets(text);
    expect(redacted).toContain('Authorization: <redacted>');
    expect(redacted).toContain('sid=<redacted>');
    expect(redacted).toContain('smid=<redacted>');
    expect(redacted).toContain('uid=1');
    expect(redacted).not.toContain('InkeV1 abc');
    expect(redacted).not.toContain('secret');
    expect(redacted).not.toContain('device');
  });
});

describe('sanitizeForDisk', () => {
  it('recursively redacts sensitive object keys', () => {
    expect(sanitizeForDisk({ sid: 'secret', nested: { token: 'abc', url: 'https://a.test?oaid=xyz' } })).toEqual({
      sid: '<redacted>',
      nested: { token: '<redacted>', url: 'https://a.test?oaid=<redacted>' }
    });
  });
});
