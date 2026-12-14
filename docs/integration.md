# Интеграция со штатным полем

Исследован [DMS v2.1.2](https://github.com/duxlabs-dev/dux-shell/tree/v2.1.2), commit `43255a46ea01e9d0de1fe8ce9897c0d71566b2a8`. Проверены:

- [LockAuthWidget.qml](https://github.com/duxlabs-dev/dux-shell/blob/v2.1.2/quickshell/Modules/Lock/Widgets/LockAuthWidget.qml): штатный FocusScope, ручная обработка клавиатуры, IME commit sink, отображение маски и действия.
- [LockScreenContent.qml](https://github.com/duxlabs-dev/dux-shell/blob/v2.1.2/quickshell/Modules/Lock/LockScreenContent.qml): владение состоянием, passwordEdited, authFailed, PAM и восстановление фокуса.
- [PluginSettingsPage.qml](https://github.com/duxlabs-dev/dux-shell/blob/v2.1.2/quickshell/Modules/Settings/PluginSettingsPage.qml): глобальная карточка плагина размещает Settings.qml для плагинов с типом daemon. Для типа desktop она ведёт в редактор виджетов.
- [PluginService.qml](https://github.com/duxlabs-dev/dux-shell/blob/v2.1.2/quickshell/Services/PluginService.qml): getPluginPath, isPluginLoaded, loadPluginData, savePluginData и pluginDataChanged.

[Документация DMS](https://duxlabs.dev/docs/dms/plugin-development) разрешает desktop-плагины внутри lock surface, но сохраняет фокус за штатным password widget. API оформления внутренней маски через manifest не найден. Поэтому подготовлен минимальный визуальный адаптер, а не новый обработчик пароля.

## Граница адаптера

Loader внутри штатного passwordBox создаёт `DmsFieldAdapter.qml` из установленного плагина. Ему передаются только:

| Данные | Назначение |
| --- | --- |
| characterCount: int | Число масок; в demoMode фиксированное значение 6 |
| authState: string | idle / processing / error / success |
| maskVisible: bool | Убрать маску при штатном раскрытии пароля, U2F или разблокировке |
| maskLeft / maskRight: real | Отступы, сохраняющие место штатным действиям |
| cursorPosition: int / allSelected: bool | Позиция курсора и признак полного выделения |
| canDrawMask: bool / cursorX / cursorOffsetY | Готовность маски и координаты для штатного курсора |
| emptyBackspace() | Визуальная реакция на Backspace в пустом поле |
| authFailed() | Повторить реакцию на каждую ошибку DMS, даже если статус не изменился |

Текст пароля, события клавиш, объект PAM и lockHost в визуальные компоненты не передаются. Длина также не логируется и не сохраняется. При готовой маске скрывается только штатный текст. Обработчик мыши, FocusScope и курсор остаются штатными. Если для маски не хватает места или её слой скрыт, DMS рисует собственную маску.

После установки патча откройте **Settings → Plugins → Locksmith Labs** и выберите **Locksmith**. Пункт **Standard DMS field** возвращает исходный фон и маску. Выбор хранится в `fieldAdapterEnabled`. Если плагин выключен или Loader не может создать совместимый адаптер, DMS показывает обычное поле. При переходе сохраняются выбранный пресет, библиотека и язык. Без патча карточка по-прежнему показывает редактор и предпросмотр.

Патч добавляет визуальный адаптер в LockAuthWidget.qml и объявляет его версию в PluginService.qml. В режиме **Hide until typing** используются компоненты часов и даты DMS с настройками виджетов экрана блокировки. WidgetEditLayer.qml убирает их отдельные копии в этом режиме. Адаптер передаёт штатному полю значения анимации из **Animation Lab**. **Esc** очищает ввод и возвращает часы. LockScreenContent.qml передаёт **Esc** полю, когда клавиша дошла до экрана блокировки. **Auto-hide** возвращает часы после паузы, сохраняя ввод.

## Подготовка и применение

Нужен отдельный checkout DMS с тегом v2.1.2 и его DCommon submodule. Пакетная установка DMS с встроенным QML сама по себе не становится изменяемым checkout.

```sh
git clone --branch v2.1.2 --depth 1 --recurse-submodules https://github.com/duxlabs-dev/dux-shell.git /path/to/dux-shell-v2.1.2
python3 tools/prepare-dms-adapter.py /path/to/dux-shell-v2.1.2
```

Скрипт сверяет SHA-256 оригинальных файлов. Результат сохраняется в `.build/dms-v2.1.2/`, включая `locksmith.patch`. Для обновления предыдущего патча запустите установщик. Он проверяет исходные файлы из Git и применяет разницу к пользовательской копии.

После просмотра diff примените патч к этому отдельному checkout:

```sh
git -C /path/to/dux-shell-v2.1.2 apply --check /absolute/path/to/dms-locksmith/integration/dms-v2.1.2.patch
git -C /path/to/dux-shell-v2.1.2 apply /absolute/path/to/dms-locksmith/integration/dms-v2.1.2.patch
```

Запуск UI из checkout поддерживается CLI: `dms -c /path/to/dux-shell-v2.1.2/quickshell run`. Перед использованием настоящего lock surface проверьте это оформление в редакторе DMS. В настройках Lock Screen нажмите миниатюру обоев: в [исходнике LockScreenTab](https://github.com/duxlabs-dev/dux-shell/blob/v2.1.2/quickshell/Modules/Settings/LockScreenTab.qml) это вызывает `SessionService.lockEditorRequested()`, открывая демонстрационный экран. Он использует [LockScreenDemo](https://github.com/duxlabs-dev/dux-shell/blob/v2.1.2/quickshell/Modules/Lock/LockScreenDemo.qml), не настоящую session lock.

Чтобы вернуть оформление DMS в работающей оболочке, выберите **Standard DMS field** в карточке Locksmith. Чтобы убрать патч из отдельного checkout, выполните `git apply -R /absolute/path/to/dms-locksmith/integration/dms-v2.1.2.patch` в checkout и перезапустите оболочку.

## Палитра и движение

В карточке Locksmith откройте **Field gradient → Match wallpaper palette**. Поле использует приглушённые оттенки текущей палитры DMS. Цвет символов ввода и значков подбирается для светлой или тёмной темы. Чтобы палитра менялась вместе с обоями, в DMS выберите тему **Dynamic** на странице **Wallpaper & colors**. После выключения **Match wallpaper palette** возвращаются цвета пресета. [Палитра DMS](https://github.com/duxlabs-dev/dux-shell/blob/v2.1.2/quickshell/Common/Theme.qml)

Предпросмотр настроек использует [SessionData.getMonitorWallpaperImage](https://github.com/duxlabs-dev/dux-shell/blob/v2.1.2/quickshell/Common/SessionData.qml) для Theme.wallpaperSourceScreen. Это учитывает штатные настройки монитора и извлечённый кадр видеообоев. Сама палитра берётся из Theme, а не извлекается повторно сторонним процессом.

Нулевая Theme.currentAnimationBaseDuration принудительно включает reduced motion в адаптере. Ручное reduced также сохраняется. Градиент не вращается, не анимируется в покое и смещается лишь при увеличении characterCount.

## Объём минимальной интеграции

Нативно подключены фон, маски, морфинг, подложки, удаление, реакции, палитра, размеры поля, размер и видимость аватара. В режиме Locksmith обводка поля берётся из пресета. В режиме **Standard DMS field** применяется штатная рамка. **Show the Password placeholder** управляет обычной подсказкой пароля. Сообщения о проверке, PAM и аппаратном ключе остаются штатными. Длина маски ограничена вместимостью поля.

В режиме Locksmith поле использует собственные значки. Проверка показывается тремя пульсирующими точками, статичными при уменьшенном движении. Кнопка с клавиатурой открывает штатную экранную клавиатуру DMS. Отправка пароля, фокус, показ пароля и работа аппаратного ключа остаются в DMS. В лаборатории клавиатура создаёт только демонстрационные символы.

Маска подсвечивает полное выделение цветами темы и сдвигает видимую часть длинной строки вслед за курсором. Варианты расположения из HTML, произвольное перемещение штатных элементов и отдельные GNOME-анимации всего блока доступны в лаборатории.

Плагин предоставляет глобальный редактор и не добавляет виджет на экран блокировки. Применение оформления через обычную установку Plugin Browser потребует API визуального делегата в DMS.
