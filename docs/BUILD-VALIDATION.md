# Подтверждение сборки Pixmony

Дата: 1 января 2027.

- Репозиторий: Veynamer/pixmony, GitHub fork darriousliu/PiPixiv; основная ветка harmonyos.
- Исходная ревизия HAP: 6a605ccde624f229371642f7f63846328db8b511.
- GitHub Actions: [успешный прогон №11](https://github.com/Veynamer/pixmony/actions/runs/53135942989), задания checks и hap завершились успешно.
- В сборку включены веб-вход Pixiv с PKCE, ArkWeb, плавающая панель HdsTabs с системным материалом ADAPTIVE, компактная верхняя панель Tabs с размытием и заголовки HdsNavigation/HdsNavDestination с системным материалом. Ленты подгружаются автоматически. Добавлены карточка аккаунта, работы пользователя, просмотр работы с описанием/тегами/статистикой, полноэкранная галерея с жестами и похожие работы.
- Локально выполнены только проверки без компиляции: согласованность проекта, ресурсов и импортов, семь Python-тестов, семь Node-тестов жизненного цикла WebAuth и автоматической пагинации, git diff --check и проверка скачанного пакета.
- C++-тесты ядра, компиляция ArkTS и кросс-компиляция C++ выполнены только в GitHub Actions.
- SDK: HarmonyOS 6.1.1 (24), Command Line Tools 6.1.1.280, Hvigor 6.24.2 — по образцу HeliBoard.

Опубликованы ровно два отдельных артефакта без ZIP-обёртки:

| Файл | Размер |
| --- | ---: |
| Pixmony-0.1.0-build11-unsigned.hap | 4 472 248 байт |
| BUILD-INFO.txt | 446 байт |

SHA-256 HAP:

    e008b2714af83d91a095b36617080afce65eb0a90dfd3a57e5b8784626926a79

После скачивания через GitHub API проверены совпадение SHA-256 с BUILD-INFO.txt, исходная ревизия, целостность пакета, module.json, resources.index, ELF-заголовки libpixmony.so для arm64-v8a (AArch64) и x86_64, наличие байткода ArkUI ets/modules.abc с заголовком PANDA. Внешнего ZIP с вложенным HAP нет; сам формат HAP является ZIP-контейнером приложения. BUILD-INFO.txt скачивается обычным текстом.

Локальные копии находятся в /home/vehans/pixmony-artifacts/run-11/.

Официальные декларации HdsTabsFloatingStyle.systemMaterialEffect, HdsNavigationTitleBarOptions.style.systemMaterialEffect и hdsMaterial из выбранного SDK прочитаны в логе CI; тип и уровень ADAPTIVE передают выбор материала системе. Установка, живая авторизация Pixiv, сеть и внешний вид на устройстве HarmonyOS 7 пока не проверены. HAP не подписан. Это первая версия порта, а не полное соответствие функциям PiPixiv; оставшиеся функции указаны в README и harmony/docs/port-status.md.

第 11 次构建启用共享标题栏的组件级安全区，并移除窄页签的默认垂直内边距，针对 ADB 截图中的顶部重叠和文字裁切问题。CI 编译及下载产物校验通过；修复后的账号和顶部页签外观仍需安装本次 HAP 后复核。
