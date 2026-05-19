import type { Command } from 'commander';
import { promises as fs } from 'node:fs';
import path from 'node:path';
import { attachMatcher, requireMatcher } from './common.js';
import { withClient } from './context.js';
import * as log from '../logging.js';
import type { MatcherOptions } from '../matcher.js';

export function inspectCommands(program: Command): void {
  program.command('doctor').description('Connect and print PilotKit status.').action(async () => {
    await withClient(program, async () => log.ok('Flutter PilotKit runtime is reachable.'));
  });

  program.command('get-interactive-elements').description('List visible interactive elements.').action(async () => {
    await withClient(program, async (c) => log.print(await c.getInteractiveElements()));
  });

  program.command('get-element-tree').description('Print the structured element tree.').action(async () => {
    await withClient(program, async (c) => log.print(await c.getElementTree()));
  });

  attachMatcher(program.command('assert-element').description('Assert element exists.').option('--missing', 'Expect absence.'))
    .action(async (opts: MatcherOptions & { missing?: boolean }) => {
      await withClient(program, async (c) => log.print(await c.assertElement(requireMatcher(opts), opts.missing !== true)));
    });

  attachMatcher(program.command('wait-for-element').description('Wait for element existence.').option('--gone', 'Wait for absence.').option('--timeout <ms>', 'Timeout.', '5000').option('--interval <ms>', 'Interval.', '200'))
    .action(async (opts: MatcherOptions & { gone?: boolean; timeout: string; interval: string }) => {
      await withClient(program, async (c) => log.print(await c.waitForElement(requireMatcher(opts), {
        exists: opts.gone !== true,
        timeoutMs: Number(opts.timeout),
        intervalMs: Number(opts.interval)
      })));
    });

  program.command('get-logs').description('Print captured logs.').option('--limit <n>', 'Last N entries.').action(async (opts: { limit?: string }) => {
    await withClient(program, async (c) => {
      const response = await c.getLogs();
      const entries = Array.isArray(response.logs) ? response.logs : [];
      const limit = opts.limit ? Number(opts.limit) : entries.length;
      log.print({ count: entries.slice(-limit).length, logs: entries.slice(-limit) });
    });
  });

  program.command('clear-logs').description('Clear captured logs.').action(async () => {
    await withClient(program, async (c) => log.print(await c.clearLogs()));
  });

  program.command('get-rebuild-snapshot').description('Print rebuild hotspot snapshot.').option('--top-limit <n>', 'Top N.', '20').action(async (opts: { topLimit: string }) => {
    await withClient(program, async (c) => log.print(await c.rebuildSnapshot(Number(opts.topLimit))));
  });

  program.command('take-screenshots').description('Save screenshots.').requiredOption('-o, --output <path>', 'Output PNG path.').option('--numbered', 'Always append _N.').action(async (opts: { output: string; numbered?: boolean }) => {
    await withClient(program, async (c) => {
      const response = await c.screenshots();
      const shots: string[] = response.screenshots ?? [];
      const saved: string[] = [];
      for (let i = 0; i < shots.length; i++) {
        const file = screenshotPath(opts.output, i, shots.length, opts.numbered === true);
        await fs.mkdir(path.dirname(file), { recursive: true });
        await fs.writeFile(file, Buffer.from(shots[i]!, 'base64'));
        saved.push(file);
      }
      log.ok(`saved ${saved.length} screenshot(s)`, saved);
    });
  });
}

export function screenshotPath(output: string, index: number, total: number, numbered: boolean): string {
  if (!numbered && (total === 1 || index === 0)) return output;
  const ext = path.extname(output);
  const base = ext ? output.slice(0, -ext.length) : output;
  return `${base}_${index}${ext}`;
}
