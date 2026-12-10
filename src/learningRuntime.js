import { parse } from 'acorn'
import { ancestor } from 'acorn-walk'

const loopTypes = ['ForStatement', 'ForOfStatement', 'ForInStatement', 'WhileStatement', 'DoWhileStatement']
const isCall = (node, name) => node.callee.type === 'Identifier' && node.callee.name === name
const isMember = (node, object, property) => node.type === 'MemberExpression' &&
  node.object.type === 'Identifier' && node.object.name === object &&
  (node.computed ? node.property.value === property : node.property.name === property)

export function usesCallInside(tree, action, constructs) {
  let found = false
  ancestor(tree, { CallExpression(node, chain) {
    found ||= isCall(node, action) && chain.some(parent => constructs.includes(parent.type))
  } })
  return found
}


let worker
let nextRequest = 0
const waiting = new Map()

function restartWorker() {
  worker?.terminate()
  worker = undefined
  for (const { resolve, timer } of waiting.values()) {
    clearTimeout(timer)
    resolve(false)
  }
  waiting.clear()
}

function checkInWorker(code, scenarios) {
  if (!worker) {
    worker = new Worker(new URL('./learningWorker.js', import.meta.url), { type: 'module' })
    worker.addEventListener('error', restartWorker)
    worker.addEventListener('message', ({ data }) => {
      const request = waiting.get(data.id)
      if (!request) return
      clearTimeout(request.timer)
      waiting.delete(data.id)
      request.resolve(data.correct === true)
    })
  }
  return new Promise(resolve => {
    const id = ++nextRequest
    const timer = setTimeout(restartWorker, 5000)
    waiting.set(id, { resolve, timer })
    worker.postMessage({ id, code, scenarios })
  })
}

export async function validateProgram(code, scenarios, structure = () => true) {
  if (typeof code !== 'string' || !code.trim() || code.length > 2000) return false
  try {
    const tree = parse(code, { ecmaVersion: 'latest' })
    if (!structure(tree)) return false
    if (typeof Worker === 'undefined') {
      const { runScenarios } = await import('./learningSandbox.js')
      return await runScenarios(code, scenarios)
    }
    return await checkInWorker(code, scenarios)
  } catch {
    return false
  }
}

export function validateValue(code, name, value) {
  return validateProgram(code, [{ values: { [name]: value } }], tree =>
    tree.body.some(node => node.type === 'VariableDeclaration' &&
      node.declarations.some(declaration => declaration.id.name === name)))
}

export function validateCondition(code, condition, action) {
  return validateProgram(code, [true, false].map(flag => ({
    setup: 'const ' + condition + ' = ' + flag,
    actions: [action],
    calls: { [action]: Number(flag) }
  })), tree => usesCallInside(tree, action, ['IfStatement']))
}

export function validateRepeats(code, stage, whileOnly = false) {
  if (!stage) return Promise.resolve(false)
  const { action, count } = stage
  if (action === 'energy') {
    return validateProgram(code, [{ values: { energy: 12 } }], tree => {
      let updates = false
      ancestor(tree, { AssignmentExpression(node, chain) {
        if (node.left.name !== 'energy' || !chain.some(parent => loopTypes.includes(parent.type))) return
        // The assignment must build on the previous value, not hardcode the answer.
        let readsEnergy = node.operator === '+='
        ancestor(node.right, { Identifier(inner) { readsEnergy ||= inner.name === 'energy' } })
        updates ||= readsEnergy
      } })
      return updates
    })
  }
  return validateProgram(code, [{
    actions: [action], calls: { [action]: count },
    values: whileOnly ? { i: count } : {}
  }], tree => usesCallInside(tree, action, whileOnly ? ['WhileStatement'] : loopTypes))
}

export function validateCrystal(code, index, colors) {
  if (index === 0) return validateValue(code, 'crystals', colors.slice(0, 3))
  const names = [null, 'first', 'third', 'count', 'crystals']
  if (!names[index]) return Promise.resolve(false)
  const fixtures = [colors.slice(0, 3), ['медь', 'стекло', 'опал', 'янтарь']]
  const scenarios = fixtures.map(list => ({
    setup: 'const crystals = ' + JSON.stringify(list),
    values: { [names[index]]: [null, list[0], list[2], list.length, [...list, ...colors.slice(3)]][index] }
  }))
  return validateProgram(code, scenarios, tree => {
    let found = false
    ancestor(tree, {
      MemberExpression(node) {
        if (index === 3) found ||= isMember(node, 'crystals', 'length')
        if (index === 1 || index === 2) found ||= node.computed && node.object.name === 'crystals'
      },
      CallExpression(node) {
        if (index === 4) found ||= isMember(node.callee, 'crystals', 'push')
      }
    })
    return found
  })
}

