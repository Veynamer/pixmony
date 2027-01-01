# Подтверждение сборки Pixmony

Дата: 1 января 2027.

- Репозиторий: Veynamer/pixmony, GitHub fork darriousliu/PiPixiv; основная ветка harmonyos.
- Исходная ревизия HAP: c53c0d61e7db77bdd55eb54df665a4fe3352989f.
- GitHub Actions: [успешный прогон №10](https://github.com/Veynamer/pixmony/actions/runs/53134566424), задания checks и hap завершились успешно.
- В сборку включены веб-вход Pixiv с PKCE, ArkWeb, плавающая панель HdsTabs с системным материалом ADAPTIVE, компактная верхняя панель Tabs с размытием и заголовки HdsNavigation/HdsNavDestination с системным материалом. Ленты подгружаются автоматически. Добавлены карточка аккаунта, работы пользователя, просмотр работы с описанием/тегами/статистикой, полноэкранная галерея с жестами и похожие работы.
- Локально выполнены только проверки без компиляции: согласованность проекта, ресурсов и импортов, семь Python-тестов, семь Node-тестов жизненного цикла WebAuth и автоматической пагинации, git diff --check и проверка скачанного пакета.
- C++-тесты ядра, компиляция ArkTS и кросс-компиляция C++ выполнены только в GitHub Actions.
- SDK: HarmonyOS 6.1.1 (24), Command Line Tools 6.1.1.280, Hvigor 6.24.2 — по образцу HeliBoard.

Опубликованы ровно два отдельных артефакта без ZIP-обёртки:

| Файл | Размер |
| --- | ---: |
| Pixmony-0.1.0-build10-unsigned.hap | 4 471 608 байт |
| BUILD-INFO.txt | 446 байт |

SHA-256 HAP:

    18ca1bde54d4b91fcb6c8e0bcdfd0a6e8b8e0c826df95feb518780cec0fce500

После скачивания через GitHub API проверены совпадение SHA-256 с BUILD-INFO.txt, исходная ревизия, целостность пакета, module.json, resources.index, ELF-заголовки libpixmony.so для arm64-v8a (AArch64) и x86_64, наличие байткода ArkUI ets/modules.abc с заголовком PANDA. Внешнего ZIP с вложенным HAP нет; сам формат HAP является ZIP-контейнером приложения. BUILD-INFO.txt скачивается обычным текстом.

Локальные копии находятся в /home/vehans/pixmony-artifacts/run-10/.

Официальные декларации HdsTabsFloatingStyle.systemMaterialEffect, HdsNavigationTitleBarOptions.style.systemMaterialEffect и hdsMaterial из выбранного SDK прочитаны в логе CI; тип и уровень ADAPTIVE передают выбор материала системе. Установка, живая авторизация Pixiv, сеть и внешний вид на устройстве HarmonyOS 7 пока не проверены. HAP не подписан. Это первая версия порта, а не полное соответствие функциям PiPixiv; оставшиеся функции указаны в README и harmony/docs/port-status.md.
