import type { Command } from 'commander';
import { promises as fs } from 'node:fs';
import path from 'node:path';
import { withClient } from './context.js';
import { screenshotPath } from './inspect.js';
import * as log from '../logging.js';
import type { VmClient } from '../vm/client.js';

type CaptureResult = {
  ok: boolean;
  value?: unknown;
  error?: string;
};

type DebugArtifacts = {
  outDir: string;
  label: string;
  createdAt: string;
  logs: CaptureResult;
  interactiveElements: CaptureResult;
  elementTree: CaptureResult;
  rebuildSnapshot: CaptureResult;
  screenshots: CaptureResult;
  screenshotFiles: string[];
};

export function debugSessionCommands(program: Command): void {
  const debug = program
    .command('debug-session')
    .description('Collect a reproducible Flutter PilotKit bug investigation bundle.');

  debug
    .command('start')
    .description('Clear captured runtime logs before reproducing a bug.')
    .option('-o, --out <dir>', 'Directory to write the session marker.', defaultDebugDir())
    .option('--note <text>', 'Short note for this reproduction.')
    .action(async (opts: { out: string; note?: string }) => {
      await withClient(program, async (client) => {
        await client.clearLogs();
        await fs.mkdir(opts.out, { recursive: true });
        const marker = {
          startedAt: new Date().toISOString(),
          note: opts.note ?? '',
          next: 'Reproduce the bug in the app, then run debug-session collect.'
        };
        await fs.writeFile(path.join(opts.out, 'session_start.json'), JSON.stringify(marker, null, 2));
        log.ok('debug session started; reproduce the issue now.', {
          outDir: opts.out,
          marker: path.join(opts.out, 'session_start.json')
        });
      });
    });

  debug
    .command('collect')
    .description('Collect logs, UI tree, screenshots, rebuild snapshot, and a Markdown report.')
    .requiredOption('-o, --out <dir>', 'Directory to write debug artifacts.')
    .option('--label <text>', 'Human-readable issue label.', 'flutter-pilotkit-debug')
    .option('--log-limit <n>', 'Max log entries to include in the report.', '120')
    .option('--top-rebuilds <n>', 'Top rebuild hotspots to request.', '20')
    .option('--no-screenshots', 'Skip screenshot capture.')
    .action(
      async (opts: {
        out: string;
        label: string;
        logLimit: string;
        topRebuilds: string;
        screenshots?: boolean;
      }) => {
        await withClient(program, async (client) => {
          const artifacts = await collectDebugArtifacts(client, {
            outDir: opts.out,
            label: opts.label,
            logLimit: Number(opts.logLimit),
            topRebuilds: Number(opts.topRebuilds),
            screenshots: opts.screenshots !== false
          });
          log.ok('debug artifacts collected.', {
            outDir: artifacts.outDir,
            report: path.join(artifacts.outDir, 'bug_report.md'),
            screenshots: artifacts.screenshotFiles
          });
        });
      }
    );
}

export async function collectDebugArtifacts(
  client: VmClient,
  options: {
    outDir: string;
    label: string;
    logLimit: number;
    topRebuilds: number;
    screenshots: boolean;
  }
): Promise<DebugArtifacts> {
  await fs.mkdir(options.outDir, { recursive: true });

  const artifacts: DebugArtifacts = {
    outDir: options.outDir,
    label: options.label,
    createdAt: new Date().toISOString(),
    logs: await captureStep(() => client.getLogs()),
    interactiveElements: await captureStep(() => client.getInteractiveElements()),
    elementTree: await captureStep(() => client.getElementTree()),
    rebuildSnapshot: await captureStep(() => client.rebuildSnapshot(options.topRebuilds)),
    screenshots: { ok: false, error: 'Screenshot capture skipped.' },
    screenshotFiles: []
  };

  if (options.screenshots) {
    artifacts.screenshots = await captureStep(() => client.screenshots());
    artifacts.screenshotFiles = await writeScreenshots(options.outDir, artifacts.screenshots);
  }

  await writeJson(path.join(options.outDir, 'logs.json'), artifacts.logs);
  await writeJson(path.join(options.outDir, 'interactive_elements.json'), artifacts.interactiveElements);
  await writeJson(path.join(options.outDir, 'element_tree.json'), artifacts.elementTree);
  await writeJson(path.join(options.outDir, 'rebuild_snapshot.json'), artifacts.rebuildSnapshot);
  await writeJson(path.join(options.outDir, 'screenshots.json'), artifacts.screenshots);
  await writeJson(path.join(options.outDir, 'manifest.json'), {
    label: artifacts.label,
    createdAt: artifacts.createdAt,
    files: {
      report: 'bug_report.md',
      logs: 'logs.json',
      interactiveElements: 'interactive_elements.json',
      elementTree: 'element_tree.json',
      rebuildSnapshot: 'rebuild_snapshot.json',
      screenshots: artifacts.screenshotFiles.map((file) => path.relative(options.outDir, file))
    }
  });
  await fs.writeFile(
    path.join(options.outDir, 'bug_report.md'),
    buildBugReport(artifacts, options.logLimit)
  );

  return artifacts;
}

