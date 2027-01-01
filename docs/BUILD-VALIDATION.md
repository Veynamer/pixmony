# Подтверждение сборки Pixmony

Дата: 1 января 2027.

- Репозиторий: Veynamer/pixmony, GitHub fork darriousliu/PiPixiv; основная ветка harmonyos.
- Исходная ревизия HAP: 35fd0353f6eaf508226dcae9ecbed125800ae493.
- GitHub Actions: [успешный прогон №8](https://github.com/Veynamer/pixmony/actions/runs/53130727644), задания checks и hap завершились успешно.
- В сборку включены веб-вход Pixiv с PKCE, ArkWeb и плавающая панель HdsTabs с явным системным материалом ADAPTIVE.
- Локально выполнены только проверки без компиляции: согласованность проекта, ресурсов и импортов, семь Python-тестов, три Node-теста жизненного цикла WebAuth, git diff --check и проверка скачанного пакета.
- C++-тесты ядра, компиляция ArkTS и кросс-компиляция C++ выполнены только в GitHub Actions.
- SDK: HarmonyOS 6.1.1 (24), Command Line Tools 6.1.1.280, Hvigor 6.24.2 — по образцу HeliBoard.

Опубликованы ровно два отдельных артефакта без ZIP-обёртки:

| Файл | Размер |
| --- | ---: |
| Pixmony-0.1.0-build8-unsigned.hap | 4 220 967 байт |
| BUILD-INFO.txt | 444 байта |

SHA-256 HAP:

    faa06b46c04253de5a82f23aa1f82395b25fb2f72c1368ba7f8e828307b97346

После скачивания через GitHub API проверены совпадение SHA-256 с BUILD-INFO.txt, исходная ревизия, целостность пакета, module.json, resources.index, ELF-заголовки libpixmony.so для arm64-v8a (AArch64) и x86_64, наличие байткода ArkUI ets/modules.abc с заголовком PANDA. Внешнего ZIP с вложенным HAP нет; сам формат HAP является ZIP-контейнером приложения. BUILD-INFO.txt скачивается обычным текстом.

Локальные копии находятся в /home/vehans/pixmony-artifacts/run-8/.

Официальные декларации HdsTabsFloatingStyle.systemMaterialEffect и hdsMaterial из выбранного SDK прочитаны в логе CI; тип и уровень ADAPTIVE передают выбор материала системе. Установка, живая авторизация Pixiv, сеть и внешний вид на устройстве HarmonyOS 7 пока не проверены. HAP не подписан. Это первая версия порта, а не полное соответствие функциям PiPixiv; оставшиеся функции указаны в README и harmony/docs/port-status.md.
