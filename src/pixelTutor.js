import { parse } from 'acorn'
import { full } from 'acorn-walk'

export const PIXEL_LEVELS = [
  { id: 'simple', title: 'Простое объяснение' },
  { id: 'example', title: 'Разобрать пример' },
  { id: 'detail', title: 'Подробный разбор' }
]

const actions = {
  misunderstanding: 'Мы начнём с цели задания. Сначала найди, что уже дано, а затем определим, что должно измениться.',
  simpler: 'Представь код как карточку с инструкциями: имя хранит значение, скобки объединяют действие, а точка выбирает нужную графу объекта.',
  right: 'Сначала проверим те части кода, которые уже читаются ожидаемой программой. Я не буду менять и не буду выдавать скрытый ответ.',
  error: 'Ошибка будет связана с тем, что программа читает иначе, чем написано в названии переменной или поля.',
  theory: 'Вернуться к теории можно через «Оглавление» или «Теория» у урока; черновик и позиция сохраняются.'
}

function nodeName(node) {
  if (!node) return ''
  if (node.type === 'Identifier') return node.name
  if (node.type === 'Literal') return typeof node.value === 'string' ? JSON.stringify(node.value) : String(node.value)
  if (node.type === 'MemberExpression') {
    const left = nodeName(node.object)
    if (node.computed) return left + '[' + nodeName(node.property) + ']'
    return left + (left ? '.' : '') + nodeName(node.property)
  }
  if (node.type === 'BinaryExpression') return nodeName(node.left) + ' ' + node.operator + ' ' + nodeName(node.right)
  if (node.type === 'AssignmentExpression') return nodeName(node.left) + ' ' + node.operator + ' ' + nodeName(node.right)
  if (node.type === 'UpdateExpression') return nodeName(node.argument) + node.operator
  return ''
}

function literal(node) {
  if (!node) return undefined
  if (node.type === 'Literal') return node.value
  if (node.type === 'ArrayExpression') return node.elements.map(literal)
  if (node.type === 'UnaryExpression' && node.operator === '-' && node.argument?.type === 'Literal') return -node.argument.value
  return undefined
}

