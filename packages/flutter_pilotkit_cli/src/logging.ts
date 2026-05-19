import chalk from 'chalk';

let jsonMode = false;

export function setJsonMode(enabled: boolean): void {
  jsonMode = enabled;
}

export function data(value: unknown): void {
  process.stdout.write(JSON.stringify(value, null, 2) + '\n');
}

export function ok(message: string, value?: unknown): void {
  if (jsonMode) {
    data({ ok: true, message, ...(value === undefined ? {} : { data: value }) });
  } else {
    process.stdout.write(chalk.green('OK ') + message + '\n');
  }
}

export function fail(message: string): void {
  if (jsonMode) data({ ok: false, error: message });
  else process.stderr.write(chalk.red('ERR ') + message + '\n');
}

export function print(value: unknown, formatter?: () => string): void {
  if (jsonMode) data(value);
  else {
    const text =
      formatter ? formatter() : typeof value === 'string' ? value : JSON.stringify(value, null, 2);
    process.stdout.write(text + '\n');
  }
}
