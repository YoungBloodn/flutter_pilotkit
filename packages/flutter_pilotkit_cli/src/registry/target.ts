import { promises as fs } from 'node:fs';
import path from 'node:path';

export async function resolveTarget(options: { uri?: string }, cwd = process.cwd()): Promise<string> {
  if (options.uri) return options.uri;
  if (process.env.FLUTTER_PILOTKIT_URI) return process.env.FLUTTER_PILOTKIT_URI;
  const file = await findAncestorFile('.vm_service_uri', cwd);
  if (file) {
    const value = (await fs.readFile(file, 'utf8')).trim().replace(/^['"]|['"]$/g, '');
    if (value) return value;
  }
  throw new Error('No VM Service URI. Pass --uri, set FLUTTER_PILOTKIT_URI, or create .vm_service_uri.');
}

export async function findAncestorFile(name: string, start: string): Promise<string | null> {
  let current = path.resolve(start);
  while (true) {
    const candidate = path.join(current, name);
    try {
      await fs.access(candidate);
      return candidate;
    } catch {
      const parent = path.dirname(current);
      if (parent === current) return null;
      current = parent;
    }
  }
}
