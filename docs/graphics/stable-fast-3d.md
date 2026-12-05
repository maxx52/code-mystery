# Stable Fast 3D на CPU

Stable Fast 3D работает в Ubuntu WSL2. Исходники генератора, Python-окружение, веса и кэши находятся в `D:\code-mystery-local-sf3d` (`/mnt/d/code-mystery-local-sf3d`). Blender 5.3 запускается из Windows через существующий Graphics Pipeline.

## Доступ к весам

1. Войдите в бесплатный аккаунт Hugging Face и примите условия на [странице Stable Fast 3D](https://huggingface.co/stabilityai/stable-fast-3d).
2. Создайте токен с разрешением Read на [странице токенов](https://huggingface.co/settings/tokens).
3. После установки зависимостей запустите в PowerShell следующую команду. Введите токен в интерактивном запросе и ответьте `n` на предложение добавить его в Git credentials. Токен будет храниться внутри домашнего каталога Ubuntu.

```powershell
wsl.exe -d Ubuntu -- bash -lc 'umask 077; export HF_HOME=/mnt/d/code-mystery-local-sf3d/hf HF_TOKEN_PATH=$HOME/.config/code-mystery/hf-token; /mnt/d/code-mystery-local-sf3d/env/bin/huggingface-cli login'
```

Для скачивания только необходимых файлов после входа используется следующая команда.

```powershell
wsl.exe -d Ubuntu -- bash -lc 'export HF_HOME=/mnt/d/code-mystery-local-sf3d/hf HF_TOKEN_PATH=$HOME/.config/code-mystery/hf-token TMPDIR=/mnt/d/code-mystery-local-sf3d/tmp; /mnt/d/code-mystery-local-sf3d/env/bin/huggingface-cli download stabilityai/stable-fast-3d config.yaml model.safetensors --local-dir /mnt/d/code-mystery-local-sf3d/weights'
```

## Генерация и проверка

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File scripts/assets/sf3d.ps1 -Image assets/source/sf3d-benchmark/tower-reference.png -TextureResolution 512
```

Один запуск обрабатывает одно изображение на CPU. По умолчанию используются четыре потока. Параметр `-Threads 2` уменьшает нагрузку на хост. Скрипт сохраняет исходный GLB и `performance.json` в отдельную папку под `assets/source`, затем вызывает Graphics Pipeline. Его результаты, включая GLB-кандидат, три PNG и `report.json`, находятся в отдельной папке `.graphics`. Пиковое значение RSS относится к процессу генерации в Ubuntu, время включает загрузку модели и запись GLB. Отчёт также показывает число треугольников исходного GLB и размеры вложенных изображений. Blender проверяет геометрию повторно. Каталоги с результатами находятся вне `public`.

Официальные инструкции и условия использования: [Stable Fast 3D](https://github.com/Stability-AI/stable-fast-3d) · [Community License](https://huggingface.co/stabilityai/stable-fast-3d#license).
