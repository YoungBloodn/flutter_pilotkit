import type { Command } from 'commander';
import { resolveTarget } from '../registry/target.js';
import { VmClient } from '../vm/client.js';

export async function withClient<T>(program: Command, run: (client: VmClient) => Promise<T>): Promise<T> {
  const uri = await resolveTarget(program.optsWithGlobals());
  const client = new VmClient(uri);
  await client.connect();
  try {
    return await run(client);
  } finally {
    client.close();
  }
}
