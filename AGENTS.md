# CODE MYSTERY

## Godot migration

- Keep the Godot 4 work in `godot/` as a parallel project until it has passed visual, gameplay, progress, and performance checks. Preserve the existing Vue/Babylon game, lesson sequence, GLBs, and localStorage keys.
- Use GDScript and the Compatibility renderer. Import GLB files by copying them into `godot/assets/models`; do not transform or overwrite source assets in `public/models`.
- Keep educational validation and lesson content in the existing Vue application. Godot requests lesson IDs over the Web JavaScriptBridge and mirrors the existing progress; do not reveal completed answers or add a chapter.
- Do not replace current game models, merge the migration branch into `main`, or deploy the project without explicit approval.

## Tripo CLI и 3D-модели

- Используй Tripo CLI для создания детализированных 3D-моделей по утверждённому художественному описанию и референсам. В Windows запускай `tripo.cmd`. Руководство CLI хранится в `docs/graphics/tripo-cli.md`.
- Перед генерацией или обработкой, которая может списать кредиты, подготовь локальный план с `--dry-run --json`, если команда его поддерживает. Сообщи пользователю состав операций, оценку стоимости и шаги, для которых стоимость неизвестна. Получи явное согласие до запуска платной команды, включая повторную генерацию.
- Храни результаты генерации вне `public`, в `assets/source`, и проверяй их через Graphics Pipeline. Замена действующей игровой модели требует проверки GLB, рендеров и анимаций.
- Используй локально авторизованный профиль Tripo. Ключи и файлы профиля должны оставаться вне репозитория и переписки.

## Локальная генерация TripoSR

- Для бесплатных CPU-черновиков из изображения используй `scripts/assets/triposr.ps1` и независимое окружение WSL2 `D:\code-mystery-local-triposr`; устанавливай веса и кэш только на D. Настройка описана в `docs/graphics/triposr.md`.
- TripoSR запускается без API и кредитов, но медленно. Создавай результат в `assets/source`, затем проверяй его общей Blender Graphics Pipeline; не копируй непроверенную генерацию в `public/models`.
- Сохраняй исходный референс и результат отдельно. При импорте TripoSR учитывай, что `xatlas` в bake-режиме записывает OBJ под суффиксом `.glb`; используй подготовку материала и GLB-экспорт через общий pipeline.
