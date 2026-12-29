export const CHALLENGE_KEY='code-mystery-academy-challenge-v1'
export const CHALLENGE_XP=300

export const knowledgeTopics=[
 {id:'variables',title:'Переменные и типы',lesson:'portal',lessonName:'Пробуждение портала'},
 {id:'arithmetic',title:'Арифметические операции',lesson:'robot',lessonName:'Оживший робот'},
 {id:'strings',title:'Строки',lesson:'library',lessonName:'Тайна книги'},
 {id:'logic',title:'Логические выражения',lesson:'forest',lessonName:'Ворота леса'},
 {id:'conditions',title:'Условия',lesson:'forest',lessonName:'Ворота леса'},
 {id:'loops',title:'Циклы',lesson:'loops',lessonName:'Звёздный мост'},
 {id:'arrays',title:'Массивы',lesson:'arrays',lessonName:'Тайна зачарованных кристаллов'},
 {id:'objects',title:'Объекты',lesson:'alchemy',lessonName:'Тайна алхимической лаборатории'},
 {id:'functions',title:'Функции',lesson:'functions',lessonName:'Тайна древних заклинаний'},
 {id:'parameters',title:'Параметры и return',lesson:'function-parameters',lessonName:'Башня магических механизмов'},
 {id:'objects-array',title:'Массивы объектов',lesson:'creature-sanctuary',lessonName:'Хранилище волшебных существ'},
 {id:'array-methods',title:'Комбинирование данных массива',lesson:'magic-library',lessonName:'Магическая книга знаний'}
]

