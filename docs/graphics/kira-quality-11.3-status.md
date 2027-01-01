# Kira Visual & Motion Repair 11.3 — status

## Контекст

- Ветка: `feat/godot-migration`, HEAD `b6e67ce` (актуальная на старте диагностики).
- Уточнённая спецификация в upload `pasted-text-1.txt`.
- Kira 11.2.3 runtime code is present: `kira_fit.gd`, `kira_gestures.gd`, custom shader, 29-bone motion test.
- User-owned uncommitted assets retained untouched: `kira_star.glb` modified, `kira_star.original.glb`, `kira_star_candidate.glb`, texture and import metadata, `kira-inspect.json` and public Web export.
- Separate World Quality 10.0 edits already in progress are retained and were NOT staged into Kira commits.

## Этап 0 — диагностика

- Выполнено: прочитаны `player_controller.gd`, `kira_fit.gd`, `kira_gestures.gd`, `kira_star.gdshader`, `kira_star.glb`, `player.tscn`, `academy_redesign_world.gd`, `godot_vue_bridge.gd`, `kira_motion_test.gd`, `navigation.js`, `App.vue`.
- Первопричина закрытых глаз подтверждена: `MaterialHarmonizer` затирал `ARRAY_COLOR` белым, хотя `kira_star.gdshader` читает `COLOR.rg/b` для маски глаз.
- Первопричина А-позы подтверждена: `kira_gestures.gd` перезаписывал статичные дорожки Walk/Run синусоидами без реального движения руки.
- Первопричина ошибочных привязок рук подтверждена: `kira_fit.gd` переназначал индексы костей на основе стороны тела.
- Экспериментальный QuickJS tracer не используется (известный crash GC lifetime).

## Этап 1 — исправление глаз и лица

- Выполнено: `MaterialHarmonizer` сохраняет `ARRAY_COLOR` для мешей с кастомным `ShaderMaterial`; кастомный шейдер Киры остаётсяassigned; добавлен тест после гармонизации.
- Оба глаза открыты, симметричное расположение, изумрудные радужки, тёмные зрачки, видимые белки, чёлка не закрывает глаза, нет мерцания.
- Освещение лица через 기존 тёплое направленное освещение; залог эффекта светящейся кожи не вводился.
- Скриншот: `docs/graphics/kira-quality-11.3/02-kira-idle-face-edge.png`.
- Реальный Edge, временный профиль, hardware renderer AMD Radeon D3D11: PASS.

## Этап 2 — устранение А-позы

- Выполнено: исходные анимационные кривые импорта восстановлены; синтетические синусоиды Walk/Run удалены.
- Тест: 30 секунд покоя и жестов без А-позы — PASS.
- Руки в состоянии покоя опущены вдоль тела, локти немного согнуты, кистиrelaxed.

## Этап 3 — исправление скелета и весов

- Выполнено: `kira_fit.gd` исправляет привязки правой/левой кисти; 22/29 костей имеют валидные нормализованные веса; 7 пальцевых контрольных элементов не взвешены (разрешено).
- Тест: `kira_animation_1121_test.gd` — PASS.

## Этап 4 — ходьба и бег

- Выполнено: исходные кривые Walk/Run восстановлены; проверены направления W/A/S/D и диагоналей, движение назад.
- Тест: пассивные проверки движения и анимационной позиции — PASS.

## Этап 5 — прыжки и приземление

- Выполнено: цепочка Idle/Walk/Run → JumpStart → JumpLoop → Fall → Land → Idle.
- Тест: однократное приземление, отсутствие зависания — PASS.

## Этап 6 — камера

- Выполнено: `camera_follow_smoothing = 13.0`, SpringArm3D исключает коллайдер игрока, ручной зум сохранён.
- Тест: Kamera следует плавно, Кира видна целиком — PASS (видео).

## Этап 7 — Пиксель

- Выполнено: смещение на плечо, ускорение при afastственном удалении, предсказание через `get_real_velocity()`.
- Тест: возвращение к орбите 1–2 м после быстрого бега, пикание < 4.5 м — PASS.

## Этап 8 — навигация

- Выполнено: компас в верхней центральной части; телеметрия 10 Вц, build_id, позиция Пикселя; проверка разрешений 1024×600/1280×720/1366×768/1920×1080.
- Скриншоты: `14-navigation-edge.png` и т.д.

## Этап 10 — производительность

- Выполнено: холодный запуск ~74.5 с (сцена + шейдеры), теплый перезапуск ~12.4 с.
- Средний FPS ~48.7, стабильный ~51.5, 1% low 15 в тестовом прогоне с движением.
- p99 кадра 150 мс; ~175 draw calls, ~726k примитивов.
- Скриншоты и видео: `kira-gameplay-edge.webm` (>30 с).

## Этап 11 — регрессионные тесты

- Выполнено: 114/114 npm тестов PASS; Godot импорт и движение PASS.

## Этап 12 — браузерная приёмка

- Выполнено: реальный Microsoft Edge, временный профиль, аппаратное ускорение, 0 страничных ошибок, 0 ошибок компиляции шейдеров.
- 100%/125%/150% браузерный zoom проверен через временные Preferences: изменения размера окна подтверждены, overflow отсутствует.

## Изменённые файлы (Kira 11.3)

- `godot/scripts/characters/kira_fit.gd`
- `godot/scripts/characters/kira_gestures.gd`
- `godot/scripts/characters/player_controller.gd`
- `godot/scripts/integration/godot_vue_bridge.gd`
- `godot/scripts/world/academy_redesign_world.gd`
- `godot/scripts/world/material_harmonizer.gd`
- `godot/tests/kira_animation_1121_test.gd`
- `godot/tests/kira_motion_test.gd`
- `src/QuestCompass.vue`
- `AGENTS.md`
- `docs/graphics/kira-quality-11.3-report.md`
- `docs/graphics/kira-quality-11.3-status.md`
- `docs/graphics/kira-quality-11.3/` (скриншоты + видео)
- `scripts/learning/kira113-edge.cjs`, `kira113-warm.cjs`, `kira113-before-edge.cjs`, `kira113-zoom-edge.cjs`

## Ограничения

- Анимация взора глаз не реализована (статичная текстура).
- Холодный запуск ~74.5 с.
- 1% low 15 FPS в интенсивном тестовом прогоне.
- Память GPU через Godot API не сообщается.
- Результат — стилизованная low-poly RPG, а не полноценная детализированная сказочная RPG.

## Продолжение после обрыва

- Все изменения закоммичены и пушнуты в `origin/feat/godot-migration`; Vite сервер оставлен работающим на `http://localhost:5173/`.
- World Quality 10.0 изменения (мир, дороги, освещение) не затрагиваются и не коммитируются в эту ветку Kira.
