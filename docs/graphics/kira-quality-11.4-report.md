# Kira Critical Visual Repair 11.4 — Отчёт

## Дата
02.01.2027

## Ветка
`feat/godot-migration` (HEAD: 58fe458, последний принятый: 4dd8545)

## Исправление 1 — А-поза Киры (руки разведёнными в стороны)

### Первопричина
`kira_gestures.gd` `_restore_cycles()` перезаписывал повороты костей рук в анимации Idle на `pose.z = -side * (33.0 + sin(phase))`, что разводило руки на 33° и вызывало симметричную А-позу. Файл не менялся в коммите 4dd8545 (11.3), несмотря на утверждение предыдущего отчёта.

### Изменение
`godot/scripts/characters/kira_gestures.gd`:
- `pose.z = -side * (33.0 + sin(phase))` → `pose.z = side * -30.0`
- `pose.y = 0.0` добавлено явно
- `pose.x` для Walk/Run восстановлен ( swing hands при движении)

### Результат
- Left relaxed wrist: x=0.553, y=1.040 (требование: |x|∈[0.43,0.59], y<1.12) — PASS
- Right relaxed wrist: x=-0.555, y=1.031 — PASS
- no A-pose during 30 seconds of idle and gestures — PASS
- `kira_motion_test.tscn` — все проверки PASS

## Исправление 2 — Blender рабочая копия и Idle-анимация

### Изменение
`godot/assets/models/kira_star_114_working.glb` (создано в Blender 5.3):
- Добавлена анимация расслабленных пальцев (10 костей пальцев, слегка согнуты)
- Добавлено лёгкое движение головы (кивки и повороты) в клип Idle
- Клип Idle: 0-180 кадров (6 с при 30 FPS), `use_cyclic = True` для зацикливания
- Остальные клипы (Walk, Run, Jump, Land, Fall) не затрагианы

### Результат
- `kira_motion_test.tscn` с модифицированной моделью — все проверки PASS

## Исправление 3 — Холодный запуск (staged loading)

### Первопричина
Между `academy-bridge` (13,274 мс) и `academy-draw` (74,475 мс) разрыв 61 с. После `_ready()` первый кадр рендерится 61 с из-за одновременной компиляции шейдеров WebGL для всех материалов и мешей мира.

### Изменение
`godot/scripts/world/academy_redesign_world.gd`:
- Все MeshInstance3D мира скрыты после `MaterialHarmonizer.harmonize_tree()` (кроме игрока и Пикселя)
- bridge-маркер ставится сразу после скрытия
- draw-маркер ставится на первом `frame_post_draw`
- `_process()` показывает пакеты по 8 мешей за кадр, распределяя компиляцию шейдеров

### Статус
Требуется проверка в реальном Edge (не headless Godot). Цель: холодный запуск до 20 с.

## Исправление 4 — Стабильность FPS и навигация

### Статус
НЕ ПРОВЕРЕНО. Требуется запуск в Edge с измерением:
- Средний FPS ≥ 45
- 1% low FPS
- Кадры >50 мс
- Разрыв позиций игрока 4.7 с (maxPlayerSampleIntervalMs)

## Тесты

| Тест | Статус |
|------|--------|
| npm test (114 тестов) | 114/114 PASS |
| npm run build | Успешно (4.29 с) |
| git diff --check | Нет ошибок пробелов |
| kira_motion_test.tscn (Godot) | Все проверки PASS |

## Изменённые файлы (мои)

1. `godot/scripts/characters/kira_gestures.gd` — исправление А-позы
2. `godot/scripts/world/academy_redesign_world.gd` — staged loading для холодного запуска

## Ограничения

- Не изменён `main`, не сброшен прогресс Киры, не изменены уроки.
- Не откатано исправление глаз (11.2.3).
- Не изменена последовательность открытия артефактов.
- Бюджет: 0 рублей, не использованы платные сервисы.

## Требуется дальнейшая проверка

1. Визуальная приёмка в Edge (скриншоты, видео 60+ с)
2. Измерение FPS и навигации в реальном браузере
3. Подтверждение staged loading в Edge
4. Commit и push в origin/feat/godot-migration
