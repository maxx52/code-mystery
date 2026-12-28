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
      request.resolve(request.library ? data.correct : request.feed && Array.isArray(data.correct) ? data.correct : data.correct === true)
    })
  }
  return new Promise(resolve => {
    const id = ++nextRequest
    const timer = setTimeout(restartWorker, 5000)
    waiting.set(id, { resolve, timer, library:scenarios?.observeLibrary, feed: scenarios === null || scenarios?.feedExample === 1 })
    worker.postMessage({ id, code, scenarios })
  })
}

export async function validateProgram(code, scenarios, structure = () => true) {
  if (typeof code !== 'string' || !code.trim() || code.length > 2000) return false
  try {
    const tree = parse(code, { ecmaVersion: 'latest' })
    if (!structure(tree)) return false
    if (typeof Worker === 'undefined') {
      if (typeof window !== 'undefined') return false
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
    let zeroInitializer
    return validateProgram(code, [{ values: { energy: 12 } }], tree => {
      let updates = false
      let invalidWrites = false
      ancestor(tree, { AssignmentExpression(node, chain) {
        if (node.left.type !== 'Identifier' || node.left.name !== 'energy') return
        if (!chain.some(parent => loopTypes.includes(parent.type))) {
          invalidWrites = true
          return
        }
        // The assignment must build on the previous value, not hardcode the answer.
        let readsEnergy = node.operator === '+='
        ancestor(node.right, { Identifier(inner) { readsEnergy ||= inner.name === 'energy' } })
        updates ||= readsEnergy
      }, VariableDeclarator(node) {
        if (node.id.type !== 'Identifier' || node.id.name !== 'energy') return
        if (node.init?.type === 'Literal' && node.init.value === 0 && zeroInitializer === undefined) {
          zeroInitializer = node.init
        } else {
          invalidWrites = true
        }
      } })
      return updates && !invalidWrites && zeroInitializer !== undefined
    }).then(async firstPass => {
      if (!firstPass) return false
      // Re-run the same solution with a different starting charge. This rejects dead-loop
      // tricks and hardcoded final values while keeping the lesson's required initial 0.
      const variedCode = code.slice(0, zeroInitializer.start) + '2' + code.slice(zeroInitializer.end)
      return validateProgram(variedCode, [{ values: { energy: 14 } }], tree => {
        let declarationFound = false
        let updateFound = false
        ancestor(tree, {
          VariableDeclarator(node) {
            declarationFound ||= node.id.type === 'Identifier' && node.id.name === 'energy' &&
              node.init?.type === 'Literal' && node.init.value === 2
          },
          AssignmentExpression(node, chain) {
            if (node.left.type !== 'Identifier' || node.left.name !== 'energy' ||
              !chain.some(parent => loopTypes.includes(parent.type))) return
            let readsEnergy = node.operator === '+='
            ancestor(node.right, { Identifier(inner) { readsEnergy ||= inner.name === 'energy' } })
            updateFound ||= readsEnergy
          }
        })
        return declarationFound && updateFound
      })
    })
  }
  return validateProgram(code, [{
    actions: [action], calls: { [action]: count },
    values: whileOnly ? { i: count } : {}
  }], tree => usesCallInside(tree, action, whileOnly ? ['WhileStatement'] : loopTypes))
}

const declaresObject = (name, properties) => tree =>
  tree.body.some(node => node.type === 'VariableDeclaration' &&
    node.declarations.some(declaration => declaration.id.type === 'Identifier' &&
      declaration.id.name === name && declaration.init?.type === 'ObjectExpression' &&
      properties.every(property => declaration.init.properties.some(entry =>
        entry.type === 'Property' && !entry.computed &&
        (entry.key.name === property || entry.key.value === property)))))

const assignsMember = (object, property) => tree => {
  let found = false
  ancestor(tree, { AssignmentExpression(node) {
    found ||= node.left.type === 'MemberExpression' && isMember(node.left, object, property)
  } })
  return found
}

const readsMember = (object, property) => tree => {
  let found = false
  ancestor(tree, { MemberExpression(node) {
    found ||= isMember(node, object, property)
  } })
  return found
}

const memberValueBinding = (tree, object, property) => {
  for (const statement of tree.body) {
    if (statement.type !== 'VariableDeclaration' || !['const', 'let'].includes(statement.kind)) continue
    for (const declaration of statement.declarations) {
      if (declaration.id.type === 'Identifier' && declaration.init?.type === 'MemberExpression' &&
        isMember(declaration.init, object, property)) return declaration.id.name
    }
  }
  return null
}

export function validateAlchemy(code, stage) {
  if (!Number.isInteger(stage) || stage < 0 || stage > 4) return Promise.resolve(false)
  if (stage === 0) {
    return validateProgram(code, [{
      values: { 'potion.name': 'Луна', 'potion.power': 3 }
    }], declaresObject('potion', ['name', 'power']))
  }
  if (stage === 1) {
    if (typeof code !== 'string' || code.length > 2000) return Promise.resolve(false)
    let resultName
    try { resultName = memberValueBinding(parse(code, { ecmaVersion: 'latest' }), 'potion', 'power') }
    catch { return Promise.resolve(false) }
    if (!resultName) return Promise.resolve(false)
    const fixtures = [4, 9]
    return validateProgram(code, fixtures.map(power => ({
      setup: 'const potion = ' + JSON.stringify({ name: 'Луна', power }),
      values: { [resultName]: power }
    })), tree => memberValueBinding(tree, 'potion', 'power') === resultName && readsMember('potion', 'power')(tree))
  }
  if (stage === 2) {
    const fixtures = [4, 9]
    return validateProgram(code, fixtures.map(power => ({
      setup: 'const potion = ' + JSON.stringify({ name: 'Луна', power }),
      values: { 'potion.name': 'Луна', 'potion.power': power + 2 }
    })), assignsMember('potion', 'power'))
  }
  if (stage === 3) {
    const fixtures = [6, 2]
    return validateProgram(code, fixtures.map(power => ({
      setup: 'const potion = ' + JSON.stringify({ name: 'Луна', power }),
      values: { 'potion.name': 'Луна', 'potion.power': power, 'potion.ready': true }
    })), assignsMember('potion', 'ready'))
  }
  return validateProgram(code, [{
    values: { 'cauldron.name': 'Арка', 'cauldron.power': 7, 'cauldron.ready': true }
  }], declaresObject('cauldron', ['name', 'power', 'ready']))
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


export async function publicPetEnergies(code, example = 0) {
  if (!code.trim() || code.length > 2000) return false
  try {
    if (typeof Worker !== 'undefined') return await checkInWorker(code, example === 1 ? {feedExample:1} : null)
    if (typeof window === 'undefined') return await (await import('./learningSandbox.js')).observeFeed(code, example)
  } catch { return false }
}

export async function publicLibraryResult(code,scenario){
 if(!scenario.observeLibrary||code.length>2000)return false
 if(typeof Worker!=='undefined')return checkInWorker(code,scenario)
 if(typeof window==='undefined')return (await import('./learningSandbox.js')).observeLibrary(code,scenario)
}
