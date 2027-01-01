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

## Образовательные задания и проверка кода

- Проверяй понимание программирования и необходимые операции, а не буквальное совпадение с эталонной строкой кода.
- Принимай корректные альтернативные решения и допустимые варианты синтаксиса JavaScript.
- Не требуй конкретных имён переменных, если условие явно не закрепляет это имя; обязательные идентификаторы указывай в задании и объясняй при ошибке.
- Проверяй фактические результаты выполнения и наличие необходимых операций.
- Не допускай обхода задания подстановкой заранее известного результата вместо требуемого вычисления.
- Объясняй ошибки по-русски, наводя на нужный принцип без показа готового решения в подсказках.
- Для валидаторов добавляй позитивные и негативные регрессионные тесты.
- Сохраняй существующий учебный прогресс и ключи localStorage.

## Качество обучения и черновики

- Перед практикой дай подробную теорию и разбор независимого примера. Объясняй новые слова на языке двенадцатилетнего ученика.
- Для каждой задачи назови цель, готовые данные, действия по шагам, обязательные имена и то, что нельзя менять. Покажи наглядный результат до и после или последовательность событий.
- Подключай контекстные подсказки Пикселя по коду и проверке. Отмечай подтверждённые успехи, объясняй причину, принцип, аналогию и следующий шаг. Не выдавай готовые ответы и скрытые проверки.
- Принимай корректные альтернативы. Тестируй как успешные варианты, так и частичные решения.
- Зарегистрируй стабильные идентификаторы урока и задачи в src/tasks.js. Не переиспользуй их и не меняй соответствие при перестановке заданий.
- Подключай общий редактор с автосохранением через src/drafts.js, отдельным последним успешным решением и историей в книге. Восстанавливай точный текст, включая пустой, без запуска. Проверяй ошибки хранения и повторение без награды.
- Проверяй адаптивность редактора, примеров, истории и подсказок на узком экране и доступность с клавиатуры.

## Контрольное приключение 9.5

- Контрольное приключение хранится отдельно от existing course/draft keys and never resets previous lessons or XP.
- The chapter must include no new lesson, no chapter 2 and no newly taught JavaScript construct without a short prerequisite example.
- Challenge rewards are awarded once; retries and hints do not reduce XP or create repeated awards.
- Hints are progressive and cannot contain a complete ready solution or hidden test data.
- Validators accept syntactic alternatives and verify outcomes, not exact strings. Hardcoded results and answers bypassing the required operation must fail.
- Knowledge map statuses are independent, with-pixel, repeat, or not-checked; no rankings or humiliating judgments.
- Returning to theory preserves challenge page, draft, success, attempts and tutor state.
- Reset challenge task/challenge affects only `code-mystery-academy-challenge-v1`; it never calls `localStorage.clear()` or removes existing course keys.

## Интеллектуальный помощник 9.4

- Пиксель реализуется только на Acorn, QuickJS, локальных алгоритмах и существующей озвучке; платные API, внешние LLM и обязательные нейросети запрещены.
- Помощник не выдаёт готовые решения, не раскрывает hidden tests, не пишет в редактор и не начисляет XP.
- Ученический код выполняется только в QuickJS/Worker с memory/stack/time/step limits. Не используй `eval` или `Function` в основном контексте браузера.
- Предыдущий шаг визуального отладчика строится только по сохранённым снимкам. До подтверждённого QuickJS tracer the debugger can be explicitly labeled Acorn/snapshot mode and may not claim actual execution.
- Кнопка «Помощь Пикселя» предоставляется одним переиспользуемым компонентом во всех practice lessons. Она не перекрывает редактор, nav и проверку.
- Уровень и состояние помощника сохраняются отдельно от existing draft/success keys. Existing localStorage keys cannot be renamed or cleared.
- «Повторить теорию» возвращает к теории, но сохраняет страницу задания, draft and successful solution. Закрытие урока останавливает voice.
- Новые tutor changes require positive/negative tests, Edge real-profile temp tests and 1024×600/1280×720/1366×768/1920×1080 screenshots.

## Визуальный и анимационный ремонт Киры 11.3

