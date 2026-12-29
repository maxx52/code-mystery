# Learning Quality 9.5 — отчёт

Дата: 29 декабря 2026. Ветка: `feat/godot-migration`. Контрольный коммит 9.4: `6c05bd0`.

## Реализовано

- В Книгу приключений добавлена точка «Испытание хранителей Академии» без обязательного завершения уроков.
- Добавлено 12 контрольных испытаний по фактическим темам первой главы.
- Начальный/основной/дополнительный уровни начинаются с простых переменных и завершаются параметрами, массивами объектов и методами массива.
- Отдельный state/one XP: `code-mystery-academy-challenge-v1`, 300 XP однократно.
- Состояние: intro/practice/theory/map/complete, page, task index, drafts, success, attempts, hints, knowledge statuses.
- Сброс отдельного задания and полного приключения affects only challenge key.
- Existing lessons/progress/XP keys are not cleared or rewritten.
- Shared Pixel Tutor 9.4 integration, three hint levels, theory return and draft preservation.
- Knowledge map: independent, with-pixel, repeat, not-checked.

## Проверки

- Unit suite: 113/113 PASS.
- Production build: PASS.
- Edge temporary profile: PASS for opening from book, intro/start, wrong/correct code, helper/no solution mutation, second task, reload, task reset, full reset and 4 viewport sizes.
- Edge sizes: 1024×600, 1280×720, 1366×768, 1920×1080, no horizontal overflow.
- Kira's real feed code is not used as challenge answer and is covered as a separate existing lesson check.
- Native page zoom 100%/125%/150% and storage-denied Edge UI: NOT TESTED with a reliable mechanism; the CSS and temporary viewport probes are PASS only where genuinely tested.

## Ограничения

- Acorn/QuickJS challenge validators do not claim to execute arbitrary browser APIs or full JavaScript. Browser APIs are still outside guest VM; only supported lesson constructs are accepted.
- QuickJS visual tracer is not included; inherited debugger remains Acorn/snapshot mode per 9.4.
- A 150%/100% browser-page zoom probe is not claimed PASS without a verified Edge zoom mechanism.
- LocalStorage denied UI was not injected in Edge in this run; storage guards are unit-tested only.

## Файлы

- `src/academyChallenge.js`
- `src/academyChallengeCheck.js`
- `src/academyChallengeState.js`
- `src/AcademyChallenge.vue`
- `src/academyChallenge.test.js`
- `docs/learning/academy-challenge-matrix.md`
- `scripts/learning/pixel95-edge.cjs`
- `docs/learning/learning-quality-9.5-status.md`
