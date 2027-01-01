# Основание интерфейса

Дата проверки: 1 января 2027. SDK выбран по проекту Veynamer/HeliBoard: 6.1.1 (24). Обозначение HarmonyOS 7 описывает целевую систему пользователя, а не подтверждённую версию SDK.

Используются стандартные компоненты ArkUI с системными свойствами. Документация задаёт API, поведение и правила применения компонентов; готовой официальной раскладки клиента Pixiv у Huawei нет. Разделение функций Pixiv на экраны — адаптация приложения, а не приписанный Huawei шаблон.

| Задача | Компонент и официальная документация |
| --- | --- |
| Стек экранов и адаптация к планшету | HdsNavigation/HdsNavDestination из UI Design Kit, NavigationMode.Auto. HdsNavigationTitleBarOptions.style.systemMaterialEffect включает системный материал ADAPTIVE; MINI сохраняет компактный заголовок. Декларации прочитаны в официальном SDK, @hms.hds.hdsBaseComponent.d.ets и @hms.hds.hdsMaterial.d.ets |
| Плавающая нижняя панель | HdsTabs из @kit.UIDesignKit; barOverlap(true), barFloatingStyle, BottomTabBarStyle и системные SymbolGlyphModifier. systemMaterialEffect явно включает hdsMaterial.MaterialType.ADAPTIVE и MaterialLevel.ADAPTIVE: тип и интенсивность материала выбирает система. Декларации выбранного официального SDK записываются в шаге CI Record official HDS Tabs API |
| Внутренние разделы ленты | [Huawei Tabs](https://developer.huawei.com/consumer/en/doc/harmonyos-guides/arkts-navigation-tabs), [официальный исходник руководства Tabs](https://github.com/openharmony/docs/blob/master/en/application-dev/ui/arkts-navigation-tabs.md). 顶部插画/漫画页签使用 Tabs、barOverlap、barWidth、barHeight 和 barBackgroundBlurStyle，SubTabBarStyle 保留原生下划线指示器；标题采用 HDS 材质 |
| 作品瀑布流 | [WaterFlow](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-arkui/arkui-ts/ts-container-waterflow.md)、FlowItem、LazyForEach 与标准 Refresh |
| Поиск | [Search](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-arkui/arkui-ts/ts-basic-components-search.md) |
| Изображения | [Image](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-arkui/arkui-ts/ts-basic-components-image.md), PixelMap, системный ImageKit |
| Аккаунт | [List/ListItemGroup](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-arkui/arkui-ts/ts-container-listitemgroup.md), ListItemGroupStyle.CARD, системные SymbolGlyph и AlertDialog. Компоновка карточки профиля и групп — по ProfileScreen.kt PiPixiv; неперенесённые пункты меню не добавлены |
| Просмотр работы | [Swiper](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-arkui/arkui-ts/ts-container-swiper.md), bindContentCover, [PinchGesture](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-arkui/arkui-ts/ts-basic-gestures-pinchgesture.md), PanGesture и TapGesture; [onGestureJudgeBegin](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-arkui/arkui-ts/ts-gesture-customize-judge.md) отдаёт свайп галерее при масштабе 1 |
| Описание и теги | [StyledString.fromHtml/getString](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-arkui/arkui-ts/ts-universal-styled-string.md) преобразует описание Pixiv в текст; Text и Flex с Button отображают описание и поисковые теги. Секции сверены с ArtworkDetailSections.kt PiPixiv |
| Автоподгрузка | WaterFlow.onScrollIndex/onReachEnd, LazyForEach и индикатор LoadingProgress. Кнопка «Загрузить ещё» удалена. Ошибка дополнения сохраняет карточки и требует явного повтора; повторяющийся курсор останавливает цикл |
| Веб-вход | [ArkWeb Web events](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-arkweb/arkts-basic-components-web-events.md), onLoadIntercept/onOverrideUrlLoading, WebResourceRequest, WebviewController; стандартные List и Button на экране аккаунта |
| PKCE | [Crypto Architecture Kit](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-crypto-architecture-kit/js-apis-cryptoFramework.md), createRandom/generateRandomSync, SHA256; параметры входа и OAuth перенесены из LoginUtil.kt и AuthApi.kt PiPixiv |
| Мост C++ | [Официальный Node-API process](https://github.com/openharmony/docs/blob/master/en/application-dev/napi/use-napi-process.md) |
| Сеть | [NetworkKit HTTP](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-network-kit/js-apis-http.md); maxRedirects требует API 23+, минимальный API приложения 24 |
| Хранение refresh-токена | [Asset Store Kit](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-asset-store-kit/js-apis-asset.md), DEVICE_UNLOCKED, токен менее 1024 байт |

Huawei отдаёт руководства через JavaScript-приложение; доступная HTML-оболочка не считалась доказательством содержания. При реализации прочитаны официальные исходники руководств OpenHarmony для используемых базовых ArkUI API. Для нижней панели используется поставляемый SDK компонент HdsTabs, без собственного рисунка стекла. Конкретное отображение системного материала зависит от платформы и требует проверки на устройстве. SDK 7 в сборке не заявляется.

Системные цвета ohos_id_color_background/text_secondary/component_normal и размеры ohos_id_text_size_body1/body2/headline6 обеспечивают выбор оформления платформой. Стандартные панели навигации, поля, кнопки и вкладки сохраняют поведение ArkUI. Отступы сетки относятся к компоновке содержимого и не выдаются за обязательную спецификацию Huawei.

标题栏统一设置 `enableComponentSafeArea: true`，启用 HDS 标题栏的组件级安全区，处理账号卡片和顶部页签与标题重叠的问题，不使用固定标题高度补偿。依据：所选官方 SDK 的 `HdsNavigationTitleBarOptions` 声明；该属性默认 `false`。48 vp 页签栏将 `SubTabBarStyle.padding` 的上下内边距设为 0，保留左右 8 vp，避免默认上下 17/18 vp 内边距裁切文字；依据：[官方 SubTabBarStyle.padding 文档](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-arkui/arkui-ts/ts-container-tabcontent.md#padding10)。

Вход открывается внутри ArkWeb, как WebView в PiPixiv. Обрабатывается только верхнеуровневый возврат pixiv://account, код однократный, PKCE-проверяющая строка живёт в памяти до 10 минут. Отмена и повторный вход сбрасывают попытку. Ошибки сертификата отменяют загрузку через SslErrorHandler.handleCancel(). Приложение не читает пароль и не внедряет JavaScript для извлечения сессии.

作品详情按用户提供的 PiPixiv 截图调整：等比例通栏图片、标题/统计、标签、作者卡片；顶部返回/主页、居中页码和菜单，底部保存/收藏悬浮按钮。按钮由 ArkUI Button、SymbolGlyph 和 backgroundBlurStyle(COMPONENT_THICK) 实现，不自行绘制玻璃材质。顶部控件在交互后 3.5 秒隐藏；全屏查看器也采用覆盖式控件，保留完整图片区域。

原图地址来自 C++ 解析的 meta_single_page.original_image_url 或 meta_pages[].image_urls.original，保留分页索引，不推测缺失地址。仅激活的全屏页加载原图；Image.autoResize(false) 保留原始解码分辨率，不经过 2048 像素预览解码。依据：[Image.autoResize](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-arkui/arkui-ts/ts-basic-components-image.md#autoresize)。切页释放原图组件，取消旧请求并清理临时文件。

保存当前原图使用 [HTTP requestInStream/dataReceive/dataEnd](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-network-kit/js-apis-http.md) 按分片落盘，等待 HTTP 200 与 dataEnd 均完成，再通过 [DocumentViewPicker.save](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-core-file-kit/js-apis-file-picker.md) 和 [fileIo.copyFile](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-core-file-kit/js-apis-file-fs.md) 导出。用户取消不创建副本，不申请广泛存储权限；无原图地址时禁用保存按钮。收藏按钮复用 Pixiv 公开书签接口，未增加独立的“赞”接口。

主页按第二张用户截图采用“插画/漫画”两页及原生下划线页签，保留顶部 HDS 材质与 Tabs.barBackgroundBlurStyle；根页面隐藏返回按钮，标题右侧可进入现有搜索。推荐漫画使用 PiPixiv PixivApi.getMangaRecommended 的 v1/manga/recommended。底部入口调整为主页/排行/动态/搜索/账号，仍使用原有 HdsTabs.barFloatingStyle 和 ADAPTIVE 系统材质，未迁移 Material 风格。书签由主页悬浮入口和账号进入。

作品卡片采用圆角图片、名称/作者与独立收藏按钮，并使用 [WaterFlow/FlowItem](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-arkui/arkui-ts/ts-container-waterflow.md) 按图片比例排列；极端长宽比限制为 0.5–2，仅影响卡片预览。保留 LazyForEach、自动分页及 [contentStartOffset/contentEndOffset](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-arkui/arkui-ts/ts-container-scrollable-common.md#contentstartoffset22)，内容可滚动经过悬浮栏，末项可完整露出。卡片布局为 PiPixiv 适配，不宣称是 Huawei 的现成页面模板。
