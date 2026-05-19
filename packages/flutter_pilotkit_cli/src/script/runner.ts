import { promises as fs } from 'node:fs';
import path from 'node:path';
import YAML from 'yaml';
import { scriptSchema, type PilotScript, type PilotStep } from './schema.js';
import { screenshotPath } from '../commands/inspect.js';
import type { VmClient } from '../vm/client.js';

export async function loadScript(file: string): Promise<PilotScript> {
  const raw = await fs.readFile(file, 'utf8');
  return scriptSchema.parse(YAML.parse(raw));
}

export async function runScript(client: VmClient, script: PilotScript): Promise<{ ok: boolean; steps: number }> {
  let completed = 0;
  for (const step of script.steps) {
    const retries = step.retries ?? 0;
    let ok = false;
    let lastError: unknown;
    for (let attempt = 0; attempt <= retries; attempt++) {
      try {
        await runStep(client, step);
        ok = true;
        break;
      } catch (error) {
        lastError = error;
      }
    }
    if (!ok) {
      if (script.stopOnFailure) throw lastError;
    } else {
      completed++;
    }
  }
  return { ok: completed === script.steps.length, steps: completed };
}

async function runStep(client: VmClient, step: PilotStep): Promise<void> {
  const matcher = step.matcher ?? {};
  switch (step.action) {
    case 'tap': await client.tap(matcher); return;
    case 'double-tap': await client.doubleTap(matcher); return;
    case 'long-press': await client.longPress({ ...matcher, duration: step.duration ?? 500 }); return;
    case 'enter-text': await client.enterText(matcher, step.input ?? ''); return;
    case 'scroll-to': await client.scrollTo(matcher); return;
    case 'drag': await client.drag({ ...matcher, deltaX: step.deltaX ?? 0, deltaY: step.deltaY ?? 0 }); return;
    case 'swipe': await client.swipe({ ...matcher, direction: step.direction ?? 'up', distance: step.distance ?? 200 }); return;
    case 'navigate': await client.navigate({ action: step.route ? 'push' : 'pop', route: step.route, arguments: step.arguments }); return;
    case 'assert-element': await client.assertElement(matcher, step.exists ?? true); return;
    case 'wait-for-element': await client.waitForElement(matcher, { exists: step.exists ?? true, timeoutMs: step.timeoutMs ?? 5000, intervalMs: step.intervalMs ?? 200 }); return;
    case 'get-logs': await client.getLogs(); return;
    case 'hot-reload': await client.hotReload(); return;
    case 'take-screenshots': {
      const response = await client.screenshots();
      const output = step.output ?? './pilotkit-shot.png';
      const shots: string[] = response.screenshots ?? [];
      for (let i = 0; i < shots.length; i++) {
        const file = screenshotPath(output, i, shots.length, step.numbered === true);
        await fs.mkdir(path.dirname(file), { recursive: true });
        await fs.writeFile(file, Buffer.from(shots[i]!, 'base64'));
      }
    }
  }
}
