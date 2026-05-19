import { Option, type Command } from 'commander';
import { attachMatcher, requireMatcher } from './common.js';
import { withClient } from './context.js';
import * as log from '../logging.js';
import { buildMatcher, isMatcherEmpty, type MatcherOptions } from '../matcher.js';

export function actionCommands(program: Command): void {
  attachMatcher(program.command('tap').description('Tap an element.')).action(async (opts: MatcherOptions) => {
    await withClient(program, async (c) => log.print(await c.tap(requireMatcher(opts))));
  });

  attachMatcher(program.command('double-tap').description('Double tap an element.')).action(async (opts: MatcherOptions) => {
    await withClient(program, async (c) => log.print(await c.doubleTap(requireMatcher(opts))));
  });

  attachMatcher(program.command('long-press').description('Long press an element.').option('--duration <ms>', 'Duration.', '500')).action(async (opts: MatcherOptions & { duration: string }) => {
    await withClient(program, async (c) => log.print(await c.longPress({ ...requireMatcher(opts), duration: Number(opts.duration) })));
  });

  attachMatcher(program.command('enter-text').description('Enter text.').requiredOption('--input <text>', 'Input text.')).action(async (opts: MatcherOptions & { input: string }) => {
    await withClient(program, async (c) => log.print(await c.enterText(requireMatcher(opts), opts.input)));
  });

  attachMatcher(program.command('scroll-to').description('Scroll to an element.')).action(async (opts: MatcherOptions) => {
    await withClient(program, async (c) => log.print(await c.scrollTo(requireMatcher(opts))));
  });

  attachMatcher(program.command('drag').description('Drag matcher by delta or absolute coordinates.').option('--delta-x <n>', 'Delta X.', '0').option('--delta-y <n>', 'Delta Y.', '0').option('--from-x <n>').option('--from-y <n>').option('--to-x <n>').option('--to-y <n>'))
    .action(async (opts: MatcherOptions & { deltaX: string; deltaY: string; fromX?: string; fromY?: string; toX?: string; toY?: string }) => {
      const matcher = buildMatcher(opts);
      const hasAbsolute = opts.fromX !== undefined && opts.fromY !== undefined && opts.toX !== undefined && opts.toY !== undefined;
      if (!hasAbsolute && isMatcherEmpty(matcher)) throw new Error('Drag requires matcher or from/to coordinates.');
      await withClient(program, async (c) => log.print(await c.drag({
        ...matcher,
        deltaX: Number(opts.deltaX),
        deltaY: Number(opts.deltaY),
        ...(opts.fromX ? { fromX: Number(opts.fromX) } : {}),
        ...(opts.fromY ? { fromY: Number(opts.fromY) } : {}),
        ...(opts.toX ? { toX: Number(opts.toX) } : {}),
        ...(opts.toY ? { toY: Number(opts.toY) } : {})
      })));
    });

  attachMatcher(program.command('swipe').description('Swipe from element.').addOption(new Option('--direction <dir>').choices(['up', 'down', 'left', 'right']).makeOptionMandatory()).option('--distance <n>', 'Distance.', '200'))
    .action(async (opts: MatcherOptions & { direction: string; distance: string }) => {
      await withClient(program, async (c) => log.print(await c.swipe({ ...requireMatcher(opts), direction: opts.direction, distance: Number(opts.distance) })));
    });

  program.command('navigate').description('Drive Navigator.').addOption(new Option('--action <action>').choices(['push', 'pop', 'replace', 'pushReplacement', 'popUntil']).makeOptionMandatory()).option('--route <name>').option('--arguments <json>')
    .action(async (opts: { action: string; route?: string; arguments?: string }) => {
      await withClient(program, async (c) => log.print(await c.navigate({
        action: opts.action,
        ...(opts.route ? { route: opts.route } : {}),
        ...(opts.arguments ? { arguments: JSON.parse(opts.arguments) } : {})
      })));
    });

  program.command('hot-reload').description('Trigger Flutter hot reload.').action(async () => {
    await withClient(program, async (c) => {
      const ok = await c.hotReload();
      if (ok) log.ok('hot reload succeeded');
      else {
        log.fail('hot reload failed');
        process.exitCode = 1;
      }
    });
  });
}