- Кира и Пиксель реализуются только существующими моделями Godot (`kira_star.glb`, `dragon.glb`) без замены на сторонние модели; 후보ты Kandidaten не подменяют рабочие модели без художественной и технической приёмки.
- Не использовать платные генераторы, подписки и API; бюджет 0 рублей.
- `MaterialHarmonizer` не должен затирать `ARRAY_COLOR` для мешей с кастомным `ShaderMaterial`; читающие `COLOR` шейдеры (глаза Киры) должны сохранять вершинные цвета после гармонизации.
- Kira `kira_fit.gd` должен исправлять только ошибочные привязки рук (правая/левая кисть), не добавлять новые весовые группы без проверки нормализации.
- `kira_gestures.gd` не должен перезаписывать исходные анимационные кривые Walk/Run/Idle синусоидами без реального движения.
- Камера: Кира видна целиком в обычном режиме, SpringArm3D исключает собственный коллайдер игрока, ручное масштабирование сохраняется.
- Пиксель следует за Кирой на расстоянии 1–2 м с ускорением при afastственном удалении; не должен постоянно оставаться у портала.
- Навигационный индикатор (компас) размещается в верхней центральной части и не перекрывает лицо, тело, Пикселя, кнопки UI и подсказки.
- Тесты: `kira_animation_1121_test.gd` (29 костей, 10 клипов, нормализованные веса) и `kira_motion_test.gd` (позы рук, отсутствие А-позы 30 с, направления движения, прыжок, приземление, Pixel) должны проходить.
- Браузерная приёмка: реальный Microsoft Edge, временный профиль, 1280×720/1366×768/1920×1080, скриншоты и видео из запущенной игры (не концепт-арт), отчёт только PASS/FAIL/NOT TESTED.
- Не вызывать `localStorage.clear()`, не удалять реальный прогресс Киры, не добавлять уроки/главу 2, не менять `main`.

## Приёмка учебного окна 9.3

- Для acceptance 9.3 используй реальные Windows Edge только во временном профиле; не открывай и не очищай реальный browser profile пользователя.
- Не вызывай `localStorage.clear()` и не удаляй существующие progress/draft keys. Копируй/восстанавливай only через `courseState.snapshot/restore/reset`.
- Строго используй 0 рублей и не запускай платные генерации/сервисы. Не добавляй уроки или chapter 2 и не меняй `main`.
- В отчётах допускай только PASS, FAIL, NOT TESTED. Не маркируй PASS непроверенную функцию, особенно native browser zoom/storage failure/browser close isolation.
- For every lesson acceptance window verify: `LessonWindow`, Theory/Practice/Reinforcement tabs, TOC, back-to-book, intro replay, sound stop, draft exact restore, task reset/lesson reset/chapter reset, reward sync, 125% OS scale and narrow viewport.
- Re-run only with explicit code action; never execute learner code for them, never reveal completed answers or hidden solution checks.
- Keep the existing draft/editor/last success/history format and stable lesson/task IDs; fixes must have positive and negative regression tests.
- 9.3 acceptance artifacts: `docs/learning/lesson-readiness-matrix.md`, `docs/learning/learning-quality-9.3-report.md`, screenshots under `docs/learning/learning-quality-9.3/`, and reproducible `scripts/learning/acceptance93.cjs`.

# Приёмка учебного окна 9.2

- Для каждого урока обязательны общая рамка LessonWindow, видимые панели, свободная навигация, оглавление и возврат в книгу. Прокручивается только содержание. Проверяй оба режима мира, маленькое окно и увеличение масштаба.
- При повторном открытии и после F5 восстанавливай раздел, страницу, задание, точный черновик и последнее успешное решение. Код ученицы запускается только по её команде. Выбор страницы не даёт XP.
- Оригинальные вступления игры и каждого урока можно воспроизвести без ограничения числа запусков. Проверь возврат из фильма в редактор, остановку звука и сохранность прогресса.
- Проверяй раздельный сброс задания, урока и главы с подтверждением, экспортом и проверкой импорта. По умолчанию сохраняй черновики и успешные решения. Проверь пересчёт наград и синхронизацию обоих движков. Для тестов используй только временный профиль.