export function buildBugReport(artifacts: DebugArtifacts, logLimit: number): string {
  const logs = readLogs(artifacts.logs);
  const logLines = logs.map((entry) => redactSecrets(stringifyLogEntry(entry)));
  const recentLogs = logLines.slice(-logLimit);
  const networkLines = pickInterestingLines(logLines, [
    'IKRequest',
    'RequestType',
    'response',
    'statusCode',
    'isNotSuccess',
    'https://',
    'http://',
    '/api/'
  ]);
  const errorLines = pickInterestingLines(logLines, [
    'Exception',
    'Error',
    'Failed assertion',
    'Failed',
    'ERR ',
    'isNotSuccess'
  ]);
  const routeLines = pickInterestingLines(logLines, [
    'router',
    'route',
    'Navigator',
    'page_show',
    'data tracker',
    'click',
    'tap'
  ]);
  const elementCount = countItems(artifacts.interactiveElements, 'elements');
  const screenshotList = artifacts.screenshotFiles.length === 0
    ? '- none'
    : artifacts.screenshotFiles.map((file) => `- ${path.basename(file)}`).join('\n');

  return `# PilotKit Debug Report

## Session

- Label: ${artifacts.label}
- Created: ${artifacts.createdAt}
- Logs: ${logs.length}
- Interactive elements: ${elementCount ?? 'unknown'}
- Screenshots:
${screenshotList}

## Facts Collected

- Runtime logs were captured from Flutter PilotKit.
- Current interactive element list was captured from the running app.
- Current element tree was captured from the running app.
- Rebuild hotspot snapshot was requested.
- Screenshot capture ${artifacts.screenshots.ok ? 'succeeded' : `did not complete: ${artifacts.screenshots.error}`}.

## Likely Navigation / Operation Trail

${formatLines(routeLines, 40)}

## Network / API Clues

${formatLines(networkLines, 60)}

## Errors / Assertions

${formatLines(errorLines, 40)}

## Recent Logs

${formatLines(recentLogs, logLimit)}

## Suggested Debug Workflow

1. Read \`logs.json\` first for raw runtime evidence.
2. Open the screenshot files to confirm the visible UI state.
3. Use \`interactive_elements.json\` and \`element_tree.json\` to identify the active page and tappable widgets.
4. Use \`rebuild_snapshot.json\` when the issue looks like stale UI state or repeated rebuilds.
5. Separate facts from guesses before editing business code.
`;
}

export function pickInterestingLines(lines: string[], needles: string[]): string[] {
  const loweredNeedles = needles.map((needle) => needle.toLowerCase());
  return lines.filter((line) => {
    const lower = line.toLowerCase();
    return loweredNeedles.some((needle) => lower.includes(needle));
  });
}

export function redactSecrets(text: string): string {
  return text
    .replace(/((?:Authorization|Cookie|Set-Cookie):\s*)[^'"\r\n]+/gi, '$1<redacted>')
    .replace(/([?&](?:sid|smid|oaid|token|access_token|refresh_token|sign|signature|auth|authorization)=)[^&"'\s]+/gi, '$1<redacted>')
    .replace(/("(?:sid|smid|oaid|token|access_token|refresh_token|sign|signature|auth|authorization)"\s*:\s*")[^"]*(")/gi, '$1<redacted>$2');
}

export function sanitizeForDisk(value: unknown): unknown {
  if (typeof value === 'string') return redactSecrets(value);
  if (Array.isArray(value)) return value.map((item) => sanitizeForDisk(item));
  if (!value || typeof value !== 'object') return value;

  const output: Record<string, unknown> = {};
  for (const [key, child] of Object.entries(value)) {
    if (/^(authorization|cookie|set-cookie|sid|smid|oaid|token|access_token|refresh_token|sign|signature|auth)$/i.test(key)) {
      output[key] = '<redacted>';
    } else {
      output[key] = sanitizeForDisk(child);
    }
  }
  return output;
}

async function captureStep(run: () => Promise<unknown>): Promise<CaptureResult> {
  try {
    return { ok: true, value: await run() };
  } catch (error) {
    return { ok: false, error: (error as Error).message };
  }
}

async function writeScreenshots(outDir: string, screenshots: CaptureResult): Promise<string[]> {
  if (!screenshots.ok) return [];
  const shots = screenshotValues(screenshots.value);
  const saved: string[] = [];
  for (let i = 0; i < shots.length; i++) {
    const file = screenshotPath(path.join(outDir, 'screenshot.png'), i, shots.length, true);
    await fs.writeFile(file, Buffer.from(shots[i]!, 'base64'));
    saved.push(file);
  }
  return saved;
}

function screenshotValues(value: unknown): string[] {
  if (!value || typeof value !== 'object') return [];
  const screenshots = (value as { screenshots?: unknown }).screenshots;
  return Array.isArray(screenshots) ? screenshots.filter((item): item is string => typeof item === 'string') : [];
}

function readLogs(result: CaptureResult): unknown[] {
  if (!result.ok || !result.value || typeof result.value !== 'object') return [];
  const logs = (result.value as { logs?: unknown }).logs;
  return Array.isArray(logs) ? logs : [];
}

function stringifyLogEntry(entry: unknown): string {
  if (typeof entry === 'string') return entry;
  try {
    return JSON.stringify(entry);
  } catch {
    return String(entry);
  }
}

function countItems(result: CaptureResult, key: string): number | undefined {
  if (!result.ok || !result.value || typeof result.value !== 'object') return undefined;
  const value = (result.value as Record<string, unknown>)[key];
  return Array.isArray(value) ? value.length : undefined;
}

function formatLines(lines: string[], limit: number): string {
  const selected = lines.slice(-limit);
  if (selected.length === 0) return '- none';
  return selected.map((line) => `- ${truncateLine(line, 500)}`).join('\n');
}

function truncateLine(line: string, max: number): string {
  return line.length <= max ? line : `${line.slice(0, max - 3)}...`;
}

function defaultDebugDir(): string {
  return path.join(process.cwd(), '.pilotkit-debug');
}

async function writeJson(file: string, value: unknown): Promise<void> {
  await fs.writeFile(file, JSON.stringify(sanitizeForDisk(value), null, 2));
}
