# Learning Quality 9.4 — отчёт

Дата: 29 декабря 2026. Ветка: `feat/godot-migration`. Бюджет платных сервисов: 0 рублей.

## Реализовано

- Общий компонент `PixelTutorPanel.vue` доступен через «Помощь Пикселя» в всех existing DraftTools/practice lessons.
- Действия: непонимание задания, простое объяснение, правильные элементы, ошибка, разбор кода, пошаговый режим, другой пример, теория, озвучивание/остановка.
- Acorn-анализатор `pixelTutor.js`: синтаксис, переменные, literal values, member expressions, conditions, loops, functions, calls, return, undeclared names, exact/unknown value labeling.
- Три уровня объяснения сохраняются per task under `code-mystery-pixel-v1/<task.key>`; existing draft/success/progress keys unchanged.
- «Повторить теорию» routes to theory and preserves practice position/draft.
- No solution injection, no code edit, no XP award, no hidden test reveal.
- Existing speech-synthesis settings and stop controls remain guarded.

## Визуальный отладчик

Реализован учебный Acorn/snapshot debugger: current line, variables known by static parse, array/object/member labels, conditions/loop/function changes, previous/next snapshot navigation and restart/pause/auto controls.

Не включён экспериментальный QuickJS source-instrumentation tracer: it caused a QuickJS GC lifetime runtime abort in node tests. No claim of actual QuickJS execution snapshots is made. Existing QuickJS validation remains unchanged and isolated for task checks.

## Тесты

- `npm.cmd test`: PASS, 103/103.
- `npm.cmd run build`: PASS.
- Edge real temp profile: PASS for lesson 11 real draft, tutor open/actions, static debugger, theory return, draft preservation, level persistence and no page errors.
- Real Kira feed code: analyzed as loop and member/energy code; no solution emitted by tutor.
- Resolutions tested: 1024×600, 1280×720, 1366×768, 1920×1080: PASS for viewport width/no horizontal overflow and reader frame containment.
- Native page zoom beyond OS scale: NOT TESTED separately; existing Edge probe limitation remains from 9.3.
- Storage unavailable in Edge: NOT TESTED; unit/localStorage guards are present.
- Real QuickJS visual execution snapshots: NOT TESTED/PARTIAL due crash; explicit limitation above.

## Screenshots

- `docs/learning/learning-quality-9.4/pixel-tutor-lesson11-1280x720.png`
- `docs/learning/learning-quality-9.4/pixel-tutor-1024x600.png`
- `docs/learning/learning-quality-9.4/pixel-tutor-1280x720.png`
- `docs/learning/learning-quality-9.4/pixel-tutor-1366x768.png`
- `docs/learning/learning-quality-9.4/pixel-tutor-1920x1080.png`

## Reproducibility

- `scripts/learning/pixel94-edge.cjs`
- Unit: `src/pixelTutor.test.js`
- Analyzer: `src/pixelTutor.js`
- Shared UI: `src/PixelTutorPanel.vue`, `src/DraftTools.vue`

## Remaining limitations

- QuickJS actual visual tracer not shipped because an instrumented tracer crashed at VM runtime dispose. This is a FAIL for that subfeature, not hidden or marked PASS.
- Native 100%/150% browser zoom and storage denied UI need additional Edge mechanisms.
- Electron-like browser zoom and OS accessibility combinations are not claimed PASS without a successful viewport probe.
