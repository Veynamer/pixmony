import { SettingItem } from './SettingsCatalog';

export interface SettingGroup {
  key: string;
  items: SettingItem[];
  description?: ResourceStr;
}
export interface SettingAction {
  key: string;
  title: Resource;
  arrow?: boolean;
  destructive?: boolean;
}

export function settingActions(section: string): SettingAction[] {
  if (section === 'download') return [{ key: 'downloads', title: $r('app.string.downloads_title'), arrow: true }];
  if (section === 'history') return [
    { key: 'history', title: $r('app.string.history_setting'), arrow: true },
    { key: 'clearHistory', title: $r('app.string.clear_local_history'), destructive: true }
  ];
  if (section === 'block') return [
    { key: 'cloudMutes', title: $r('app.string.cloud_mute_title'), arrow: true },
    { key: 'blockedUsers', title: $r('app.string.block_user'), arrow: true },
    { key: 'blockedTags', title: $r('app.string.block_tags'), arrow: true },
    { key: 'blockedArtworks', title: $r('app.string.block_illust'), arrow: true },
    { key: 'blockedNovels', title: $r('app.string.block_novel'), arrow: true }
  ];
  if (section === 'data') return [
    { key: 'exportData', title: $r('app.string.export_data') },
    { key: 'importData', title: $r('app.string.import_data') },
    { key: 'clearCache', title: $r('app.string.clear_cache_action'), destructive: true }
  ];
  if (section === 'accounts') return [
    { key: 'addAccount', title: $r('app.string.add_account'), arrow: true },
    { key: 'switchAccount', title: $r('app.string.switch_account'), arrow: true }
  ];
  if (section === 'network') return [{ key: 'networkDiagnostic', title: $r('app.string.network_diagnostic_title'), arrow: true }];
  if (section === 'ai') return [
    { key: 'aiModels', title: $r('app.string.ai_refresh_models'), arrow: true },
    { key: 'aiData', title: $r('app.string.ai_translation_data_title'), arrow: true }
  ];
  return [];
}

// 分组仅在页面进入时生成，说明位于卡片外，不参与逐行布局。
export function settingGroups(section: string, items: SettingItem[]): SettingGroup[] {
  const boundaries: string[] = section === 'appearance' ? ['liquidGlassNavigation'] :
    section === 'network' ? ['dnsOverHttps', 'imageHost'] :
    section === 'browsing' ? ['previewImageQuality', 'fullscreenImageQuality', 'searchOriginalAspect'] :
    section === 'search' ? ['searchShowAi', 'searchContentType'] : section === 'history' ? ['historyAutoClean'] :
    section === 'reader' ? ['readerTheme', 'readerBold', 'readerKeepScreenOn', 'translationStickToBottom'] :
    section === 'ai' ? ['aiGenerationTimeout', 'aiAllowEmptyKey'] :
    section === 'download' ? ['downloadSubFolderByUser', 'fileNameFormat', 'saveAskEveryTime'] : [];
  const groups: SettingGroup[] = [];
  let current: SettingItem[] = [];
  const flush = (): void => {
    if (current.length) { groups.push({ key: current[0].key, items: current }); current = []; }
  };
  for (const item of items) {
    if (item.description || boundaries.includes(item.key)) flush();
    if (item.description) groups.push({ key: item.key, items: [item], description: item.description });
    else current.push(item);
  }
  flush();
  if (section === 'download' && groups.length) groups[groups.length - 1].description = $r('app.string.original_download_description');
  return groups;
}
