import { z } from 'zod';

const matcher = z.object({
  uid: z.string().optional(),
  path: z.string().optional(),
  key: z.string().optional(),
  text: z.string().optional(),
  type: z.string().optional(),
  x: z.number().optional(),
  y: z.number().optional(),
  focused: z.boolean().optional()
});

export const stepSchema = z.object({
  name: z.string().optional(),
  action: z.enum([
    'tap',
    'double-tap',
    'long-press',
    'enter-text',
    'scroll-to',
    'drag',
    'swipe',
    'navigate',
    'assert-element',
    'wait-for-element',
    'get-logs',
    'take-screenshots',
    'hot-reload'
  ]),
  matcher: matcher.optional(),
  input: z.string().optional(),
  exists: z.boolean().optional(),
  timeoutMs: z.number().optional(),
  intervalMs: z.number().optional(),
  deltaX: z.number().optional(),
  deltaY: z.number().optional(),
  direction: z.enum(['up', 'down', 'left', 'right']).optional(),
  distance: z.number().optional(),
  duration: z.number().optional(),
  route: z.string().optional(),
  arguments: z.record(z.unknown()).optional(),
  output: z.string().optional(),
  numbered: z.boolean().optional(),
  retries: z.number().int().min(0).optional()
});

export const scriptSchema = z.object({
  stopOnFailure: z.boolean().default(true),
  steps: z.array(stepSchema).min(1)
});

export type PilotScript = z.infer<typeof scriptSchema>;
export type PilotStep = z.infer<typeof stepSchema>;
