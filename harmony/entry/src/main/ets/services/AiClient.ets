import { i18n } from '@kit.LocalizationKit';
import { http } from '@kit.NetworkKit';
import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { SettingsStore } from './SettingsStore';
import { Vault } from './Vault';

interface AiContent { type?: string; text?: string; }
interface AiMessage { role: string; content: string; }
interface AiPart { text?: string; }
interface AiGeminiContent { parts: AiPart[]; }
interface AiCandidate { content?: AiGeminiContent; }
interface AiChoice { message?: AiMessage; }
interface AiOutput { content?: AiContent[]; }
interface AiModel { id?: string; name?: string; }
interface AiResponse { data?: AiModel[]; models?: AiModel[]; choices?: AiChoice[]; content?: AiContent[]; candidates?: AiCandidate[]; output?: AiOutput[]; error?: Object; }
interface AiBody { model?: string; messages?: AiMessage[]; input?: string; max_tokens?: number; contents?: AiGeminiContent[]; }
export interface TranslationEntry { key: string; owner: string; title: string; model: string; text: string; time: number; }

export class AiClient {
  static readonly shared: AiClient = new AiClient();
  private storage?: preferences.Preferences;
  private active: number = 0;
  private waiters: Array<() => void> = [];
  init(context: common.Context): void { this.storage = preferences.getPreferencesSync(context, { name: 'pixmony-translations' }); SettingsStore.shared.onChange((keys: string[]) => { if (keys.includes('aiMaxConcurrentRequests')) this.drain(); }); }
  list(owner: string): TranslationEntry[] {
    try { return JSON.parse(this.storage?.getSync(owner, '[]') as string ?? '[]') as TranslationEntry[]; } catch (_) { return []; }
  }
  async clear(owner: string): Promise<void> { this.storage?.deleteSync(owner); await this.storage?.flush(); }
  private async acquire(): Promise<void> {
    if (this.active < Math.max(1, Math.min(6, SettingsStore.shared.number('aiMaxConcurrentRequests', 2)))) { ++this.active; return; }
    await new Promise<void>((resolve) => { this.waiters.push(resolve); });
  }
  private drain(): void {
    const limit = Math.max(1, Math.min(6, SettingsStore.shared.number('aiMaxConcurrentRequests', 2)));
    while (this.waiters.length && this.active < limit) { ++this.active; this.waiters.shift()?.(); }
  }
  private release(): void { --this.active; this.drain(); }
  private configuration(): string { return JSON.stringify([SettingsStore.shared.text('aiProvider', 'openai'), SettingsStore.shared.text('aiEndpoint'),
    SettingsStore.shared.text('aiModel'), SettingsStore.shared.text('aiExtraBody'), SettingsStore.shared.bool('aiResponseApi'),
    SettingsStore.shared.text('language') || i18n.System.getSystemLanguage()]); }
  private async request(path: string, body?: AiBody): Promise<AiResponse> {
    const settings = SettingsStore.shared; const provider = settings.text('aiProvider', 'openai');
    const endpoint = settings.text('aiEndpoint', 'https://api.openai.com/v1').replace(/\/+$/, '');
    if (!/^https:\/\/[^/@\s]+(?:\/[^\s]*)?$/.test(endpoint)) throw new Error('INVALID_ENDPOINT');
    const key = await Vault.readNamed('ai-key');
    const local = /^https:\/\/(?:localhost|127\.0\.0\.1|192\.168\.\d+\.\d+|10\.\d+\.\d+\.\d+)(?::\d+)?(?:\/|$)/.test(endpoint);
    if (!key && !(local && settings.bool('aiAllowEmptyKey'))) throw new Error('AI_KEY_REQUIRED');
    const headers: Record<string, string> = { 'Content-Type': 'application/json' };
    if (provider === 'claude') { headers['x-api-key'] = key; headers['anthropic-version'] = '2023-06-01'; }
    else if (provider === 'gemini') headers['x-goog-api-key'] = key;
    else if (key) headers['Authorization'] = 'Bearer ' + key;
    const request = http.createHttp();
    try {
      const result = await request.request(endpoint + path, { method: body ? http.RequestMethod.POST : http.RequestMethod.GET,
        header: headers, extraData: body ? JSON.stringify(body) : '', expectDataType: http.HttpDataType.STRING,
        connectTimeout: 15000, readTimeout: Math.max(30, Math.min(1800, settings.number('aiGenerationTimeout', 180))) * 1000,
        maxLimit: 8 * 1024 * 1024, maxRedirects: 0, usingCache: false, usingProxy: settings.proxy(), dnsOverHttps: settings.text('dnsOverHttps') || undefined });
      if (result.responseCode < 200 || result.responseCode >= 300) throw new Error('AI_HTTP_ERROR');
      const response = JSON.parse(result.result as string) as AiResponse;
      if (response.error) throw new Error('AI_RESPONSE_ERROR'); return response;
    } finally { request.destroy(); }
  }
  async models(): Promise<string[]> {
    const provider = SettingsStore.shared.text('aiProvider', 'openai');
    const response = await this.request(provider === 'gemini' ? '/v1beta/models' : provider === 'claude' ? '/v1/models' : '/models');
    return (response.data ?? response.models ?? []).map((model: AiModel) => (model.id ?? model.name ?? '').replace(/^models\//, '')).filter((value: string) => !!value);
  }
  async translate(owner: string, key: string, title: string, text: string): Promise<string> {
    const settings = SettingsStore.shared; const model = settings.text('aiModel'); const provider = settings.text('aiProvider', 'openai');
    if (!model || !text.trim() || text.length > 100000) throw new Error('AI_INPUT_REQUIRED');
    const configuration = this.configuration();
    const cacheKey = key + ':' + configuration;
    const cached = this.list(owner).find((entry: TranslationEntry) => entry.key === cacheKey);
    if (cached) return cached.text;
    await this.acquire();
    try {
      if (configuration !== this.configuration()) throw new Error('AI_CONFIGURATION_CHANGED');
      const prompt = 'Translate the following text into ' + (settings.text('language') || i18n.System.getSystemLanguage()) +
        '. Preserve paragraphs and names. Return only the translation.\n\n' + text;
      let body: AiBody = { model: model, messages: [{ role: 'user', content: prompt }] };
      let path = '/chat/completions';
      if (provider === 'claude') { path = '/v1/messages'; body.max_tokens = 8192; }
      else if (provider === 'gemini') { path = '/v1beta/models/' + encodeURIComponent(model) + ':generateContent'; body = { contents: [{ parts: [{ text: prompt }] }] }; }
      else if (settings.bool('aiResponseApi')) { path = '/responses'; body = { model: model, input: prompt }; }
      const extra = settings.text('aiExtraBody');
      if (extra) {
        const extras = JSON.parse(extra) as Record<string, Object>;
        // 模型和正文由当前任务决定，额外参数只控制推理配置。
        const blocked = ['model', 'messages', 'input', 'contents', '__proto__', 'constructor', 'prototype'];
        Object.keys(extras).forEach((name: string) => { if (!blocked.includes(name)) (body as Object as Record<string, Object>)[name] = extras[name]; });
      }
      const response = await this.request(path, body);
      const translation = response.choices?.[0]?.message?.content ?? response.content?.map((content: AiContent) => content.text ?? '').join('') ??
        response.candidates?.[0]?.content?.parts.map((part: AiPart) => part.text ?? '').join('') ??
        response.output?.map((output: AiOutput) => output.content?.map((content: AiContent) => content.text ?? '').join('') ?? '').join('') ?? '';
      if (!translation) throw new Error('AI_EMPTY_RESPONSE');
      if (configuration !== this.configuration()) throw new Error('AI_CONFIGURATION_CHANGED');
      const entries = this.list(owner).filter((entry: TranslationEntry) => entry.key !== cacheKey);
      entries.unshift({ key: cacheKey, owner: owner, title: title, model: model, text: translation, time: Date.now() });
      this.storage?.putSync(owner, JSON.stringify(entries.slice(0, 200))); await this.storage?.flush(); return translation;
    } finally { this.release(); }
  }
}
