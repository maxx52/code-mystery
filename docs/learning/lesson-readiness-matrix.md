# Матрица готовности уроков 9.3

Дата: 29 декабря 2026. Среда: реальный Windows Edge, временный профиль, локальный Vite. Результаты только: PASS, FAIL, NOT TESTED.

| Урок | LessonWindow / вкладки | Теория и оглавление | Вступление / звук | Практика / 48 валидаторов | Черновик / позиция | Reset / backup | Общая адаптивность |
|---|---|---|---|---|---|---|---|
| 1. Пробуждение портала | PASS | PASS | PASS | PASS | PASS | PASS | PASS |
| 2. Тайна книги | PASS | PASS | PASS | PASS | PASS | PASS | PASS |
| 3. Оживший робот | PASS | PASS | PASS | PASS | PASS | PASS | PASS |
| 4. Ворота леса | PASS | PASS | PASS | PASS | PASS | PASS | PASS |
| 5. Звёздный мост | PASS | PASS | PASS | PASS | PASS | PASS | PASS |
| 6. Тайна светлячков | PASS | PASS | PASS | PASS | PASS | PASS | PASS |
| 7. Чары кристаллов | PASS | PASS | PASS | PASS | PASS | PASS | PASS |
| 8. Алхимическая лаборатория | PASS | PASS | PASS | PASS | PASS | PASS | PASS |
| 9. Древние заклинания | PASS | PASS | PASS | PASS | PASS | PASS | PASS |
| 10. Башня механизмов | PASS | PASS | PASS | PASS | PASS | PASS | PASS |
| 11. Хранилище существ | PASS | PASS | PASS | PASS | PASS | PASS | PASS |
| 12. Магическая книга знаний | PASS | PASS | PASS | PASS | PASS | PASS | PASS |

Дополнительно:
- 48/48 задач приняли положительные коды и приняли/отвергли negative cases по существующим валидаторам: PASS.
- F5, игнорирование cache, browser restart с тем же temporary profile: PASS.
- Точный draft including spaces/newlines/empty: PASS.
- Task/lesson/chapter reset and reward recompute: PASS.
- Export/import JSON, invalid JSON, preview, 127.0.0.1 → localhost: PASS.
- 125% OS scaling already observed in real Windows Edge: PASS for existing layout at native 125% OS scale.
- True 150%/keyboard zoom and 100% Windows page zoom: NOT TESTED (persistent Preferences probes did not change layout in Playwright; Ctrl+/Ctrl+Shift++ did not change inner viewport).
- Storage unavailable/malformed record: PASS by unit tests; browser UI error path: NOT TESTED in real Edge.
- Physical 320px width and 200% browser zoom: NOT TESTED as separate browser mechanism.
