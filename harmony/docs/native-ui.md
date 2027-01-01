# Основание интерфейса

Дата проверки: 1 января 2027. SDK выбран по проекту Veynamer/HeliBoard: 6.1.1 (24). Обозначение HarmonyOS 7 описывает целевую систему пользователя, а не подтверждённую версию SDK.

Используются стандартные компоненты ArkUI с системными свойствами. Документация задаёт API, поведение и правила применения компонентов; готовой официальной раскладки клиента Pixiv у Huawei нет. Разделение функций Pixiv на экраны — адаптация приложения, а не приписанный Huawei шаблон.

| Задача | Компонент и официальная документация |
| --- | --- |
| Стек экранов и адаптация к планшету | [Huawei Navigation](https://developer.huawei.com/consumer/en/doc/harmonyos-guides/arkts-navigation-navigation), [OpenHarmony Navigation overview](https://github.com/openharmony/docs/blob/master/en/application-dev/ui/arkts-navigation-introduction.md), NavigationMode.Auto и NavDestination |
| Разделы приложения | [Huawei Tabs](https://developer.huawei.com/consumer/en/doc/harmonyos-guides/arkts-navigation-tabs), [официальный исходник руководства Tabs](https://github.com/openharmony/docs/blob/master/en/application-dev/ui/arkts-navigation-tabs.md) |
| Сетка работ | [Grid](https://github.com/openharmony/docs/blob/master/en/application-dev/ui/arkts-layout-development-grid-layout.md), LazyForEach и стандартный Refresh |
| Поиск | [Search](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-arkui/arkui-ts/ts-basic-components-search.md) |
| Изображения | [Image](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-arkui/arkui-ts/ts-basic-components-image.md), PixelMap, системный ImageKit |
| Вход | [TextInput](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-arkui/arkui-ts/ts-basic-components-textinput.md), InputType.Password, стандартные List и Button |
| Мост C++ | [Официальный Node-API process](https://github.com/openharmony/docs/blob/master/en/application-dev/napi/use-napi-process.md) |
| Сеть | [NetworkKit HTTP](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-network-kit/js-apis-http.md); maxRedirects требует API 23+, минимальный API приложения 24 |
| Хранение refresh-токена | [Asset Store Kit](https://github.com/openharmony/docs/blob/master/en/application-dev/reference/apis-asset-store-kit/js-apis-asset.md), DEVICE_UNLOCKED, токен менее 1024 байт |

Huawei отдаёт руководства через JavaScript-приложение; доступная HTML-оболочка не считалась доказательством содержания. При реализации прочитаны официальные исходники руководств OpenHarmony для используемых базовых ArkUI API. Проприетарные HDS-компоненты и визуальные особенности ещё не проверенного SDK 7 не имитируются.

Системные цвета ohos_id_color_background/text_secondary/component_normal и размеры ohos_id_text_size_body1/body2/headline6 обеспечивают выбор оформления платформой. Стандартные панели навигации, поля, кнопки и вкладки сохраняют поведение ArkUI. Отступы сетки относятся к компоновке содержимого и не выдаются за обязательную спецификацию Huawei.
