import type { Command } from 'commander';
import { buildMatcher, isMatcherEmpty, type MatcherOptions } from '../matcher.js';
import type { Matcher } from '../protocol.js';

export function attachMatcher(command: Command): Command {
  return command
    .option('--uid <uid>', 'Match uid from get-element-tree.')
    .option('--path <path>', 'Match path from get-element-tree.')
    .option('--key <key>', 'Match ValueKey<String>.')
    .option('--text <text>', 'Match visible text.')
    .option('--type <type>', 'Match widget type.')
    .option('--x <x>', 'Logical x coordinate.')
    .option('--y <y>', 'Logical y coordinate.')
    .option('--focused', 'Match focused element.');
}

export function requireMatcher(options: MatcherOptions): Matcher {
  const matcher = buildMatcher(options);
  if (isMatcherEmpty(matcher)) {
    throw new Error('Provide --uid, --path, --key, --text, --type, --x/--y, or --focused.');
  }
  return matcher;
}
