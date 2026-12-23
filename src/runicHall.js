import { parse } from 'acorn'
import { simple as walk } from 'acorn-walk'
import { validateProgram } from './learningRuntime.js'

export const runicMovie = [
  ['📖','Шёпот на лестнице','Кира, слышишь шелест? Подойди поближе. Над алтарём парит древний гримуар. Пять рун держат его страницы открытыми. Смотри, они мерцают!', '',0],
  ['🌘','Свет исчезает','Ой! Одна за другой гаснут все пять рун. Книга закрылась. На обложке осталась подсказка. Для каждого знака повтори один и тот же обряд.', '',20],
  ['🐉','Пиксель пробует снова','Я попробую! Взмахнуть крыльями, коснуться звезды, спеть ноту. И снова взмахнуть, коснуться, спеть. Уф, на третьей руне я уже забыл, что дальше!', 'wave(); touchStar(); sing();\nwave(); touchStar(); sing();',40],
  ['✍️','Одна инструкция','Если я перепишу обряд пять раз, ошибку придётся искать в пяти местах. Лучше запишу команды один раз и дам рецепту имя. Так работает функция.', 'function greetStar() {\n  wave(); touchStar(); sing();\n}',60],
  ['✨','Кнопка запуска','Слово фанкшн объявляет функцию. Пока рецепт лежит на бумаге, ничего не происходит. Вызов похож на нажатие кнопки. Теперь команды выполнятся сверху вниз.', 'greetStar();',80],
  ['🗝️','Твой ход','Ещё один вызов повторит весь обряд. После него программа продолжится со следующей строки. Кира, испытай волшебную кнопку на кристаллах, а потом верни свет пяти рунам!', 'greetStar();\ngreetStar();\nrest();',100]
]

export const runicSceneMs = [14000, 13200, 14800, 13000, 14700, 14600]

export const runicColors = ['#ffd36b', '#7ef0ff', '#ff9be6', '#9dff9a', '#c9a2ff']

export const runicStages = [
  {
    id: 'declare',
    title: 'Первое заклинание',
    goal: 'Объяви функцию lightRune, внутри которой вызывается glow. Пока только объяви: вызывать её сама не нужно.',
    given: 'Доступное действие glow — дать одну вспышку.',
    task: 'Создай функцию с именем lightRune. Внутри неё вызови готовую команду glow один раз. Объявление не должно запускать свечение само по себе.',
    hints: [
      'Начни со слова function, затем напиши имя lightRune. После имени поставь круглые скобки: они показывают, что это функция.',
      'Тело функции записывают в фигурных скобках. Внутри тела нужна одна команда: glow() с круглыми скобками.',
      'Проверь пары скобок: после имени идут круглые, а тело — внутри фигурных. Внутри тела должен быть ровно один вызов glow().'
    ]
  },
  {
    id: 'wake',
    title: 'Пробуждение руны',
    goal: 'Функция уже объявлена. Напиши её вызов, чтобы руна загорелась.',
    given: 'function wakeRune() {\n  glow();\n}',
    task: 'Функция wakeRune дана выше. Напиши вызов этой функции. Объявление уже существует, поэтому заново его писать не нужно.',
    hints: [
      'Вызов — это имя функции и круглые скобки после него.',
      'Сравни имя на кнопке с нажатием на неё. Какой знак запуска ты видела в ролике?',
      'Посмотри на последнюю строку примера с кристаллом. Сверь регистр имени с исходными данными.'
    ]
  },
  {
    id: 'sequence',
    title: 'Сложное заклинание',
    goal: 'Только объяви функцию. Проверяющий сам запустит её и проследит за порядком трёх действий.',
    given: 'openBook — открыть книгу, lightCandle — зажечь свечу, ringBell — позвонить.',
    task: 'Создай функцию castSpell. Внутри неё сначала открой книгу командой openBook, затем зажги свечу командой lightCandle и позвони в колокольчик командой ringBell.',
    hints: [
      'Сначала объяви функцию castSpell и открой фигурные скобки тела.',
      'Внутри тела нужны три строки-вызова: книга, свеча, колокольчик. Каждое действие — имя и круглые скобки, порядок строк важен.',
      'Проверь последовательность: сначала книга, потом свеча, потом колокольчик. Все три вызова должны быть внутри одной функции.'
    ]
  },
  {
    id: 'repeat',
    title: 'Повторение магии',
    goal: 'Вызови одну и ту же функцию три раза — напрямую или с помощью цикла.',
    given: 'function spark() {\n  glow();\n}',
    task: 'Функция spark дана выше. Вызови её ровно три раза. Можно написать три вызова подряд или использовать изученный цикл — выбери удобный способ.',
    hints: [
      'Считай срабатывания функции, как щелчки выключателя. Тебе нужно, чтобы тело функции выполнилось трижды.',
      'Можно повторить одно и то же действие несколько раз. Другой путь — цикл, который повторяет вызов три раза.',
      'Если используешь цикл, проверь его границы: счётчик должен дать ровно три выполнения, не два и не четыре.'
    ]
  },
  {
    id: 'restore',
    title: 'Великое заклинание',
    goal: 'Создай несколько маленьких функций и собери их в общую.',
    given: 'Готовые действия — openBook, glow и chime. Остальные части обряда напиши сама.',
    task: 'Создай функции openGrimoire (вызывает openBook()), lightRunes (вызывает glow()) и readSpell (вызывает chime()). Затем создай restoreHall, которая по порядку вызывает openGrimoire(), lightRunes() и readSpell(). Вызови restoreHall один раз.',
    hints: [
      'Сначала объяви три маленькие функции. В каждой одно действие: openBook(), glow() или chime().',
      'Затем объяви restoreHall и внутри неё по порядку вызови три маленькие функции — каждую по имени с круглыми скобками. Не повторяй их тела.',
      'В конце запусти только общий обряд — общая функция запустит маленькие. Проверь, что каждая маленькая функция вызвана внутри restoreHall, а не сразу.'
    ]
  }
]

