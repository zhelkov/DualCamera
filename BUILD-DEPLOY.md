# DualCamera — порядок сборки и выкладки (для ИИ-помощника)

## Среда

- Пользователь работает на **Windows** (у него нет Mac и Xcode).
- Сборка выполняется **в облаке**: GitHub Actions на macOS-26 (`.github/workflows/build.yml`), необходимом для Swift 6.2-зависимости Core ML-шумоподавления.
- Установлен и авторизован GitHub CLI (`gh`). Из PowerShell он доступен как `gh`.
- Репозиторий публичный → сборки бесплатны.

## Важно про триггер сборки

`.github/workflows/build.yml` запускается по `push` **только в `main`**, поэтому рабочая ветка `feature/new-hud` собирается вручную:

```powershell
gh workflow run "Build IPA" --ref feature/new-hud
```

После запуска команда вернёт ссылку вида `https://github.com/zhelkov/DualCamera/actions/runs/<RUN_ID>` — запомнить `RUN_ID`.

## Полный цикл «правка → ссылка пользователю» (PowerShell)

1. Внести правки в файлы проекта.

2. При сборке GitHub Actions скачивает зафиксированную версию DeepFilterNet3 и проверяет SHA-256; модель добавляется в IPA для офлайн-обработки. Поднять версию в `project.yml` (иначе пользователь не отличит сборки):

   ```
   CURRENT_PROJECT_VERSION: '135'      # +1 к предыдущему
   MARKETING_VERSION: '1.8.86'         # +0.0.1
   ```

3. Закоммитить, запушить, запустить сборку:

   ```powershell
   cd D:\DualCamera
   git add -A
   git commit -m "Краткое описание" -m "Co-authored-by: Copilot <223556219+Copilot@users.noreply.github.com>"
   git push origin feature/new-hud
   gh workflow run "Build IPA" --ref feature/new-hud
   ```

4. Дождаться завершения (можно фоном, `gh run watch <RUN_ID> --exit-status --interval 20`).

5. Если сборка упала — вытащить ошибки компиляции:

   ```powershell
   gh run view <RUN_ID> --log 2>&1 | Select-String -Pattern 'error:' | Select-Object -First 20
   ```

6. Скачать артефакт и **проверить версию внутри IPA** (не доверять «на глаз», что установилась новая сборка):

   ```powershell
   $d="$env:TEMP\ipa_<build>"; Remove-Item -Recurse -Force $d -ErrorAction SilentlyContinue
   New-Item -ItemType Directory -Path $d | Out-Null
   gh run download <RUN_ID> -D $d
   $ipa = (Get-ChildItem -Recurse $d -Filter *.ipa).FullName
   @'
import zipfile, plistlib, sys
z = zipfile.ZipFile(sys.argv[1])
name = [n for n in z.namelist() if n.endswith("Info.plist") and n.count("/")==2][0]
d = plistlib.loads(z.read(name))
print(d.get("CFBundleShortVersionString"), d.get("CFBundleVersion"))
'@ | python - $ipa
   ```

   Ожидаемый вывод — версия и билд из шага 2.

7. Опубликовать релиз с чистой ссылкой на `.ipa`:

   ```powershell
   New-Item -ItemType Directory -Force "$env:TEMP\rel" | Out-Null
   Copy-Item $ipa "$env:TEMP\rel\DualCamera.ipa" -Force
   @"
Релиз <версия> (build <билд>).

- пункт 1 изменений
- пункт 2 изменений

Установка: скачать DualCamera.ipa и установить через AltStore / Sideloadly / Xcode.
"@ | Set-Content "$env:TEMP\rel\notes.md" -Encoding UTF8
   gh release create v<версия> "$env:TEMP\rel\DualCamera.ipa" --title "DualCamera <версия>" --notes-file "$env:TEMP\rel\notes.md" --target feature/new-hud
   Start-Sleep -Seconds 6
   gh release edit v<версия> --draft=false --latest
   ```

   GitHub иногда отвечает 500 и создаёт **черновик** — поэтому нужен `release edit --draft=false --latest`.

8. Проверить, что ссылка живая, и удалить временные файлы:

   ```powershell
   try { (Invoke-WebRequest -Uri "https://github.com/zhelkov/DualCamera/releases/download/v<версия>/DualCamera.ipa" -Method Head -MaximumRedirection 5 -UseBasicParsing).StatusCode } catch { $_.Exception.Message }
   Remove-Item -Recurse -Force "$env:TEMP\ipa_<build>","$env:TEMP\rel" -ErrorAction SilentlyContinue
   ```

9. Дать пользователю **прямую ссылку**:

   ```
   https://github.com/zhelkov/DualCamera/releases/download/v<версия>/DualCamera.ipa
   ```

## Важные примечания по выкладке

- Артефакт GitHub Actions — это **zip**, внутри `DualCamera.ipa`. Пользователю давать ссылку на **release**, а не на артефакт.
- Имя артефакта в workflow: `DualCamera-ipa`.
- Если пользователь пишет «изменений не вижу» — это почти всегда старая установка: проверять версию в IPA и просить посмотреть строку версии в шторке настроек.
- Короткие Swift-строки (≤15 байт) инлайнятся в бинарник, поэтому поиск коротких литералов в IPA ничего не доказывает — проверять длинные строки или `Info.plist`.
- Каталоги `ipa_archive/` (старый способ хранения) сейчас не нужны: IPA скачивается во временную папку и удаляется после публикации.

## Как пользователь устанавливает (Windows + AltStore)

1. Пользователь открывает прямую ссылку на `.ipa` в **Safari на iPhone** — файл скачивается.
2. На iPhone: приложение **«Файлы»** → нажать на `DualCamera.ipa`.
3. Нажать **«Поделиться»** (квадрат со стрелкой) → выбрать **AltStore**.
4. AltStore подписывает и устанавливает (бесплатный Apple ID, подпись действует 7 дней, затем продлевать).

Если AltStore пишет «AltServer could not be found»: на компьютере должен быть запущен **AltServer** (трей Windows), iPhone и ПК в одной Wi-Fi сети или по USB, установлен iTunes.

## Стиль общения с пользователем

- Пользователь — **владелец продукта, не программист**.
- Сначала вывод, потом подробности. Одна мысль — одно предложение.
- Имена файлов/функций указывать в скобках.
- Давать конкретные шаги и прямые ссылки, без «вопросов-загадок».
- Язык — русский.