export const challengeStages=[
 {
  id:'awakening',title:'Хранитель числа',topic:'variables',level:'Начальный',story:'Пламя кристалла меркнет. Пиксель слышит в памяти оставшееся число энергии.',
  given:'В памяти уже есть пустое имя для запаса.', memory:'const savedEnergy = 12;',
  action:'Создай переменную с любым понятным именем и положи в неё число 12.', expected:'В результате переменная хранит число 12, а не текст "12".', forbidden:'Не меняй исходный пример savedEnergy и не меняй число в задании.',
  example:'let apples = 5; В переменной apples хранится число 5 без кавычек.', hints:['Начни с const или let.','Слева имени, справа число 12.','Проверь, что значение 12 записано как число и не в кавычках.']
 },
 {
  id:'calculation',title:'Хранитель счета',topic:'arithmetic',level:'Начальный',story:'Механическая лестница должна подняться ровно на 9 ступеней.',
  given:'В памяти есть записи steps и bonus.', memory:'const steps = 6; const bonus = 3;',
  action:'Вычисли сумму этих данных и сохрани результат в переменной total.', expected:'total равно 9.', forbidden:'Не изменяй начальные значения steps и bonus.',
  example:'const first = 2; const second = 4; const result = first + second;', hints:['Используй уже известные имена steps и bonus.','Сумма записывается знаком +.','Проверь знак суммы и место сохранения результата.']
 },
 {
  id:'message',title:'Хранитель слова',topic:'strings',level:'Основной',story:'Старая печать откликается только на слово света.',
  given:'В памяти нет нужного заклинания.', memory:'const sealName = "Лампа";', action:'Создай переменную spell со строкой «свет» маленькими буквами.', expected:'spell содержит текст "свет".', forbidden:'Не изменяй sealName.', example:'const greeting = "Привет";', hints:['Текст пишется в кавычках.','Разрешены одинарные и двойные кавычки.','Проверь маленькую букву и строковые кавычки.']
 },
 {
  id:'logic',title:'Хранитель пропуска',topic:'logic',level:'Основной',story:'Пиксель показывает пропуск: дверь открыта или закрыта.',
  given:'В памяти есть логическое состояние doorOpen.', memory:'const doorOpen = false;', action:'Проверь с помощью логического выражения, что doorOpen ложный.', expected:'Логическое выражение должно давать true для закрытой двери.', forbidden:'Не меняй doorOpen.', example:'const closed = !doorOpen; Так closed становится true, если doorOpen — false.', hints:['false означает «нет».','Для проверки используйте ! или сравнение.','Сопоставь логическое да/нет с закрытой дверью.']
 },
 {
  id:'gate',title:'Хранитель двери',topic:'conditions',level:'Основной',story:'Ворота пропускают только при наличии ключа.',
  given:'В памяти есть hasKey и готовая команда openGate.', memory:'const hasKey = true; function openGate() { return 1 }', action:'Вызови openGate только внутри условия hasKey.', expected:'При true команда вызывается один раз, при false не вызывается ни разу.', forbidden:'Не переименовывай hasKey и openGate.', example:'if (ready) { ring(); }', hints:['if проверяет условие.','Вставь вызов внутрь фигурных скобок.','Вызов действия должен находиться в ветке условия.']
 },
 {
  id:'bridge',title:'Хранитель повтора',topic:'loops',level:'Основной',story:'Через пропасть нужно зажечь ровно 4 огня.',
  given:'В памяти есть готовая команда lightLamp.', memory:'function lightLamp() { return 1 }', action:'Напиши цикл, который вызывает lightLamp ровно 4 раза.', expected:'lightLamp вызывается 4 раза при проверке.', forbidden:'Не меняй имя готовой команды lightLamp.', example:'for (let n = 0; n < 3; n++) { ring(); } команда ring вызовется 3 раза.', hints:['Проверка должна остановить цикл после четырёх вызовов.','Можно начинать счётчик с нуля.','Проверь начало счётчика, границу остановки и шаг.']
 },
 {
  id:'crystals',title:'Хранитель кристаллов',topic:'arrays',level:'Основной',story:'Три кристалла разложены слева направо.',
  given:'В памяти уже есть массив crystals.', memory:'const crystals = ["розовый", "золотой", "зелёный"];', action:'Объяви переменную first и сохрани в ней первый элемент массива.', expected:'first равно "розовый".', forbidden:'Не меняй массив crystals.', example:'const cards = ["A", "B"]; const first = cards[0];', hints:['Места в массиве считаются с нуля.','Первый элемент имеет индекс 0.','Проверь место первого элемента через индекс 0.']
 },
 {
  id:'potion',title:'Хранитель котла',topic:'objects',level:'Основной',story:'Карточка котла хранит имя и силу зелья.',
  given:'В памяти есть объект potion.', memory:'const potion = { name: "Луна", power: 3 };', action:'Прочитай поле power и увеличь его на 2.', expected:'potion.power становится 5.', forbidden:'Не меняй name и не заменяй объект другим объектом.', example:'card.score = card.score + 1;', hints:['Поле power читается через potion.power.','Прибавь к прежнему значению.','Запиши новое число в прежнее поле power.']
 },
 {
  id:'spell',title:'Хранитель заклинания',topic:'functions',level:'Основной',story:'Нужна короткая функция для запуска одной искры.',
  given:'В памяти нет готовой функции. Готовая команда spark должна запускаться один раз.', memory:'function spark() { return 1 }', action:'Объяви функцию flash и вызови внутри неё spark один раз.', expected:'При вызове flash команда spark вызывается один раз.', forbidden:'Не переименовывай spark.', example:'function two(){ ring(); } two();', hints:['Объявление и вызов — разные шаги.','Назови свою функцию flash.','Проверь объявление своей функции и вызов готовой команды внутри неё.']
 },
 {
  id:'tower',title:'Хранитель механизма',topic:'parameters',level:'Дополнительное испытание',story:'Башенный механизм должен удвоить переданное число.',
  given:'Механизм принимает число в параметр и должен отдать результат.', memory:'', action:'Объяви функцию double и сделай так, чтобы double(4) возвращало 8.', expected:'При входе 4 функция возвращает 8; при другом числе работает пропорционально.', forbidden:'Не подставляй только константу 8.', example:'function twice(n) { return n * 2; } twice(3) вернёт 6.', hints:['Параметр получает входное число.','Для выхода нужен return.','Проверь параметр и оператор, который возвращает удвоение.']
 },
 {
  id:'sanctuary',title:'Хранитель существ',topic:'objects-array',level:'Дополнительное испытание',story:'Нужно изменить энергию только первого существа в массиве.',
  given:'В памяти есть массив pets с карточками.', memory:'const pets = [{name:"Пух",energy:4},{name:"Мая",energy:7}];', action:'Прибавь 3 к energy только у первого существа.', expected:'Первое существо получает 7, второе остаётся 7.', forbidden:'Не изменяй имя и не меняй второе существо.', example:'pets[0].energy = pets[0].energy + 1;', hints:['Первое место имеет индекс 0.','Нужно поле pets[0].energy.','Проверь индекс 0 и прежнее поле energy той карточки.']
 },
 {
  id:'library',title:'Хранитель знаний',topic:'array-methods',level:'Дополнительное испытание',story:'Нужно выбрать названия всех книг выше уровня знаний 5.',
  given:'В памяти есть массив cards с name и points.', memory:'const cards = [{name:"Луна",points:8},{name:"Мост",points:3},{name:"Сад",points:6}];', action:'Составь программу, которая формирует массив names с названиями подходящих книг.', expected:'names содержит ["Луна", "Сад"] в прежнем порядке.', forbidden:'Не меняй исходный массив cards.', example:'items.filter(x => x.points > 5).map(x => x.name)', hints:['Сначала отбирай подходящие карточки.','Затем заменяй карточку названием.','Используй filter и map.']
 }
]
