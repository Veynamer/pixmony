export interface SettingOption { value: string; label: ResourceStr; }
export interface SettingItem {
  key: string; title: ResourceStr; type: string; fallback: string;
  options?: SettingOption[]; min?: number; max?: number; description?: ResourceStr;
}
function toggle(key: string, title: ResourceStr, fallback: boolean, description?: ResourceStr): SettingItem {
  return { key: key, title: title, type: 'toggle', fallback: fallback ? 'true' : 'false', description: description };
}
function choice(key: string, title: ResourceStr, fallback: string, options: SettingOption[]): SettingItem {
  return { key: key, title: title, type: 'choice', fallback: fallback, options: options };
}
function text(key: string, title: ResourceStr, fallback: string = '', description?: ResourceStr): SettingItem {
  return { key: key, title: title, type: 'text', fallback: fallback, description: description };
}
function number(key: string, title: ResourceStr, fallback: number, min: number, max: number): SettingItem {
  return { key: key, title: title, type: 'number', fallback: fallback.toString(), min: min, max: max };
}
export function qualityOptions(): SettingOption[] {
  return [{ value: 'medium', label: $r('app.string.preview_image_quality_medium') }, { value: 'high', label: $r('app.string.preview_image_quality_high') },
    { value: 'original', label: $r('app.string.preview_image_quality_original') }];
}
export function settingsTitle(section: string): ResourceStr {
  if (section === 'appearance') return $r('app.string.appearance_setting');
  if (section === 'network') return $r('app.string.network_setting');
  if (section === 'browsing') return $r('app.string.browsing_setting');
  if (section === 'search') return $r('app.string.search_setting');
  if (section === 'history') return $r('app.string.history_setting');
  if (section === 'privacy') return $r('app.string.privacy_setting');
  if (section === 'block') return $r('app.string.block_settings');
  if (section === 'reader') return $r('app.string.novel_reader_setting');
  if (section === 'ai') return $r('app.string.ai_translation_setting');
  if (section === 'download') return $r('app.string.download_settings_title');
  if (section === 'data') return $r('app.string.data_storage_title');
  if (section === 'accounts') return $r('app.string.switch_account');
  return $r('app.string.setting');
}
function createSettingItems(section: string): SettingItem[] {
  if (section === 'general') return [choice('language', $r('app.string.app_language'), '', [
    { value: '', label: $r('app.string.label_default') }, { value: 'en', label: 'English' }, { value: 'ru', label: 'Русский' },
    { value: 'zh-Hans', label: '简体中文' }, { value: 'zh-Hant', label: '繁體中文' }, { value: 'ja', label: '日本語' },
    { value: 'ko', label: '한국어' }, { value: 'de', label: 'Deutsch' }, { value: 'fr', label: 'Français' },
    { value: 'es', label: 'Español' }, { value: 'pt', label: 'Português' }, { value: 'ar', label: 'العربية' },
    { value: 'hi', label: 'हिन्दी' }, { value: 'tr', label: 'Türkçe' }])];
  if (section === 'appearance') return [choice('theme', $r('app.string.appearance_setting'), 'system', [
    { value: 'system', label: $r('app.string.label_default') }, { value: 'light', label: $r('app.string.theme_light') },
    { value: 'dark', label: $r('app.string.theme_dark') }]),
    toggle('liquidGlassNavigation', $r('app.string.liquid_glass_navigation'), true, $r('app.string.liquid_glass_navigation_desc'))];
  if (section === 'network') return [choice('proxyMode', $r('app.string.network_setting'), 'system', [
    { value: 'system', label: $r('app.string.use_system_proxy') }, { value: 'direct', label: $r('app.string.use_none') }, { value: 'http', label: 'HTTP' }]),
    text('proxyHost', $r('app.string.proxy_host'), '127.0.0.1'), number('proxyPort', $r('app.string.proxy_port'), 7890, 1, 65535),
    text('dnsOverHttps', $r('app.string.ech_doh_url')),
    text('imageHost', $r('app.string.image_server'), 'i.pximg.net'),
    text('appApiProxyHost', $r('app.string.app_api_proxy_address'), '', $r('app.string.app_api_proxy_credentials'))];
  if (section === 'browsing') return [
    choice('spanCountPortrait', $r('app.string.span_count_portrait'), '2', [{ value: '2', label: '2' }, { value: '3', label: '3' }, { value: '4', label: '4' }, { value: '-1', label: $r('app.string.label_default') }]),
    choice('spanCountLandscape', $r('app.string.span_count_landscape'), '-1', [{ value: '2', label: '2' }, { value: '3', label: '3' }, { value: '4', label: '4' }, { value: '-1', label: $r('app.string.label_default') }]),
    choice('previewImageQuality', $r('app.string.preview_image_quality'), 'original', qualityOptions()),
    toggle('autoHidePreviewControls', $r('app.string.auto_hide_preview_controls'), true),
    toggle('tapImageToOpenFullResolutionPreview', $r('app.string.tap_image_to_open_full_resolution_preview'), true),
    choice('fullscreenImageQuality', $r('app.string.fullscreen_image_quality'), 'original', qualityOptions()),
    toggle('fullscreenShowArrowButtons', $r('app.string.fullscreen_show_arrow_buttons'), true),
    toggle('fullscreenEdgeTap', $r('app.string.fullscreen_click_paging_mode'), false),
    toggle('searchOriginalAspect', $r('app.string.search_result_illust_layout'), false)];
  if (section === 'search') return [
    choice('defaultSearchTarget', $r('app.string.default_search_target'), 'partial_match_for_tags', [
      { value: 'partial_match_for_tags', label: $r('app.string.tags_partially_match') }, { value: 'exact_match_for_tags', label: $r('app.string.tags_exact_match') },
      { value: 'title_and_caption', label: $r('app.string.title_and_description') }]),
    choice('defaultSearchSort', $r('app.string.default_search_sort'), 'popular_desc', [{ value: 'popular_desc', label: $r('app.string.popular_desc') },
      { value: 'date_desc', label: $r('app.string.date_desc') }, { value: 'date_asc', label: $r('app.string.date_asc') }]),
    toggle('searchShowAi', $r('app.string.ai_generate'), false),
    toggle('pagedSearch', $r('app.string.search_result_display_mode_paged'), false),
    toggle('searchSeriesOnly', $r('app.string.search_series_only'), false),
    choice('searchContentType', $r('app.string.search_content_type'), 'all', [{ value: 'all', label: $r('app.string.search_type_all') },
      { value: 'ugoira', label: $r('app.string.search_gif_only') }, { value: 'exclude_ugoira', label: $r('app.string.search_exclude_gif') },
      { value: 'manga', label: $r('app.string.search_manga_only') }])];
  if (section === 'privacy') return [toggle('isR18Enabled', $r('app.string.r18'), false),
    toggle('defaultPrivateBookmark', $r('app.string.default_private_bookmark'), false),
    toggle('readClipboardOnSearch', $r('app.string.read_clipboard_on_search'), false, $r('app.string.read_clipboard_on_search_desc'))];
  if (section === 'history') return [toggle('historyEnabled', $r('app.string.enable_history'), true, $r('app.string.enable_history_desc')),
    toggle('historyCloudEnabled', $r('app.string.enable_cloud_history'), true, $r('app.string.enable_cloud_history_desc')),
    toggle('historyAutoClean', $r('app.string.history_auto_clean'), true), toggle('historyUnlimited', $r('app.string.history_unlimited'), false),
    number('historyMaxEntries', $r('app.string.history_max_entries'), 2000, 5, 10000)];
  if (section === 'reader') return [number('readerFontSize', $r('app.string.font_size'), 16, 10, 32),
    number('readerLineSpacing', $r('app.string.line_spacing'), 0, -10, 10),
    choice('readerTheme', $r('app.string.appearance_setting'), 'system', [{ value: 'system', label: $r('app.string.label_default') },
      { value: 'white', label: $r('app.string.novel_reader_theme_paper_white') }, { value: 'sepia', label: $r('app.string.novel_reader_theme_sepia') },
      { value: 'sage', label: $r('app.string.novel_reader_theme_sage') }, { value: 'black', label: $r('app.string.novel_reader_theme_oled_night') }]),
    toggle('readerBold', $r('app.string.novel_reader_bold_text'), false), toggle('readerIndent', $r('app.string.novel_reader_first_line_indent'), false),
    toggle('readerJustified', $r('app.string.novel_reader_justified_text'), false), toggle('readerKeepScreenOn', $r('app.string.novel_reader_keep_screen_on'), false),
    toggle('readerImmersiveStatusBar', $r('app.string.novel_reader_immersive_status_bar'), false),
    toggle('translationStickToBottom', $r('app.string.novel_translation_stick_to_bottom'), false)];
  if (section === 'ai') return [choice('aiProvider', $r('app.string.ai_provider'), 'openai', [{ value: 'openai', label: $r('app.string.ai_provider_openai') },
    { value: 'claude', label: $r('app.string.ai_provider_claude') }, { value: 'gemini', label: $r('app.string.ai_provider_gemini') }]),
    text('aiEndpoint', $r('app.string.ai_endpoint'), 'https://api.openai.com/v1'), text('aiApiKey', $r('app.string.ai_api_key')),
    text('aiModel', $r('app.string.ai_model')), number('aiGenerationTimeout', $r('app.string.ai_generation_timeout'), 180, 30, 1800),
    number('aiMaxConcurrentRequests', $r('app.string.ai_max_concurrent_requests'), 2, 1, 6),
    toggle('aiResponseApi', $r('app.string.ai_openai_use_response_api'), false), text('aiExtraBody', $r('app.string.ai_extra_body')),
    toggle('aiAllowEmptyKey', $r('app.string.ai_allow_empty_api_key'), false, $r('app.string.ai_allow_empty_api_key_desc'))];
  if (section === 'download') return [toggle('backgroundDownloads', $r('app.string.background_downloads'), true), number('maxConcurrentDownloads', $r('app.string.download_max_concurrent_title'), 2, 1, 6),
    toggle('downloadSubFolderByUser', $r('app.string.download_single_folder_by_user_title'), false, $r('app.string.download_single_folder_by_user_desc')),
    text('fileNameFormat', $r('app.string.file_name_format_title'), '{illust_id}_p{index}'),
    choice('ugoiraFormat', $r('app.string.ugoira_export_format'), 'gif', [{ value: 'gif', label: 'GIF' }, { value: 'zip', label: 'ZIP' }]),
    toggle('saveAskEveryTime', $r('app.string.save_ask_every_time'), false), toggle('skipExisting', $r('app.string.skip_existing_downloads'), true)];
  return [];
}

// 资源对象可随语言重新解析；目录定义只构造一次，不在布局/滚动时创建。
const catalog: Map<string, SettingItem[]> = new Map();
const definitions: Map<string, SettingItem> = new Map();
export function settingItems(section: string): SettingItem[] {
  let items = catalog.get(section);
  if (!items) { items = createSettingItems(section); catalog.set(section, items); items.forEach((item: SettingItem) => definitions.set(item.key, item)); }
  return items;
}
export function settingDefinition(key: string): SettingItem | undefined {
  if (!definitions.has(key)) {
    for (const section of ['general', 'appearance', 'network', 'browsing', 'search', 'history', 'privacy', 'reader', 'ai', 'download']) settingItems(section);
  }
  return definitions.get(key);
}
