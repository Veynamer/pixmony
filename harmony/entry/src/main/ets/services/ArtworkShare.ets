import { common } from '@kit.AbilityKit';
import { systemShare } from '@kit.ShareKit';
import { fileIo, fileUri, picker } from '@kit.CoreFileKit';
import { pasteboard } from '@kit.BasicServicesKit';
import { http } from '@kit.NetworkKit';
import { Artwork } from '../model/Models';
import { OriginalFile } from './OriginalFile';
import { SettingsStore } from './SettingsStore';

export class ArtworkShare {
  static link(artwork: Artwork): string { return 'https://www.pixiv.net/artworks/' + artwork.id; }
  static async text(context: common.UIAbilityContext, artwork: Artwork): Promise<void> {
    const data = new systemShare.SharedData({ utd: 'general.plain-text', title: artwork.title,
      content: artwork.title + ' | ' + artwork.author + ' #pixiv ' + ArtworkShare.link(artwork) });
    await new systemShare.ShareController(data).show(context, {});
  }
  static async copy(value: string): Promise<void> {
    await pasteboard.getSystemPasteboard().setData(pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, value));
  }
  static async size(url: string): Promise<number> {
    if (!url.startsWith('https://i.pximg.net/')) return 0;
    const request = http.createHttp();
    try {
      const response = await request.request(url.replace('https://i.pximg.net/', 'https://' + SettingsStore.shared.text('imageHost', 'i.pximg.net') + '/'), {
        method: http.RequestMethod.HEAD, header: { Referer: 'https://www.pixiv.net/' }, maxRedirects: 0,
        usingProxy: SettingsStore.shared.proxy(), dnsOverHttps: SettingsStore.shared.text('dnsOverHttps') || undefined,
        connectTimeout: 15000, readTimeout: 15000
      });
      const headers = response.header as Record<string, string>;
      return response.responseCode === 200 ? Math.max(0, Number(headers['content-length'] ?? headers['Content-Length'] ?? 0) || 0) : 0;
    } finally { request.destroy(); }
  }
  static async image(context: common.UIAbilityContext, artwork: Artwork, page: number, saveAs: boolean): Promise<void> {
    const url = artwork.originalPages[page];
    if (!url) throw new Error('ORIGINAL_UNAVAILABLE');
    const extension = /\.(png|jpe?g|gif|webp)$/i.exec(url)?.[1]?.toLowerCase() ?? 'jpg';
    let target = '';
    if (saveAs) {
      const options = new picker.DocumentSaveOptions(); options.newFileNames = [artwork.id + '_p' + page.toString() + '.' + extension];
      const targets = await new picker.DocumentViewPicker(context).save(options);
      if (!targets.length) return; target = targets[0];
    }
    // 已确认的导出独立于页面生命周期完成；共享文件在面板关闭时释放。
    let path = await new OriginalFile().fetch(context.cacheDir, url);
    try {
      if (saveAs) {
        const output = await fileIo.open(target, fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.TRUNC);
        try { await fileIo.copyFile(path, output.fd); } finally { await fileIo.close(output); }
      } else {
        const named = path + '.' + extension; await fileIo.rename(path, named); path = named;
        const data = new systemShare.SharedData({ utd: 'general.image', uri: fileUri.getUriFromPath(path), title: artwork.title });
        const controller = new systemShare.ShareController(data);
        const sharedPath = path;
        const dismissed: () => void = () => { OriginalFile.remove(sharedPath); controller.off('dismiss', dismissed); };
        controller.on('dismiss', dismissed);
        await controller.show(context, {}); path = '';
      }
    } finally { OriginalFile.remove(path); }
  }
}
