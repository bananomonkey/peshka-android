# Privacy / Конфиденциальность

## English

**Peshka's analysis runs entirely on your phone.** It has no Peshka servers, accounts, ads, analytics or
third-party tracking SDKs. The published 1.1.1 APK does not request the `INTERNET` permission at all. Builds
from 1.2.0 request `INTERNET` solely for the manual update check in Settings: the app connects to GitHub only
when you tap **Check for updates**, and never in the background.

You can verify the permissions of the published 1.1.1 APK yourself:

```bash
aapt2 dump permissions Peshka-1.1.1.apk
```

It lists only `SYSTEM_ALERT_WINDOW`, `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_MEDIA_PROJECTION` and
`POST_NOTIFICATIONS` (plus Android's internal non-exported receiver permission). There is no `INTERNET`. In
1.2.0 the same list adds `INTERNET`, used only as described under **Update check** below.

- **Update check (`INTERNET`, 1.2.0 and later).** Optional and user-initiated: tapping **Check for updates**
  in Settings asks the public GitHub Releases API (`api.github.com/repos/bananamonkey/peshka-android/releases/latest`)
  for the latest tag and release links. The request contains no account, settings, screen frames or board data.
  The app compares the version and opens the release or APK page in your system browser if you choose; there
  are no automatic or background checks and no telemetry. External links opened by the app are restricted to
  `draughts.io` and this project's GitHub pages.
- **Screen capture (`MediaProjection`).** Used only while the analysis is running: Android shows its own consent
  dialog every time, and a foreground notification stays visible. Frames are processed in memory to recognise
  the board and pieces and are never written to a file, stored or transmitted. Analysis pauses while the Peshka
  app itself is in the foreground, and stops when you tap Stop or `■`.
- **Display over other apps (`SYSTEM_ALERT_WINDOW`).** Used to draw the floating panel and the move arrow over
  the game. It gives no access to what is on the screen.
- **Notifications (`POST_NOTIFICATIONS`).** Android requires a visible notification for the foreground screen
  capture service. Declining it does not give Peshka any other access.
- **Accessibility service (`Peshka — auto-play`, optional and off by default).** Used only to tap moves on your
  turn when you enable auto-play. To know whether Peshka itself is in the foreground, the service reads the
  package name of the active window from Android's window-change events; it does not read or store the text or
  content of windows and never sends anything anywhere. You can turn it off at any time in Android settings.
- **Your settings and history** (chosen language, side, arrow options, recent recognised positions and the
  offline game you saved with **Save**) are kept in the app's private storage on the phone. Peshka never sends
  them anywhere. Like any Android app, they may be included in the system backup if you have Android backup
  enabled on your device.
- **No analytics, no crash reporters, no ads.**

Questions or concerns: open an issue on GitHub.

---

## Русский

**Анализ Peshka работает целиком на вашем телефоне.** У неё нет серверов, аккаунтов, рекламы, аналитики и
сторонних SDK слежки. Опубликованный APK 1.1.1 вообще не запрашивает разрешение `INTERNET`. Сборки начиная
с 1.2.0 запрашивают `INTERNET` только для ручной проверки обновлений в настройках: приложение обращается к
GitHub, только когда вы нажимаете «Проверить обновления», и никогда в фоне.

Разрешения опубликованного APK 1.1.1 можно проверить самостоятельно:

```bash
aapt2 dump permissions Peshka-1.1.1.apk
```

Там только `SYSTEM_ALERT_WINDOW`, `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_MEDIA_PROJECTION` и
`POST_NOTIFICATIONS` (плюс внутреннее разрешение Android для неэкспортируемого приёмника). `INTERNET` нет. В
1.2.0 к списку добавляется `INTERNET`, и используется он только так, как описано в пункте «Проверка
обновлений» ниже.

- **Проверка обновлений (`INTERNET`, 1.2.0 и новее).** Необязательна и запускается только вами: нажатие
  «Проверить обновления» в настройках запрашивает публичный GitHub Releases API
  (`api.github.com/repos/bananamonkey/peshka-android/releases/latest`), чтобы узнать последний тег и ссылки на
  релиз. В запросе нет аккаунта, настроек, кадров экрана или данных доски. Приложение сравнивает версию и по
  вашему выбору открывает страницу релиза или APK в системном браузере; автоматических и фоновых проверок и
  телеметрии нет. Внешние ссылки, которые открывает приложение, ограничены `draughts.io` и страницами этого
  проекта на GitHub.
- **Захват экрана (`MediaProjection`).** Работает только во время анализа: Android каждый раз показывает своё
  окно подтверждения, а в шторке висит уведомление foreground-службы. Кадры обрабатываются в памяти для
  распознавания доски и фигур и никогда не записываются в файл, не хранятся и не передаются. Пока на экране
  открыта сама Peshka, анализ приостанавливается; он прекращается по кнопке «Остановить» или `■`.
- **Показ поверх других окон (`SYSTEM_ALERT_WINDOW`).** Нужен для плавающей панели и стрелки хода поверх игры.
  Доступа к содержимому экрана это разрешение не даёт.
- **Уведомления (`POST_NOTIFICATIONS`).** Android требует видимое уведомление для foreground-службы захвата
  экрана. Отказ от уведомлений не даёт Peshka никакого другого доступа.
- **Служба специальных возможностей («Peshka — автоигра», необязательная, по умолчанию выключена).** Нужна
  только для нажатий по рекомендованным ходам на вашем ходу, когда вы включили автоигру. Чтобы понимать,
  открыта ли сама Peshka, служба читает имя пакета активного окна из событий смены окон Android; она не читает
  и не сохраняет текст или содержимое окон и ничего никуда не отправляет. Её можно в любой момент выключить в
  настройках Android.
- **Настройки и история** (выбранный язык, сторона, параметры стрелки, последние распознанные позиции и
  сохранённая кнопкой **«Сохранить»** офлайн-партия) хранятся в закрытом хранилище приложения на телефоне.
  Peshka никуда их не отправляет. Как и у любого Android-приложения, они могут попасть в системную резервную
  копию, если на устройстве включено резервное копирование Android.
- **Никакой аналитики, отчётов о падениях и рекламы.**
