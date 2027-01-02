# Основание интерфейса

检查日期：2027 年 1 月 2 日。SDK 升级为 26.0.0.105（API 26），Command Line Tools 26.0.0.865、Hvigor 6.26.9；版本来自华为原始压缩包的 version.txt 和 SDK 清单。HarmonyOS 7 是用户的目标系统描述；设备兼容性需实际验证。

Используются стандартные компоненты ArkUI с системными свойствами. Документация задаёт API, поведение и правила применения компонентов; готовой официальной раскладки клиента Pixiv у Huawei нет. Разделение функций Pixiv на экраны — адаптация приложения, а не приписанный Huawei шаблон.

| Задача | Компонент и официальная документация |
| --- | --- |
| Стек экранов и адаптация к планшету | HdsNavigation/HdsNavDestination из UI Design Kit, NavigationMode.Auto. HdsNavigationTitleBarOptions.style.systemMaterialEffect включает системный материал ADAPTIVE; MINI сохраняет компактный заголовок. Декларации прочитаны в официальном SDK, @hms.hds.hdsBaseComponent.d.ets и @hms.hds.hdsMaterial.d.ets |
| Плавающая нижняя панель | HdsTabs из @kit.UIDesignKit; barOverlap(true), barFloatingStyle, BottomTabBarStyle и системные SymbolGlyphModifier. systemMaterialEffect явно включает hdsMaterial.MaterialType.ADAPTIVE и MaterialLevel.ADAPTIVE: тип и интенсивность материала выбирает система. Декларации выбранного официального SDK записываются в шаге CI Record official HDS Tabs API |
| 内部信息流页签 | HdsTabs 与底栏共用 glassTabs 的 ADAPTIVE 系统材质，顶部单独使用透明背景遮罩；通过 HDS 标题的 bottomBuilder 承载。SwiperController.changeIndex(index, true) 驱动内容切换动画。API 依据所选官方 SDK 的 HdsTabsAttribute、HdsTabsFloatingStyle；基础页签接口参考 [官方 Tabs 指南](https://github.com/openharmony/docs/blob/master/en/application-dev/ui/arkts-navigation-tabs.md) |
| 作品瀑布流 | [WaterFlow](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-arkui/arkui-ts/ts-container-waterflow.md)、FlowItem、LazyForEach 与标准 Refresh |
| 搜索 | HDS 标题 stackBuilder 中的原生 [Search](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-arkui/arkui-ts/ts-basic-components-search.md)，配合 Scroll、[Grid](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-arkui/arkui-ts/ts-container-grid.md)、Refresh、Flex、Button、Menu 及 bindSheet。结果复用 WaterFlow 信息流 |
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

搜索发现页的后续设备截图显示顶部状态栏与底部手势区域仍是黑色，内容在 Scroll 视口边界被截断；同一应用主页使用关闭裁剪的 WaterFlow/Refresh，可绘制到系统区域。此次仅将 SearchPage 的 Scroll、Refresh 和外层 Column 明确设置 clip(false)，与主页滚动容器一致，保留搜索框、HDS 原生玻璃底栏以及现有首尾内容留白。不切换窗口全屏策略，也不修改其他页面的安全区。依据：[Scrollable.clipContent 默认裁剪](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-arkui/arkui-ts/ts-container-scrollable-common.md#clipcontent14)（Scroll 默认为 BOUNDARY）、[clip](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-arkui/arkui-ts/ts-universal-attributes-sharp-clipping.md)。需安装新包复核中段滚动与首尾位置、上下系统区域、下拉刷新及 Sheet。

搜索导航现以用户 2027 年 1 月 2 日提供的 10.4 秒 ADB 视频为准，分为发现、输入、结果三个独立页面。输入和结果使用 HdsNavDestination，底部 HdsTabs 仅保留在根页面；采用原生路由过渡。结果标题显示查询，点击时按 PiPixiv NavigationManager 返回前一个输入页，或打开预填的输入页。标题配置显式清空 mainTitle 与 menu，避免原 Pixmony 标题残留在自定义 stackBuilder 下方。搜索根页只显示发现内容，输入页显示类型、ID 开关、逐项删除的历史或补全，不再将结果塞进根页签。

输入使用官方 [Search](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-arkui/arkui-ts/ts-basic-components-search.md) 的 onSubmit/onTextSelectionChange、SearchController.stopEditing/caretPosition，以及 [FocusController](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-arkui/arkui-ts/ts-universal-attributes-focus.md)。onShown 请求输入焦点，onHidden 清理补全并收起键盘；实际键盘时序仍待设备验证。补全采用 PiPixiv 的 300 ms 防抖、光标词替换并保留排除符号，旧输入或离页后的响应不得覆盖新状态。历史按账号、插画/小说、关键词/ID 分开，用户查询不记历史；既有插画历史键保持兼容。

结果标题下使用与主页相同的 HdsTabs 玻璃页签及 260 ms Swiper 动画；插画/小说可切换到用户结果，用户与 ID 搜索只显示相应页面。结果使用 WaterFlow 与 LazyForEach，共用泛型分页模型；插画采用视频中的正方形封面、页数和覆盖式收藏按钮。返回作品详情后保留结果滚动位置，使用当前会话的收藏状态更新图标。滚动离开首屏后显示原生玻璃返回顶部按钮。日期、收藏量和筛选按钮位于标题右侧，用户页签与 ID 查询隐藏这些操作。用户查询只使用原关键词，切换作品筛选不会改写用户关键词、重新请求或重置用户滚动位置。

筛选使用原生 Sheet、[Select](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-arkui/arkui-ts/ts-basic-components-select.md)、Toggle 与 [DatePicker](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-arkui/arkui-ts/ts-basic-components-datepicker.md)。已接通标签部分/完全匹配、标题描述、时间/人气排序、AI 开关、日期范围；Premium 使用数值收藏量范围，其他账号使用原 PiPixiv 的 users入り 标签。热门默认排序按原接口为非 Premium 使用 popular-preview 单页，其他查询自动追加下一页；该接口的日期等能力由 Pixiv 决定，不在本地伪造分页。尚未移植 PiPixiv 的完整高级条件、选项建议、屏蔽规则和筛选偏好持久化，不能称为全部搜索功能逐项等价。

请求规划和插画、用户、小说、补全及小说正文解析均在 C++23；日期与枚举校验也在核心执行。小说正文按上游 NovelContentParser 从 webview/v2/novel 的 novel JSON 数据读取，基础 ArkUI Scroll/Text 阅读保留正文；特殊排版标记、插图、系列导航和阅读设置尚未移植。新增通用文本沿用 PiPixiv 的全部 13 种译文，起止日期文本也补齐 13 种语言。本次只做本地通用测试，编译仅在 GitHub Actions；视频是原应用行为参考，不是新包运行验证。

搜索页以用户手机上的 PiPixiv 截图和 `SearchPreviewScreen.kt`、`TrendingItem.kt`、`SearchScreen.kt`、`BookmarkedTagRepository.kt` 为依据：顶部关键词输入，收藏标签空态/前六项及查看全部，历史记录，热门标签方形封面网格。窄屏按 104 vp 最小卡片宽度与 8 vp 间距计算列数，较宽窗口最多六列；封面显示标签和可用的译名，点击搜索，长按通过原生 Menu 收藏/移除。结果页保存按钮复用原生玻璃按钮；收藏管理用原生 Sheet、List 和 TextInput，支持手动添加。此处移植信息架构，不移植 Compose Material 视觉。

热门标签通过 PiPixiv `PixivApi.trendingTags` 的 `v1/trending-tags/illust?filter=for_android` 获取；请求规划和响应解析在 C++，空译名及受限图片地址在模型层处理。没有硬编码热门标签或使用推荐图伪造标签。请求失败保留已有标签并允许重试，页面失活或会话更新后拒绝旧请求结果。SearchController.stopEditing 结束提交后的输入状态；空词不会提交，清除输入或返回可回到预览，标签路由仍可直接打开结果。

收藏标签和最近 30 条历史按 Pixiv 用户 ID 分键保存在 [ArkData Preferences](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-arkdata/js-apis-data-preferences.md)，putSync 更新内存，串行 flush 持久化；失败显示保存错误。语义与 PiPixiv 本地 BookmarkedTagRepository 保持一致，不误用作品书签标签接口。Node 测试直接执行实际存储模块，覆盖账号隔离、重新打开、去重和历史上限、连续写入及落盘失败后的恢复。C++ 路由和响应测试仅在 CI 编译；页面布局、Sheet、键盘和真实网络仍须安装新包验证。

子页面标题保留 `enableComponentSafeArea: true`。主页为使真实内容进入标题模糊区域，关闭组件级避让，将页签移到 HDS 标题的 `bottomBuilder`；通过不接收触摸的 `stackBuilder` 和页签 `onAreaChange` 测量标题底边，再与内容顶部计算滚动起始留白。首页、排行、动态和账号首项据此避让标题，滚动时仍可进入标题背景；不写死标题高度。依据：所选官方 SDK 的 `HdsNavigationTitleBarOptions`、`TitleBarContentOptions`、`BottomBuilderParams`，以及 [onAreaChange](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-arkui/arkui-ts/ts-universal-component-area-change-event.md)。48 vp 页签区域保留实测布局与点击范围，文字页签由 HdsTabs 渲染。

路由构造器采用单一 if/else 链，只产生一个根分支，并允许无参数页面；NavPathStack 使用 @State 管理。修复前多个独立 if 分支违反 navDestination 的单根要求，对应用户报告的书签和关于页空白。依据：[官方 Navigation.navDestination](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-arkui/arkui-ts/ts-basic-components-navigation.md#navdestination10)。相关 TabContent 显式关闭默认裁剪，避免阻断标题背景中的内容绘制；依据：[TabContent 默认裁剪说明](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-arkui/arkui-ts/ts-container-tabcontent.md)。

针对滚动截图中最上方标题仍为黑色背景的问题，标题栏显式配置 `BlurStrategy.ENABLE`、`ScrollEffectType.GRADIENT_BLUR`、透明背景与 24 vp 模糊半径，关闭随滚动渐变，保留系统 ADAPTIVE 材质；依据所选 SDK 的 `TitleBarStyleOptions`、`ScrollEffectOptions` 和 `HdsNavigationBackgroundStyle`。相关容器采用 `clip(false)`，瀑布流使用 `cachedCount(2, true)`，保留视口外缓存项的绘制。用户后续确认书签标题效果正常，但主页快速滚动时模糊短暂消失；主页移除与持续模糊无关的 `bindToScrollable`，使标题配置不再连接滚动效果控制器，与书签页一致，需在设备复测。缓存数量不变，未将该现象当作缺图处理。参考：[Huawei HdsNavigation 模糊示例](https://developer.huawei.com/consumer/cn/doc/harmonyOS-guides/ui-design-navigation-dynamic-blur-demo/)、[HdsNavigation 顶部背景问题](https://developer.huawei.com/consumer/cn/doc/harmonyos-faqs/faqs-arkui-1095/)、[WaterFlow.cachedCount](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-arkui/arkui-ts/ts-container-waterflow.md#cachedcount14)。搜索图标显式使用系统前景色，适配深色背景。

第 20 次构建的用户截图显示：上方 BOARD 页签是蓝色实心选中块，与底部系统玻璃材质不一致。按用户要求，上方改用与底栏相同的 `HdsTabs`、`BarPosition.End` 和 `barFloatingStyle`，在短容器中将组件的底栏放置于标题下方。上下共用 `glassTabs`，包含同一组响应式宽度和 `ADAPTIVE` 材质类型/等级；顶部请求 40 vp 页签高度、48 vp 容器及 4 vp 底边距，底栏保持原有高度和 8 vp 底边距。去除 BOARD 实心选中背景、额外背景模糊和外层圆角裁剪，由 HDS 渲染玻璃与选中反馈。顶部为文字页签，底部保留图标和文字。依据所选官方 SDK 的 `HdsTabsAttribute.barHeight/barFloatingStyle` 与 `HdsTabsFloatingStyle`。尺寸属于本应用适配值；相同配置不代表设备上已验证像素一致，紧凑高度、文字选中反馈和内容背后的实际材质效果需在新包检查。

第 21 次构建的设备截图显示上方胶囊周围存在整块暗色区域，用户同时反馈点击切换突兀。顶部独立设置 `barBackgroundStyle` 与悬浮栏 `gradientMask`：`maskColor: Color.Transparent`、`maskHeight: 48`，组件自身也使用透明背景，保留 ADAPTIVE 胶囊材质；底栏遮罩保持默认配置。依据所选 SDK 的 `HdsTabsBackgroundStyle`、`HdsTabsFloatingStyle.gradientMask`。顶部点击通过 `SwiperController.changeIndex(index, true)` 发起内容动画，Swiper 不再绑定随选择变化的 index；`onAnimationStart/onChange` 同步页签和实际页面，重复选择不会重复发起动画。Swiper 使用 260 ms、`Curve.EaseInOut`，HdsTabs 同步设置 `animationDuration(260)`。依据：[SwiperController.changeIndex](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-arkui/arkui-ts/ts-container-swiper.md#changeindex12)、[Swiper.duration](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-arkui/arkui-ts/ts-container-swiper.md#duration)、[Tabs.onChange](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-arkui/arkui-ts/ts-container-tabs.md#onchange)。时长是应用适配值；遮罩与动画实际效果仍待新包设备复核。

瀑布流按实际可用宽度、列数和 8 vp 列间距计算卡片宽度，统一设置 FlowItem、卡片及图片尺寸，避免百分比子项溢出列宽。详情和全屏查看器的上下覆盖控件使用 API 20 的 `layoutGravity(LocalizedAlignment.TOP/BOTTOM)`；`align` 只对齐容器内部内容，不能决定该容器在父 Stack 中的位置。依据：[官方位置属性文档](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-arkui/arkui-ts/ts-universal-attributes-location.md#layoutgravity20)。

Вход открывается внутри ArkWeb, как WebView в PiPixiv. Обрабатывается только верхнеуровневый возврат pixiv://account, код однократный, PKCE-проверяющая строка живёт в памяти до 10 минут. Отмена и повторный вход сбрасывают попытку. Ошибки сертификата отменяют загрузку через SslErrorHandler.handleCancel(). Приложение не читает пароль и не внедряет JavaScript для извлечения сессии.

作品详情按用户提供的 PiPixiv 截图调整：等比例通栏图片、标题/统计、标签、作者卡片；顶部返回/主页、居中页码和菜单，底部保存/收藏悬浮按钮。按钮由 ArkUI Button、SymbolGlyph 和 backgroundBlurStyle(COMPONENT_THICK) 实现，不自行绘制玻璃材质。顶部控件在交互后 3.5 秒隐藏；全屏查看器也采用覆盖式控件，保留完整图片区域。

按用户后续截图与要求，保存/收藏改为同一个 Row 胶囊：两个 48 vp 按钮共用外层背景模糊，内部按钮关闭独立模糊，保留各自点击与加载状态。详情顶部控件和全屏覆盖控件采用 220 ms 的 `TransitionEffect.OPACITY.animation` 进出过渡；3.5 秒隐藏计时不变。标签使用原生 `ControlSize.SMALL` 胶囊按钮、10 vp 水平内边距及 Flex 主/交叉轴 6 vp 间距，按原顺序自动换行，长标签限制在容器宽度内。依据：[Button](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-arkui/arkui-ts/ts-basic-components-button.md)、[Flex.space](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-arkui/arkui-ts/ts-container-flex.md#flexspaceoptions12)、[组件转场](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-arkui/arkui-ts/ts-transition-animation-component.md#transitioneffect10)。尺寸与时长是本应用的适配参数，不声称为 Huawei 指定值。

原图地址来自 C++ 解析的 meta_single_page.original_image_url 或 meta_pages[].image_urls.original，保留分页索引，不推测缺失地址。仅激活的全屏页加载原图；Image.autoResize(false) 保留原始解码分辨率，不经过 2048 像素预览解码。依据：[Image.autoResize](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-arkui/arkui-ts/ts-basic-components-image.md#autoresize)。切页释放原图组件，取消旧请求并清理临时文件。

保存当前原图使用 [HTTP requestInStream/dataReceive/dataEnd](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-network-kit/js-apis-http.md) 按分片落盘，等待 HTTP 200 与 dataEnd 均完成，再通过 [DocumentViewPicker.save](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-core-file-kit/js-apis-file-picker.md) 和 [fileIo.copyFile](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-core-file-kit/js-apis-file-fs.md) 导出。用户取消不创建副本，不申请广泛存储权限；无原图地址时禁用保存按钮。收藏按钮复用 Pixiv 公开书签接口，未增加独立的“赞”接口。

主页采用“插画/漫画”两页及 HDS 文字页签，保留顶部 HDS 标题材质；根页面隐藏返回按钮，标题右侧可进入现有搜索。推荐漫画使用 PiPixiv PixivApi.getMangaRecommended 的 v1/manga/recommended。底部入口为主页/排行/动态/搜索/账号，保持 HdsTabs.barFloatingStyle 和 ADAPTIVE 系统材质。书签由主页悬浮入口和账号进入。

作品卡片采用圆角图片、名称/作者与独立收藏按钮，并使用 [WaterFlow/FlowItem](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-arkui/arkui-ts/ts-container-waterflow.md) 按图片比例排列；极端长宽比限制为 0.5–2，仅影响卡片预览。保留 LazyForEach、自动分页及 [contentStartOffset/contentEndOffset](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-arkui/arkui-ts/ts-container-scrollable-common.md#contentstartoffset22)，内容可滚动经过悬浮栏，末项可完整露出。卡片布局为 PiPixiv 适配，不宣称是 Huawei 的现成页面模板。

画师主页按用户手机截图与上游 ProfileDetailScreen/ProfileDetailWideLayout/ProfileIdentityHeader/ProfileDetailFields/ProfileDetailSheet、四个作品预览组件及 ProfileDetailViewModel 移植：窄屏单一原生 List 顺序承载资料与五类预览，>=840 vp 时使用 320 vp 可滚动资料栏和右侧作品列表。首屏不再嵌套可向边界外绘制的 Feed，消除资料覆盖图片。作品预览遵循上游 96 vp 最小缩略图、两行上限；小说最多三项。查看全部进入独立 WaterFlow 分页目的页，保持每个页面只有一个主滚动容器。

使用所选 SDK 的 HdsNavDestination、原生 List/Scroll、bindSheet、bindMenu、bindContentCover、Button 与系统 Symbol。保留 HDS 玻璃标题；滚动偏移驱动紧凑头像/姓名显示。封面使用 [linearGradientBlur](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-arkui/arkui-ts/ts-universal-attributes-image-effect.md#lineargradientblur12)，渐变模糊参数为应用对原参考图的适配。资料复制使用 [BasicServicesKit pasteboard](https://developer.huawei.com/consumer/en/doc/harmonyos-references/js-apis-pasteboard/)，网页资料请求语言使用 [LocalizationKit i18n.System.getSystemLanguage](https://developer.huawei.com/consumer/en/doc/harmonyos-references/js-apis-i18n/)。新增资源直接沿用上游全部 13 种语言译文。布局和尺寸属于应用实现，不是 Huawei 强制模板；HAP 编译成功后仍须实机核对滚动、模糊和弹层。

作者的完整插画/漫画、插画与漫画收藏、相似作者列表通过显式 edgeToEdge 参数关闭 Refresh 的边界裁剪，WaterFlow 与外层 Stack 同样允许边界外绘制，沿用主页与已确认书签页的沉浸方式；保留首尾内容偏移和原有横向间距。依据官方 [clip](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-arkui/arkui-ts/ts-universal-attributes-sharp-clipping.md) 与所选 SDK 的 HDS 标题安全区声明。

窄屏作者页关闭标题组件安全区，使横幅进入悬浮按钮下方；通过标题 stackBuilder 与正文 onAreaChange 的实际全局纵坐标差计算顶部留白。正文内层在该留白以下裁剪，确保横幅及滚动内容不进入状态栏；不硬编码状态栏或标题栏高度。宽屏保留原有标题避让。玻璃标题配置、封面模糊半径及封面本身高度保持不变。

作者页第 33 次构建的设备截图显示，关注数量与 ID 按钮虽未换行但文字基线不齐，正文的整体裁剪还截断了底部系统手势区域。两项改为相同 48 vp 高度和等权宽度的原生 Button，外层采用 [Row.alignItems](https://developer.huawei.com/consumer/en/doc/harmonyos-references/ts-container-row/) 垂直居中，文本仅一行。正文容器取消裁剪，保留底部延伸；状态栏单独用原生 Stack 中的背景层覆盖，其高度沿用标题与正文的实测坐标差，设置 HitTestMode.None，不截断底部，也不拦截触摸。继续保留横幅在按钮下方、状态栏下方的布局。

## 设置与原图保存

设置入口位于账号页；分组和各二级页面的语义取自上游 SettingScreen、BrowsingSettingScreen、SearchSettingScreen、HistorySettingScreen、PrivacySettingScreen、FileNameFormatScreen 及相关模块。控件采用 ArkUI List、CARD ListItemGroup、Toggle、Select、Slider、TextInput 和 Sheet，标题保留 HDS 原生玻璃。未使用 Android Material 布局实现。

文件输出依据 OpenHarmony 官方 save-user-file.md 的 DOWNLOAD 模式获取应用下载目录及持久授权，再经 fileUri.FileUri 转为可操作路径。用户选择逐次另存时使用 DocumentViewPicker.save 的 newFileNames。网络图片通过 requestInStream 分片落盘；成功响应、数据结束、非空内容及 Content-Length 一致后才交给 ImageSource 读取尺寸，不做缩放和重编码。常规目录使用同目录临时副本与 rename 提交，队列并发在执行入口限制为 1–6，默认 2。另存 URI 按平台能力通过目标 FD 拷贝。

官方参考：OpenHarmony docs/master/en/application-dev/file-management/save-user-file.md、reference/apis-core-file-kit/js-apis-file-picker.md、js-apis-file-fs.md、reference/apis-arkui/arkui-ts/ts-container-listitemgroup.md、ts-basic-components-toggle.md、ts-basic-components-select.md、ts-basic-components-slider.md。SDK 6.1.1 (24) 的 ArkTS 类型检查仅由 CI 执行。

### 设置性能修订

设置目录及选项定义缓存为稳定引用；Preferences 在初始化时读取一次，渲染、选择器和滚动相关读取只访问内存快照。原生系统权限/语言操作不放入逐行布局。控制行拆为独立组件，静态文字和导航行采用 renderGroup，保留 Toggle/Select 自身的原生交互和标题玻璃。设置页使用系统页面背景，使模糊仅采样当前页内容。二级数据页只读取当前分支，不在任意页面打开时解析全部下载、历史和翻译记录。

设置写入先过滤相同值，再批量校验和串行落盘；失败恢复旧快照并允许重试。通知携带真实变更键，下载并发/文件名/阅读偏好等不再触发根推荐流的 epoch 变化，作品列数单独更新网格。Node 直接执行目录与存储实现，验证 10,000 次读取不重复创建资源或跨越 Preferences 桥，验证无效批量写入、失败恢复及快速连续更新。此检查不是设备帧率测量；ADB 未发现连接设备，需用新包复查实际滚动与导航。

### 设置页面视觉参考

按用户指定，从连接手机读取四张 HarmonyOS 设置参考图：Screenshot_20270102-152719、152722、152740、152746（Droidmony）。最新的 154622 截图是 Android 通知栏，未用于设置样式。原图保存在工作区 pixmony-artifacts/screenshots/harmony-settings-reference/reference-2.png 至 reference-5.png。

主设置页改为无额外组标题的圆角卡片列表：系统 Symbol、32 vp 彩色圆形图标、48 vp 最小行高，文字可自然换行；组内分隔线从文字起点开始。二级参数按功能分组，带说明的设置独立成卡片，说明置于卡片外。数字值右对齐，长文本保持次级文字；Select 按钮透明，使用系统文字色、原生末端对齐菜单及 COMPONENT_ULTRA_THICK 菜单材质。Select 采用 ControlSize.SMALL，自适应文字，不设置固定宽高，避免默认 NORMAL 尺寸增高整行。开关可通过整行操作，原生 Toggle 保留独立的单击识别，不拦截列表滚动所需的触摸事件。危险操作采用系统警告色，入口与动作统一使用原生 Button 的触摸反馈。主标题请求 HDS 的 TitleSize.TITLE_ML，保留现有 HDS 模糊及安全区策略。

依据官方 [ListItemGroup](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-arkui/arkui-ts/ts-container-listitemgroup.md) 和 [ListItem](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-arkui/arkui-ts/ts-container-listitem.md)：CARD 样式默认存在组外边距、4 vp 内边距及列表项 48 vp 固定高度，因此显式统一组外边距 16 vp、行 padding 及自适应高度，避免重复留白和大字截断；使用 divider 的 startMargin/endMargin 绘制分隔线。Select 的 font、fontColor、menuAlign 与 menuBackgroundBlurStyle 采用[官方 Select API](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-arkui/arkui-ts/ts-basic-components-select.md)。标题大小来自所选 SDK 的 HdsNavigationTitle/TitleSize 声明。20 vp 圆角、间距及图标配色是对用户参考图的应用适配，不宣称为 Huawei 强制数值。分组在页面进入时生成；保持目录与 Preferences 内存缓存，滚动不增加存储或资源解析。参考图用于确认目标样式，不代表新 HAP 已完成设备视觉验证。

第 41 次 CI 发现分组边界的 Record 对象字面量不符合 ArkTS 规则，以及 ClickEvent 不提供 stopPropagation。边界改为显式 string[]；Toggle 使用独立 onClick 识别，保留 onChange，由原生父子手势规则处理，未使用 onTouch 拦截。依据 [官方单击事件](https://developer.huawei.com/consumer/en/doc/harmonyos-references/ts-universal-events-click/)、[父子同类手势的子组件优先规则](https://github.com/openharmony/docs/blob/master/en/application-dev/ui/arkts-gesture-events-multi-level-gesture.md) 及 SDK 类型声明。第 42 次 CI 已通过，下载后的 HAP、字节码及双架构原生库已复核；尚未在 HarmonyOS 设备上进行本次界面验证。

用户后续提供的新 HAP 设置截图显示语言值被截为“По …”，箭头前仍有大块空白。Select 仅设置 maxWidth 时，其内部文本不能可靠获得按钮的可用宽度。本次给 Select 明确 48% 行宽，并使用 API 20 的 TextModifier：文本 layoutWeight(1)、末端对齐及最多三行自然换行，沿用系统 body1 字体与次级颜色，不缩小字体。实例只在组件创建时配置一次。依据官方 Select.textModifier 示例及 controlSize/width 的布局优先级；新截图确认的是修订前问题，修改后仍需同屏复核。截图：pixmony-artifacts/screenshots/settings-language-truncation.png。

### 账号页与设置统一

用户手机当前账号页截图（pixmony-artifacts/screenshots/account-style-before.png）显示身份区姓名字号和留白过大，卡片外边距与 List 横向 padding 重复，普通入口仍使用无底色图标。按已确认的设置方向统一为同一 SettingsRow/SettingIcon：32 vp 彩色系统图标、48 vp 最小自适应行高、文字起点分隔线、16 vp 组外边距、20 vp 卡片圆角和 12 vp 组间距。List 取消重复横向 padding，保留原有实测顶部偏移、96 vp 尾部避让及 clip(false)，HDS 标题与底部玻璃栏沿用根页面实现。

身份区采用原生普通 Button、56 vp 头像和系统 headline8 姓名字号，ID 紧随姓名；姓名与辅助文字自然换行。资料加载进度放在身份行尾，未登录时同一身份卡可打开现有网页登录。作品和关注数采用等权原生 Button，关注数接入现有 userFollowing 集合路由，作品仍进入本人资料。书签/关注动态/我的作品与设置/关于分组排列；退出为单独的系统警告色动作行，进行中原位显示 LoadingProgress 并禁用重复点击，保留现有确认与失败重试。

使用 [ArkUI CARD 列表](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-arkui/arkui-ts/ts-container-listitemgroup.md)、[Button](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-arkui/arkui-ts/ts-basic-components-button.md) 与官方系统 Symbol/字号资源，未自绘玻璃或使用 Android 布局。头像尺寸、分组顺序及间距是本应用对参考风格的适配，不宣称为 Huawei 强制模板。此图记录修订前页面，最终 HAP 仍需同屏检查长姓名、未登录状态、统计入口、滚动避让和退出流程；CI 结果见根目录 docs/BUILD-VALIDATION.md。


### 原生顶部段落页签

用户手机上的“Приложения и службы”设置截图（pixmony-artifacts/screenshots/top-navigation-native-reference.png）显示标题下方为全宽胶囊、等权文字项及中性选中背景。本次主页与搜索结果的顶部切换统一使用官方 ArkUI TabSegmentButtonV2，由共享 NativeTopTabs 组合；不再将 BarPosition.End 的 HdsTabs 压缩为顶部页签。底部 HDS 栏维持既有配置。

依据 [官方 SegmentButtonV2](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-arkui/arkui-ts/ohos-arkui-advanced-SegmentButtonV2.md)：TabSegmentButtonV2 用于内容分类切换，采用原生选中背景、前景色、交互与过渡；通过 $selectedIndex 回调连接现有 SwiperController.changeIndex(index, true)，Swiper 的 onAnimationStart/onChange 将手势结果同步回页签。项目不绘制或手动移动选中块，不用蓝色 BOARD 替代中性选中态。

第 47 次构建的设备截图显示 COMPONENT_REGULAR 产生了不透明灰色背景，不能代表参考图的玻璃材质。升级 API 26 后，组件改用 backgroundSystemMaterial: new uiMaterial.ImmersiveMaterial({ style: uiMaterial.ImmersiveStyle.THIN })；不设置额外背景色和手工圆角，由原生材质负责外观与反色。enableStateAnimation 使程序修改 selectedIndex 时也启用属性动画。保留 HDS 标题原有配置；左右 16 vp、40 vp 最小高度、48 vp 标题底部区域、4 vp 内边距和系统 body1 字号属于应用适配。

依据所下载 SDK 的 @ohos.arkui.advanced.SegmentButtonV2.d.ets 与 @ohos.arkui.uiMaterial.d.ts：backgroundSystemMaterial、ImmersiveMaterial 从 API 26.0.0 公开；enableStateAnimation 从 API 24 提供。材质效果受设备能力及系统设置影响。CI 在编译前核对实际 API 26、材质声明及 UIDesignKit，拒绝误装 API 24。需在新 HAP 上复查玻璃边界、深浅色、大字、点击/滑动/快速反向切换；尚未声称完成设备验收。

### 浅色设置卡片背景（2027-01-02）

手机截图 Screenshot_20270102-184936、184939 显示设置与账号页使用白色页面背景，原生 CARD 分组因此与页面融合；184927 的系统设置参考则为浅灰底上的白色卡片。本次页面改用系统 ohos_id_color_sub_background，保留 ListItemGroupStyle.CARD/ListItemStyle.CARD 的原生卡片颜色。账号根导航同步该背景，覆盖标题及系统区域；设置二级页使用同一背景，下载任务卡片采用 ohos_id_color_background。

颜色依据官方 OpenHarmony [基础资源](https://github.com/openharmony/global_system_resources/blob/master/systemres/main/resources/base/element/color.json)与[深色资源](https://github.com/openharmony/global_system_resources/blob/master/systemres/main/resources/dark/element/color.json)：sub_background 的浅色为 #F1F3F5，深色为黑色，background 及 CARD 表面由系统适配。没有增加自定义固定灰色，也不替换现有 HDS 玻璃材质。参考图位于工作区 pixmony-artifacts/screenshots/light-theme-20270102；修改后设备视觉仍待确认。

### 作品详情与原生交互（本次修订）

以 PiPixiv 的 PictureScreen、ArtworkDetailSections、ArtworkTopBar、ArtworkActionToolbar、BottomBookmarkSheet、CommentScreen 和 ImagePreviewScreen 为行为依据，并对照工作区 phone-artwork-reference.png、phone-artwork-controls-reference.png。纵向连续展示作品页面，其后为标题、统计、本地日期时间、完整说明、译名标签、漫画系列、作者与作品预览、评论入口和自动分页相关推荐；保留用户指定的玻璃按钮与统一下载/分享/收藏胶囊。横向 Swiper 使用打开时的来源列表，仅激活页请求详情及触发提示，相邻预组合页不发起详情请求。

控件采用官方 [List](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-arkui/arkui-ts/ts-container-list.md)、[Swiper](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-arkui/arkui-ts/ts-container-swiper.md)、[ImageAnimator](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-arkui/arkui-ts/ts-basic-components-imageanimator.md)、bindSheet、Menu、Toggle、TextInput、TextArea 与 Share Kit；类型以实际 API 26 SDK 声明为准。ImageAnimator 使用 fixedSize(true)，各帧 duration 来自 Pixiv 元数据；文件流式下载至缓存，解压后仅引用文件，离开组件清理。普通预览按解码后的图片尺寸计算独立比例；全屏原图不缩放解码尺寸，并可临时切换原图/高/中画质。

顶部控件在图片区三秒后淡出；隐藏后的首次点击只显示控件，信息区或操作面板打开时暂停隐藏。标签、系列、作者、相关推荐保留内部路由；长按图片打开当前页原图保存、图片分享、另存为与链接操作。收藏长按编辑公开/私密及最多十个标签。评论支持分页、回复、表情选择和 ImageSpan 行内显示、贴图、本人删除、本地屏蔽与举报。宽屏使用双列布局；本次未实现上游可调整三窗格及漫画 OCR 翻译叠层。这里的业务顺序来自 PiPixiv，非 Huawei 强制布局；尚待最终 HAP 的设备交互与视觉复核。

图片系统分享成功打开后保留源缓存，由已有超过一小时的缓存清理回收；不在分享面板关闭时立即删除，避免接收应用仍在读取 URI。另存为完成或分享启动失败时仍立即回收临时文件。