export function analyzeDraft(code) {
  const source = typeof code === 'string' ? code : ''
  if (!source.trim()) {
    return { ok: false, status: 'empty', lines: [], variables: [], functions: [], calls: [], members: [], loops: [], conditions: [], returns: [], summary: 'Черновик пока пуст. Напиши несколько строк команды, и Пиксель объяснит каждую часть.' }
  }
  if (source.length > 2000) {
    return { ok: false, status: 'too-long', lines: [], variables: [], functions: [], calls: [], members: [], loops: [], conditions: [], returns: [], summary: 'Код длиннее 2000 символов. Разбей его на более короткие учебные шаги.' }
  }
  let tree
  try {
    tree = parse(source, { ecmaVersion: 'latest', locations: true, sourceType: 'script' })
  } catch (error) {
    return {
      ok: false,
      status: 'syntax',
      line: error.loc?.line,
      column: (error.loc?.column ?? 0) + 1,
      lines: [], variables: [], functions: [], calls: [], members: [], loops: [], conditions: [], returns: [],
      summary: `Синтаксис не читается на строке ${error.loc?.line ?? '?'}, в позиции ${((error.loc?.column ?? 0) + 1)}. Проверь скобки, кавычки и запятые.`
    }
  }

  const nodes = []
  full(tree, node => nodes.push(node))
  const variables = []
  const calls = []
  const members = []
  const loops = []
  const conditions = []
  const functions = []
  const returns = []

  for (const node of nodes) {
    if (node.type === 'VariableDeclarator') {
      const name = node.id?.type === 'Identifier' ? node.id.name : node.id?.name
      const value = literal(node.init)
      variables.push({ name, value, known: value !== undefined, line: node.loc?.start.line, kind: node.parent?.kind || '' })
    }
    if (node.type === 'CallExpression') calls.push({ name: nodeName(node.callee), line: node.loc?.start.line, args: node.arguments.map(nodeName) })
    if (node.type === 'MemberExpression') members.push({ name: nodeName(node), computed: !!node.computed, line: node.loc?.start.line })
    if (/^(For|While|DoWhile).*Statement$/.test(node.type)) loops.push({ type: node.type, line: node.loc?.start.line })
    if (node.type === 'IfStatement' || node.type === 'ConditionalExpression' || node.type === 'LogicalExpression') conditions.push({ type: node.type, line: node.loc?.start.line })
    if (/Function/.test(node.type)) functions.push({ name: node.id?.name || '(без имени)', params: (node.params || []).map(nodeName), line: node.loc?.start.line })
    if (node.type === 'ReturnStatement') returns.push({ value: node.argument ? nodeName(node.argument) : 'ничего', line: node.loc?.start.line })
  }

  const declared = new Set(variables.map(v => v.name).filter(Boolean))
  const external = new Set([...functions.map(f => f.name), 'Math', 'Number', 'String', 'Array', 'Object', 'console', 'undefined'])
  const identifiers = nodes.filter(n => n.type === 'Identifier').map(n => n.name)
  const undeclared = [...new Set(identifiers.filter(name => !declared.has(name) && !external.has(name)))]

  const lineText = source.split(/\r?\n/)
  const lines = lineText.map((text, index) => {
    const n = index + 1
    if (!text.trim() || text.trim().startsWith('//')) return { line: n, text, explanation: 'Пустая строка или комментарий — они не выполняются.' }
    const varNode = variables.find(v => v.line === n)
    if (varNode) return { line: n, text, explanation: varNode.known ? `Создаётся переменная «${varNode.name}». Сейчас в ней точное значение: ${JSON.stringify(varNode.value)}.` : `Создаётся переменная «${varNode.name}», но её точное значение нужно вычислить при выполнении.` }
    const member = members.find(m => m.line === n)
    if (member) return { line: n, text, explanation: `В этой строке обращение «${member.name}» выбирает или изменяет значение из карточки.` }
    const loop = loops.find(l => l.line === n)
    if (loop) return { line: n, text, explanation: 'Здесь начинается цикл. Пиксель ограничит разбор: точное число кругов известно только после проверки условия и начальных данных.' }
    const condition = conditions.find(c => c.line === n)
    if (condition) return { line: n, text, explanation: 'Здесь проверяется условие. Команда внутри ветки выполнится только при ответе «да».' }
    const fn = functions.find(f => f.line === n)
    if (fn) return { line: n, text, explanation: `Объявляется функция «${fn.name}» с параметрами: ${fn.params.length ? fn.params.join(', ') : 'нет параметров'}.` }
    const ret = returns.find(r => r.line === n)
    if (ret) return { line: n, text, explanation: `Функция возвращает «${ret.value}» тому месту, которое вызвало функцию.` }
    const call = calls.find(c => c.line === n)
    if (call) return { line: n, text, explanation: `Запускается команда «${call.name}». Пиксель не угадывает, что она делает внутри, если команда не задана учебным примером.` }
    return { line: n, text, explanation: 'Эта строка распознана Acorn. Точный побочный эффект или значение известны не всегда — здесь показан только безопасный учебный смысл.' }
  })

  let summary = 'Программа прочитана. '
  if (variables.length) summary += `Найдено переменных: ${variables.map(v => v.name).filter(Boolean).join(', ') || 'нет имён'}. `
  if (loops.length) summary += `Найдено циклов: ${loops.length}. `
  if (functions.length) summary += `Найдено функций: ${functions.length}. `
  if (undeclared.length) summary += `Возможные необъявленные имена: ${undeclared.join(', ')}. `
  if (!undeclared.length && !loops.length && !functions.length) summary += 'Конструкций для пошагового выполнения пока достаточно мало.'

  return { ok: true, status: 'parsed', line: null, column: null, lines, variables, functions, calls, members, loops, conditions, returns, undeclared, summary }
}

export function tutorAnswer(action, code, task, level = 'simple') {
  const analysis = analyzeDraft(code)
  const title = task?.title ? `Задание: ${task.title}.` : 'Задание уже перед нами.'
  const goal = task?.instruction ? `Цель: ${task.instruction}` : ''
  let body = actions[action] || actions.right

  if (action === 'ununderstand') body = 'Разберём задание медленно. ' + goal
  if (action === 'simpler') body = 'Проще: ' + actions.simpler
  if (action === 'right') body = 'Верные элементы определяются только сравнением с тем, что программа делает. ' + (analysis.status === 'parsed' ? analysis.summary : analysis.summary)
  if (action === 'error') body = analysis.status === 'syntax' ? analysis.summary : 'Сопоставим имя, значение и место записи. ' + analysis.summary
  if (action === 'analyze') body = analysis.summary
  if (action === 'trace') body = analysis.status === 'parsed' ? 'Нажми «Запустить», затем «Следующий шаг». Пиксель сохраняет снимок каждого шага.' : analysis.summary
  if (action === 'example') {
    body = level === 'detail'
      ? 'Независимый пример на другом сюжете: let score = 2; score = score + 1; Здесь сначала 2 сохраняется в score, затем в том же score появляется 3. Это не ответ на твоё задание.'
      : level === 'example'
        ? 'Независимый пример: let apples = 2; apples = apples + 1; Теперь apples равно 3.'
        : 'Как карман: положили 2 монеты, добавили одну — стало 3.'
  }
  if (action === 'repeat-theory') body = actions.theory + ' ' + goal
  return {
    level,
    title,
    body,
    analysis,
    noSolution: true
  }
}
