import WebSocket from 'ws';
import { PilotExtensions, type Matcher } from '../protocol.js';

type Pending = {
  resolve: (value: any) => void;
  reject: (error: Error) => void;
};

export class VmClient {
  private ws?: WebSocket;
  private id = 1;
  private isolateId?: string;
  private pending = new Map<number, Pending>();

  constructor(private readonly uri: string) {}

  async connect(): Promise<void> {
    this.ws = new WebSocket(this.uri);
    this.ws.on('message', (raw) => this.onMessage(raw.toString()));
    await new Promise<void>((resolve, reject) => {
      this.ws!.once('open', () => resolve());
      this.ws!.once('error', reject);
    });
    const vm = await this.request('getVM');
    for (const isolate of vm.isolates ?? []) {
      const detail = await this.request('getIsolate', { isolateId: isolate.id });
      if ((detail.extensionRPCs ?? []).includes(`ext.flutter.${PilotExtensions.interactiveElements}`)) {
        this.isolateId = isolate.id;
        return;
      }
    }
    throw new Error('No isolate exposes Flutter PilotKit extensions.');
  }

  close(): void {
    this.ws?.close();
  }

  async extension(name: string, args: Record<string, unknown> = {}): Promise<any> {
    if (!this.isolateId) throw new Error('Not connected.');
    const result = await this.request(`ext.flutter.${name}`, {
      isolateId: this.isolateId,
      ...args
    });
    const json = result.json ?? result;
    if (json.status === 'Error') throw new Error(String(json.error ?? 'Extension failed'));
    return json;
  }

  getInteractiveElements(): Promise<any> { return this.extension(PilotExtensions.interactiveElements); }
  getElementTree(): Promise<any> { return this.extension(PilotExtensions.elementTree); }
  tap(m: Matcher): Promise<any> { return this.extension(PilotExtensions.tap, m as any); }
  enterText(m: Matcher, input: string): Promise<any> { return this.extension(PilotExtensions.enterText, { ...m, input }); }
  scrollTo(m: Matcher): Promise<any> { return this.extension(PilotExtensions.scrollTo, m as any); }
  assertElement(m: Matcher, exists: boolean): Promise<any> { return this.extension(PilotExtensions.assertElement, { ...m, exists }); }
  waitForElement(m: Matcher, options: { exists: boolean; timeoutMs: number; intervalMs: number }): Promise<any> {
    return this.extension(PilotExtensions.waitForElement, { ...m, ...options });
  }
  getLogs(): Promise<any> { return this.extension(PilotExtensions.getLogs); }
  clearLogs(): Promise<any> { return this.extension(PilotExtensions.clearLogs); }
  screenshots(): Promise<any> { return this.extension(PilotExtensions.takeScreenshots); }
  drag(args: Record<string, unknown>): Promise<any> { return this.extension(PilotExtensions.drag, args); }
  swipe(args: Record<string, unknown>): Promise<any> { return this.extension(PilotExtensions.swipe, args); }
  longPress(args: Record<string, unknown>): Promise<any> { return this.extension(PilotExtensions.longPress, args); }
  doubleTap(m: Matcher): Promise<any> { return this.extension(PilotExtensions.doubleTap, m as any); }
  navigate(args: Record<string, unknown>): Promise<any> { return this.extension(PilotExtensions.navigate, args); }
  rebuildSnapshot(topLimit: number): Promise<any> { return this.extension(PilotExtensions.rebuildSnapshot, { topLimit }); }

  async hotReload(): Promise<boolean> {
    if (!this.isolateId) throw new Error('Not connected.');
    const result = await this.request('reloadSources', { isolateId: this.isolateId });
    return result.success === true;
  }

  private request(method: string, params: Record<string, unknown> = {}): Promise<any> {
    const id = this.id++;
    this.ws?.send(JSON.stringify({ jsonrpc: '2.0', id, method, params }));
    return new Promise((resolve, reject) => this.pending.set(id, { resolve, reject }));
  }

  private onMessage(raw: string): void {
    const message = JSON.parse(raw);
    if (message.id === undefined) return;
    const pending = this.pending.get(message.id);
    if (!pending) return;
    this.pending.delete(message.id);
    if (message.error) pending.reject(new Error(message.error.message ?? JSON.stringify(message.error)));
    else pending.resolve(message.result);
  }
}
