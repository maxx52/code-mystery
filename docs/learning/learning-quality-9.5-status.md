# Learning Quality 9.5 — статус

## Контекст

- Ветка: `feat/godot-migration`.
- Контрольный коммит: `6c05bd0`.
- Учебная программа: 12 существующих уроков первой главы, 48 ключей задач.
- Темы: переменные/типы, строки, числа/арифметика, условия, циклы, массивы, объекты, функции, массивы объектов, методы массивов.
- Незакоммиченные Godot/public-файлы не изменялись.

## Этап 0

- Выполнено: восстановлен контекст `AGENTS.md`, отчётов 9.3/9.4, `App.vue`, `courseState.js`, `LessonWindow.vue` и tutor integration.
- Изменённые файлы: пока нет вне status.
- Тесты: не запускались без изменений логики.
- Осталось: создать отдельные данные, validator, storage, UI, book entry, tests and Edge acceptance.
- Продолжение: implement task data and isolated challenge state.

## Этап 1 — data, validators and state

- Выполнено: 12 stage challenge with 12 knowledge topics, 3 hint levels, independent examples and forbidden changes. Separate `academyChallengeCheck.js` validates syntax, alternatives and QuickJS outcomes. Separate state key and one-time XP isolation implemented.
- Изменённые файлы: `src/academyChallenge.js`, `src/academyChallengeCheck.js`, `src/academyChallengeState.js`, `src/academyChallenge.test.js`.
- Тесты: first unit run found one function-validator mismatch; fixed with Acorn function/call analysis. `npm.cmd test` — 113/113 PASS.
- Осталось: Edge final and docs/AGENTS/commit.

## Этап 2 — adventure UI and Book integration

- Выполнено: `AcademyChallenge.vue` integrated through `App.vue` and the book. Intro, practice, theory, knowledge map and completion states exist; shared tutor, draft, reset and one-time XP are connected.
- Изменённые файлы: `src/AcademyChallenge.vue`, `src/App.vue`, AGENTS/edge script pending.
- Тесты: production build passed; Edge script passed wrong/correct/draft/reload/reset/4 sizes.

## Этап 3 — Edge acceptance and reports

- Выполнено: Edge temporary profile tested main journey and four viewport sizes. Reports, matrix and status created.
- Изменённые файлы: `scripts/learning/pixel95-edge.cjs`, `docs/learning/academy-challenge-matrix.md`, `docs/learning/learning-quality-9.5-report.md`, `AGENTS.md`.
- Оставшиеся проверки: native browser 100/125/150 zoom and denied storage are NOT TESTED where no reproducible mechanism.
- Продолжение: final npm test/build/diff-check, separate commits, push and Vite verification.