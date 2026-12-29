# Learning Quality 9.3 — отчёт приёмки

Дата: 29 декабря 2026. Ветка: `feat/godot-migration`. Бюджет платных сервисов: 0 рублей.

## Среда

- Microsoft Edge 159/Windows, temporary persistent profile.
- Vite: `http://127.0.0.1:5173/` and `http://localhost:5173/`.
- Godot WebGL ready in Edge; software/headless args were used for the reproducible run.
- Real Edge run: `877` PASS assertions, `0` page/JS errors; resource 404 warnings filtered from console noise.
- Unit suite: `93/93` PASS.
- Build: PASS.

## Результаты

| Область | Результат | Evidence |
|---|---|---|
| Все 12 LessonWindow и 72+ theory pages | PASS | `acceptance93-summary.json`, 12 screenshots and review shots |
| 48 tasks / positive and negative validation | PASS | 48 task completion loop and separate feeding diagnostic |
| Intro replay / no repeat XP | PASS | Book/settings replay checks, array WAV stop check |
| Audio stop and intro return | PASS | Reproducible Edge run logs and LessonMovie unit/source fixes |
| F5, hard reload, browser restart | PASS | Same temporary profile, exact draft/position checks |
| Exact drafts and successful solution restore | PASS | Draft text/empty/restore assertions |
| Reset task/lesson/chapter | PASS | Reward recomputation and record checks |
| Export / import / preview / invalid JSON | PASS | Backup downloaded in temp, imported on 127.0.0.1 and localhost |
| Separate 127.0.0.1 vs localhost origin | PASS | Empty origin check and cross-origin import check |
| Godot position/camera isolation | PASS | Real Edge Godot ready, player/camera messages and blocked movement in dialog |
| 125% native OS scaling | PASS | Current Windows Edge outer 1281×801/inner 1258×662/dpr 1.25 |
| 150% browser zoom / 100% browser zoom / 320px physical viewport | NOT TESTED | Automated page zoom keys and Preferences did not alter layout viewport; true browser zoom needs a method outside Playwright |
| Storage unavailable/malformed record | PASS unit / NOT TESTED real Edge UI | `drafts.js`/`courseState.js` tests pass; browser UI error injection was not run |

## Concretely fixed in code

- `src/FirstSteps.vue`: quiz `q` and `choice` reset when revisiting a primer page.
- `src/LoopPractice.vue`, `src/WhilePractice.vue`: `count` prop changes reset local stage state, so task selector cannot show stale UI.
- `src/DraftTools.vue`: guarded `SpeechSynthesisUtterance` and `speechSynthesis` use.
- `src/LessonWindow.vue`: rehearsals route successful completion to the shared `advance`/XP sync path.

## Screenshots

- `docs/learning/learning-quality-9.3/01-first-run-intro.png`
- `docs/learning/learning-quality-9.3/02-game-ready.png`
- `docs/learning/learning-quality-9.3/03-book-start.png`
- `docs/learning/learning-quality-9.3/04-feedback-and-hints.png`
- `docs/learning/learning-quality-9.3/05-sanctuary-after-success.png`
- `docs/learning/learning-quality-9.3/06-book-all-complete.png`
- `docs/learning/learning-quality-9.3/07-feed-threshold-diagnostic.png`
- `docs/learning/learning-quality-9.3/08-reset-backup-dialog.png`
- `docs/learning/learning-quality-9.3/09-lesson-reset-confirm.png`
- `docs/learning/learning-quality-9.3/10-chapter-after-reset.png`
- `docs/learning/learning-quality-9.3/11-backup-import-preview.png`
- `docs/learning/learning-quality-9.3/12-backup-imported-localhost.png`
- `docs/learning/learning-quality-9.3/13-import-position-restored.png`
- Review screenshots `review-lesson-05.png` through `review-lesson-12.png`.

## Reproducibility

- `scripts/learning/acceptance93.cjs`
- `scripts/learning/tasks-cache.cjs`
- Run with `NODE_PATH=C:\Users\gospe\AppData\Local\Temp\opencode\pw\node_modules` and `node scripts/learning/acceptance93.cjs`.

## Limitations

Native browser zoom and storage-failure browser UI remain NOT TESTED rather than inferred PASS. No real learner profile or real progress was modified; every Edge run used a fresh temporary profile. No paid services or credits were used.
