# Подтверждение сборки Pixmony

Дата: 1 января 2027.

- Репозиторий: Veynamer/pixmony, настоящий GitHub fork darriousliu/PiPixiv.
- Основная ветка: harmonyos.
- Исходная ревизия HAP: b6699f9ef6fc652c96930f92a5ffbe00512454f6.
- GitHub Actions: [успешный прогон №5](https://github.com/Veynamer/pixmony/actions/runs/53128175404), оба задания checks и hap завершились успешно.
- Локально выполнены только проверки без компиляции: согласованность проекта, ресурсов и импортов, пять общих тестов, git diff --check, проверка скачанного архива.
- C++ тесты ядра, компиляция ArkTS и кросс-компиляция C++ выполнялись в GitHub Actions.
- SDK: HarmonyOS 6.1.1 (24), Command Line Tools 6.1.1.280, Hvigor 6.24.2 — по образцу HeliBoard.

Артефакт Pixmony-Harmony-debug-5 содержит entry-default-unsigned.hap, SHA256SUMS и BUILD-INFO.txt. HAP размером 4 168 527 байт. SHA-256:

    b53d170bc4aa1baa24209ef00b24aca6413d1ca254169e8ca9ed165dfdfb2170

После скачивания проверены контрольная сумма, структура пакета, ELF-заголовки libpixmony.so для arm64-v8a (AArch64) и x86_64, наличие байткода ArkUI ets/modules.abc с заголовком PANDA.

Локальная копия артефакта: /home/vehans/pixmony-artifacts/run-5/entry/build/default/outputs/default/entry-default-unsigned.hap.

HAP не подписан. Установка, живая авторизация Pixiv, сеть и внешний вид на устройстве HarmonyOS 7 пока не проверены. Это первая версия порта, а не полное соответствие функциям PiPixiv; список оставшихся функций указан в README.
