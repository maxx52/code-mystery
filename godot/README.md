# CODE MYSTERY — параллельный проект Godot

Godot-проект расположен отдельно от Vue/Vite/Babylon.js версии. Babylon.js, учебные задания, валидаторы, модели и ключи прогресса сохранены. Стартовая сцена Godot — `scenes/world/academy_redesign.tscn`; предыдущая Godot-сцена и Babylon-локация остаются в проекте.

## Запуск

- Godot 4.7.2 Standard, Compatibility renderer.
- Запуск проекта: `pwsh -File scripts/godot/run-godot.ps1` из корня репозитория; для редактора добавьте `-Editor`.
- Web-экспорт: `pwsh -File scripts/godot/export-godot.ps1 -Preset Web`; результат появится в `public/godot` и открывается через Vite по `/godot/index.html`.
- Windows-экспорт: `pwsh -File scripts/godot/export-godot.ps1 -Preset 'Windows Desktop'`.
- Измерение FPS: `godot --path godot -- --benchmark-seconds=10` (окно 1280 × 720).

## Структура

- `scenes/world`, `scenes/characters`, `scenes/ui` — игровая сцена, временные персонажи и внутриигровой HUD.
- `scripts/world` — композиция новой Академии и сохранённая предыдущая сцена.
- `scripts/characters` — управление от третьего лица, камера со столкновениями, следование Пикселя.
- `scripts/integration` — Web `JavaScriptBridge` с Vue-уроками и синхронизацией прогресса.
- `scripts/save` — сохранение проекта Godot и интеграция текущего прогресса.
- `assets/models/redesign` — выбранные glTF-модели архитектуры и природы; лицензии лежат рядом.
- `shaders` — вода водопада и градиентное небо для Compatibility renderer.
- `tests` — headless-проверки и диагностика размеров моделей.

## Ресурсы и художественные заметки

Новая сцена использует бесплатные Quaternius Medieval Village MegaKit и Stylized Nature MegaKit; источники, лицензии и повторный импорт — в `../assets/source/freepacks/ASSET_SOURCES.md` и `../scripts/godot/import-curated-art.ps1`. Герой и Пиксель временно используют неизменённые копии прежних GLB-моделей.

Сравнение Babylon.js и Godot, скриншоты, производительность и оставшиеся художественные задачи описаны в `../docs/graphics/academy-art-redesign.md`.

## Проверки

```powershell
& 'D:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe' --headless --path . --editor --quit
& 'D:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe' --headless --path . --script res://tests/test_runner.gd
npm.cmd test
npm.cmd run build
```

В Web-режиме Godot запрашивает существующий Vue-урок; Vue остаётся источником сохранённого учебного прогресса. Демосцена не подсказывает готовые ответы и не переводит игрока к следующей главе.
