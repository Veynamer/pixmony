# Основание интерфейса

Дата проверки: 1 января 2027. SDK выбран по проекту Veynamer/HeliBoard: 6.1.1 (24). Обозначение HarmonyOS 7 описывает целевую систему пользователя, а не подтверждённую версию SDK.

Используются стандартные компоненты ArkUI с системными свойствами. Документация задаёт API, поведение и правила применения компонентов; готовой официальной раскладки клиента Pixiv у Huawei нет. Разделение функций Pixiv на экраны — адаптация приложения, а не приписанный Huawei шаблон.

| Задача | Компонент и официальная документация |
| --- | --- |
| Стек экранов и адаптация к планшету | [Huawei Navigation](https://developer.huawei.com/consumer/en/doc/harmonyos-guides/arkts-navigation-navigation), [OpenHarmony Navigation overview](https://github.com/openharmony/docs/blob/master/en/application-dev/ui/arkts-navigation-introduction.md), NavigationMode.Auto и NavDestination |
| Плавающая нижняя панель | HdsTabs из @kit.UIDesignKit; barOverlap(true), barFloatingStyle, BottomTabBarStyle и системные SymbolGlyphModifier. systemMaterialEffect явно включает hdsMaterial.MaterialType.ADAPTIVE и MaterialLevel.ADAPTIVE: тип и интенсивность материала выбирает система. Декларации выбранного официального SDK записываются в шаге CI Record official HDS Tabs API |
| Внутренние разделы ленты | [Huawei Tabs](https://developer.huawei.com/consumer/en/doc/harmonyos-guides/arkts-navigation-tabs), [официальный исходник руководства Tabs](https://github.com/openharmony/docs/blob/master/en/application-dev/ui/arkts-navigation-tabs.md) |
| Сетка работ | [Grid](https://github.com/openharmony/docs/blob/master/en/application-dev/ui/arkts-layout-development-grid-layout.md), LazyForEach и стандартный Refresh |
| Поиск | [Search](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-arkui/arkui-ts/ts-basic-components-search.md) |
| Изображения | [Image](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-arkui/arkui-ts/ts-basic-components-image.md), PixelMap, системный ImageKit |
| Веб-вход | [ArkWeb Web events](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-arkweb/arkts-basic-components-web-events.md), onLoadIntercept/onOverrideUrlLoading, WebResourceRequest, WebviewController; стандартные List и Button на экране аккаунта |
| PKCE | [Crypto Architecture Kit](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-crypto-architecture-kit/js-apis-cryptoFramework.md), createRandom/generateRandomSync, SHA256; параметры входа и OAuth перенесены из LoginUtil.kt и AuthApi.kt PiPixiv |
| Мост C++ | [Официальный Node-API process](https://github.com/openharmony/docs/blob/master/en/application-dev/napi/use-napi-process.md) |
| Сеть | [NetworkKit HTTP](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-network-kit/js-apis-http.md); maxRedirects требует API 23+, минимальный API приложения 24 |
| Хранение refresh-токена | [Asset Store Kit](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-asset-store-kit/js-apis-asset.md), DEVICE_UNLOCKED, токен менее 1024 байт |

Huawei отдаёт руководства через JavaScript-приложение; доступная HTML-оболочка не считалась доказательством содержания. При реализации прочитаны официальные исходники руководств OpenHarmony для используемых базовых ArkUI API. Для нижней панели используется поставляемый SDK компонент HdsTabs, без собственного рисунка стекла. Конкретное отображение системного материала зависит от платформы и требует проверки на устройстве. SDK 7 в сборке не заявляется.

Системные цвета ohos_id_color_background/text_secondary/component_normal и размеры ohos_id_text_size_body1/body2/headline6 обеспечивают выбор оформления платформой. Стандартные панели навигации, поля, кнопки и вкладки сохраняют поведение ArkUI. Отступы сетки относятся к компоновке содержимого и не выдаются за обязательную спецификацию Huawei.

Вход открывается внутри ArkWeb, как WebView в PiPixiv. Обрабатывается только верхнеуровневый возврат pixiv://account, код однократный, PKCE-проверяющая строка живёт в памяти до 10 минут. Отмена и повторный вход сбрасывают попытку. Ошибки сертификата отменяют загрузку через SslErrorHandler.handleCancel(). Приложение не читает пароль и не внедряет JavaScript для извлечения сессии.
