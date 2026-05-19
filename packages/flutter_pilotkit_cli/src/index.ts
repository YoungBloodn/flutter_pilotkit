#!/usr/bin/env node
import { Command } from 'commander';
import { actionCommands } from './commands/actions.js';
import { debugSessionCommands } from './commands/debug_session.js';
import { inspectCommands } from './commands/inspect.js';
import { powerCommands } from './commands/power.js';
import { setJsonMode, fail } from './logging.js';
import { VERSION } from './protocol.js';

const program = new Command();

program
  .name(process.argv[1]?.endsWith('/fpk') ? 'fpk' : 'flutter_pilotkit_cli')
  .description('Drive a running Flutter app through Flutter PilotKit VM Service extensions.')
  .version(VERSION)
  .option('--uri <uri>', 'VM Service WebSocket URI.')
  .option('--json', 'Print machine-readable JSON.');

program.hook('preAction', (cmd) => setJsonMode(cmd.optsWithGlobals().json === true));

inspectCommands(program);
actionCommands(program);
powerCommands(program);
debugSessionCommands(program);

try {
  await program.parseAsync(process.argv);
} catch (error) {
  fail((error as Error).message);
  process.exitCode = 1;
}
