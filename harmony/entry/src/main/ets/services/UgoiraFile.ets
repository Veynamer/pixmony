import { image } from '@kit.ImageKit';
import { zlib } from '@kit.BasicServicesKit';
import { fileIo } from '@kit.CoreFileKit';
import { UgoiraMetadata, UgoiraFrame } from '../model/Models';
import { OriginalFile } from './OriginalFile';

export class UgoiraFile {
  private static busy: boolean = false;
  private static waiters: Array<() => void> = [];
  private static async acquire(): Promise<void> {
    if (!UgoiraFile.busy) { UgoiraFile.busy = true; return; }
    await new Promise<void>((resolve) => { UgoiraFile.waiters.push(resolve); });
  }
  private static release(): void { const next = UgoiraFile.waiters.shift(); if (next) next(); else UgoiraFile.busy = false; }
  static async gif(path: string, metadata: UgoiraMetadata, active: () => boolean): Promise<string> {
    await UgoiraFile.acquire();
    const directory = path + '-frames'; const archive = path + '.zip'; const output = path + '.gif';
    const pixels: image.PixelMap[] = []; let complete = false;
    const check = (): void => { if (!active()) throw new Error('CANCELLED'); };
    try {
      check(); await fileIo.rename(path, archive); await fileIo.mkdir(directory);
      await zlib.decompressFile(archive, directory); check();
      let budget = 0;
      for (const frame of metadata.frames) {
        check();
        const source = image.createImageSource(directory + '/' + frame.file);
        try {
          const info = await source.getImageInfo(); budget += info.size.width * info.size.height * 4;
          // 原生序列编码需要持有全部帧；超预算明确失败，用户可选 ZIP 保存原始帧，不降分辨率。
          if (budget > 96 * 1024 * 1024) throw new Error('UGOIRA_MEMORY_LIMIT');
          pixels.push(await source.createPixelMap());
        } finally { source.release(); }
      }
      check();
      const file = await fileIo.open(output, fileIo.OpenMode.CREATE | fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.TRUNC);
      const packer = image.createImagePacker();
      try {
        await packer.packToFileFromPixelmapSequence(pixels, file.fd, { frameCount: pixels.length,
          delayTimeList: metadata.frames.map((frame: UgoiraFrame) => Math.max(1, Math.round(frame.delay / 10))), loopCount: 0 });
      } finally { await packer.release(); await fileIo.close(file); }
      check(); complete = true; return output;
    } finally {
      for (const pixel of pixels) await pixel.release();
      try { await fileIo.rmdir(directory); } catch (_) {}
      OriginalFile.remove(archive); if (!complete) OriginalFile.remove(output); UgoiraFile.release();
    }
  }
}
