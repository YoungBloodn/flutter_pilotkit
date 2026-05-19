import { watch } from 'node:fs';
import readline from 'node:readline/promises';
import type { Command } from 'commander';
import { withClient } from './context.js';
import { loadScript, runScript } from '../script/runner.js';
import * as log from '../logging.js';

export function powerCommands(program: Command): void {
  program.command('run').description('Run a YAML PilotKit script.').argument('<file>').action(async (file: string) => {
    await withClient(program, async (client) => {
      const script = await loadScript(file);
      log.print(await runScript(client, script));
    });
  });

  program.command('repl').description('Small interactive REPL.').action(async () => {
    await withClient(program, async (client) => {
      const rl = readline.createInterface({ input: process.stdin, output: process.stdout });
      while (true) {
        const line = (await rl.question('fpk> ')).trim();
        if (line === 'exit' || line === 'quit') break;
        if (line === 'elements') log.print(await client.getInteractiveElements());
        else if (line === 'tree') log.print(await client.getElementTree());
        else if (line === 'logs') log.print(await client.getLogs());
        else if (line === 'reload') log.print({ success: await client.hotReload() });
        else process.stdout.write('commands: elements, tree, logs, reload, exit\n');
      }
      rl.close();
    });
  });

  program.command('watch').description('Poll logs/rebuilds until interrupted.').option('--logs').option('--rebuilds').option('--interval <ms>', 'Interval.', '1000').action(async (opts: { logs?: boolean; rebuilds?: boolean; interval: string }) => {
    await withClient(program, async (client) => {
      const interval = Number(opts.interval);
      const timer = setInterval(async () => {
        if (opts.logs) log.print(await client.getLogs());
        if (opts.rebuilds) log.print(await client.rebuildSnapshot(20));
      }, interval);
      await new Promise<void>((resolve) => process.once('SIGINT', () => resolve()));
      clearInterval(timer);
    });
  });

  program.command('connect').description('Persist VM Service URI to .vm_service_uri.').requiredOption('--uri <uri>').action(async (opts: { uri: string }) => {
    await import('node:fs/promises').then((fs) => fs.writeFile('.vm_service_uri', opts.uri + '\n'));
    log.ok('saved .vm_service_uri');
  });

  program.command('help-ai').description('Print machine-readable command summary.').action(() => {
    log.print({
      matchers: ['uid', 'path', 'key', 'text', 'type', 'x/y', 'focused'],
      commands: ['doctor', 'get-interactive-elements', 'get-element-tree', 'tap', 'enter-text', 'scroll-to', 'drag', 'swipe', 'navigate', 'get-logs', 'take-screenshots', 'run']
    });
  });
}