export const runicRecap = [
  'Функция — это сохранённый рецепт действий. Ей дают имя и описывают тело в фигурных скобках.',
  'Объявление начинается со слова function: function имя() { действия }. Оно только создаёт функцию и не выполняет тело.',
  'Вызов — это имя функции и круглые скобки: имя(). Именно вызов запускает действия по порядку.',
  'Одну функцию можно вызывать много раз, и она избавляет от копирования одинаковых строк.',
  'Функция может вызывать другую функцию: так большая задача собирается из маленьких понятных шагов.'
]

export const runicQuiz = [
  {
    question: 'Что происходит сразу после объявления функции?',
    options: ['Тело функции выполняется один раз', 'Создаётся функция, но тело не выполняется', 'Функция вызывается пять раз', 'Из программы удаляются все команды'],
    answer: 1,
    explanation: 'Объявление описывает рецепт. Пока нет вызова, тело не выполняется.'
  },
  {
    question: 'Чем вызов отличается от объявления?',
    options: ['Вызов пишут словом function', 'Вызов — это имя функции и круглые скобки', 'Вызов записывают только в фигурных скобках', 'Между ними нет разницы'],
    answer: 1,
    explanation: 'Имя с круглыми скобками запускает функцию. Слово function нужно только при объявлении.'
  },
  {
    question: 'Зачем программисты объединяют действия в функцию?',
    options: ['Чтобы не повторять одинаковый код', 'Чтобы игра работала без компьютера', 'Чтобы удалить все циклы', 'Чтобы текст стал цветным'],
    answer: 0,
    explanation: 'Функция хранит повторяющиеся действия один раз, а вызывать её можно сколько угодно.'
  },
  {
    question: 'Где находится тело функции?',
    options: ['В круглых скобках после имени', 'В фигурных скобках после имени и скобок', 'После точки с запятой', 'В кавычках перед словом function'],
    answer: 1,
    explanation: 'Круглые скобки идут после имени, а действия тела записывают в фигурных скобках.'
  }
]

// Only observe calls in the isolated QuickJS context. Never run learner code in Vue.
const restricted = new Set(['window','document','globalThis','self','fetch','XMLHttpRequest','WebSocket',
  'localStorage','navigator','location','eval','Function','constructor','__proto__','importScripts','Worker'])

export async function validateRunicStage(index, code) {
  if (!Number.isInteger(index) || index < 0 || index > 4 || typeof code !== 'string' || !code.trim() || code.length > 2000) return false
  let tree
  try {
    tree = parse(code, { ecmaVersion: 'latest' })
    const reject = () => { throw new Error('restricted') }
    walk(tree, {
      Identifier(node) { if (restricted.has(node.name)) reject() },
      ImportExpression: reject, ThisExpression: reject, WithStatement: reject,
      MemberExpression(node) {
        if (restricted.has(node.computed ? node.property.value : node.property.name)) reject()
      }
    })
  } catch { return false }

  // Expose only the supplied function.
  if (index === 1 || index === 3) {
    const name = index === 1 ? 'wakeRune' : 'spark'
    const count = index === 1 ? 1 : 3
    const effect = '__rune_' + crypto.randomUUID().replaceAll('-', '')
    // Keep the effect private to the supplied closure, even if a learner redefines the name.
    const setup = 'const '+name+' = (() => { const glow = '+effect+'; delete globalThis.'+effect+'; return function '+name+'(){ glow() } })()'
    return validateProgram(code, [{ setup, actions: [effect], calls: { [effect]: count } }])
  }

  const required = index === 0 ? ['lightRune'] : index === 2 ? ['castSpell']
    : ['restoreHall', 'openGrimoire', 'lightRunes', 'readSpell']
  const actions = index === 0 ? ['glow'] : index === 2 ? ['openBook','lightCandle','ringBell']
    : ['openBook','glow','chime']
  const edits = []
  const hooks = []
  for (const name of required) {
    const declarations = tree.body.filter(n => n.type === 'FunctionDeclaration' && n.id.name === name)
    if (declarations.length !== 1 || declarations[0].async || declarations[0].generator) return false
    const body = declarations[0].body
    // Record actual entry and exit, including early exits. Markers are outside learner scope.
    const tag = '__lesson_' + crypto.randomUUID().replaceAll('-', '')
    hooks.push(tag, tag+'End')
    edits.push([body.start+1, tag+'();try{'], [body.end-1, '}finally{'+tag+'End();}'])
  }
  let instrumented = code
  for (const [at, text] of edits.sort((a,b) => b[0]-a[0])) {
    instrumented = instrumented.slice(0,at) + text + instrumented.slice(at)
  }
  const watched = [...actions,...hooks]
  const trace = [hooks[0], ...actions.flatMap((name,i) => index === 4
    ? [hooks[i*2+2],name,hooks[i*2+3]] : [name]), hooks[1]]
  const scenario = { actions: watched, trace }
  if (index === 4) return validateProgram(instrumented, [scenario])
  return validateProgram(instrumented, [
    { actions: watched, trace: [] },
    { ...scenario, invoke: required[0]+'()' }
  ])
}
