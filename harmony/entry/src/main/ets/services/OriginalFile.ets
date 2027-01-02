import { http } from '@kit.NetworkKit';
import { SettingsStore } from './SettingsStore';
import { fileIo } from '@kit.CoreFileKit';

// 原图按分片写入临时文件；完成响应和数据接收后才允许解码或导出。
export class OriginalFile {
  private static serial: number = 0;
  private abort?: () => void;

  cancel(): void { const abort = this.abort; this.abort = undefined; abort?.(); }

  async fetch(cacheDir: string, url: string, onProgress: (received: number, total: number) => void = () => {}): Promise<string> {
    if (this.abort) throw new Error('DOWNLOAD_BUSY');
    if (!url.startsWith('https://i.pximg.net/')) throw new Error('INVALID_IMAGE');
    const path = cacheDir + '/pixmony-original-' + Date.now().toString() + '-' + (++OriginalFile.serial).toString();
    const file = fileIo.openSync(path, fileIo.OpenMode.CREATE | fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.TRUNC);
    const req = http.createHttp();
    let complete: boolean = false;
    let cancel: () => void = () => {};
    try {
      const result = await new Promise<string>((resolve, reject) => {
        let settled = false;
        let ended = false;
        let code: number | undefined = undefined;
        let bytes = 0;
        let total = 0;
        let lastTime = 0;
        let lastProgress = -1;
        const progress = (finished: boolean = false): void => {
          const now = Date.now(); const value = total > 0 ? bytes / total : 0;
          if (finished || lastProgress < 0 || (now - lastTime >= 250 && value - lastProgress >= 0.02)) {
            lastTime = now; lastProgress = value; onProgress(bytes, total);
          }
        };
        const fail = (error: Error): void => {
          if (settled) return;
          settled = true; reject(error);
        };
        const finish = (): void => {
          if (settled || !ended || code === undefined) return;
          if (code !== 200 || bytes === 0 || (total > 0 && bytes !== total)) { fail(new Error('IMAGE_HTTP_ERROR')); return; }
          progress(true); settled = true; resolve(path);
        };
        cancel = () => fail(new Error('CANCELLED'));
        this.abort = cancel;
        req.on('headersReceive', (headers: Object) => {
          const values = headers as Record<string, string>;
          const length = Number(values['content-length'] ?? values['Content-Length'] ?? '0');
          if (Number.isFinite(length) && length > 0) total = length;
        });
        req.on('dataReceive', (data: ArrayBuffer) => {
          if (settled) return;
          try {
            let offset = 0;
            while (offset < data.byteLength) {
              const written = fileIo.writeSync(file.fd, offset === 0 ? data : data.slice(offset));
              if (written <= 0) throw new Error('IMAGE_WRITE_ERROR');
              offset += written; bytes += written;
            }
            progress();
          } catch (error) { fail(error as Error); }
        });
        req.on('dataEnd', () => { ended = true; finish(); });
        req.requestInStream(url.replace('https://i.pximg.net/', 'https://' + SettingsStore.shared.text('imageHost', 'i.pximg.net') + '/'), {
          method: http.RequestMethod.GET, header: { 'Referer': 'https://www.pixiv.net/', 'Accept-Encoding': 'identity' },
          connectTimeout: 15000, readTimeout: 60000, maxRedirects: 0, usingCache: false, usingProxy: SettingsStore.shared.proxy(), dnsOverHttps: SettingsStore.shared.text('dnsOverHttps') || undefined
        }).then((status: number) => {
          code = status;
          if (status !== 200) fail(new Error('IMAGE_HTTP_ERROR')); else finish();
        }).catch((error: Error) => fail(error));
      });
      complete = true;
      return result;
    } finally {
      req.off('headersReceive'); req.off('dataReceive'); req.off('dataEnd'); req.destroy();
      fileIo.closeSync(file);
      if (this.abort === cancel) this.abort = undefined;
      if (!complete) OriginalFile.remove(path);
    }
  }

  static remove(path: string): void {
    if (path) { try { fileIo.unlinkSync(path); } catch (_) {} }
  }
}
