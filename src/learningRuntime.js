import { parse } from 'acorn'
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

export async function validateProgram(code, scenarios) {
  if (typeof code !== 'string' || !code.trim() || code.length > 2000) return false
  try {
    parse(code, { ecmaVersion: 'latest' })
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
  return validateProgram(code, [{ values: { [name]: value } }])
}

export function validateCondition(code, condition, action) {
  return validateProgram(code, [true, false].map(flag => ({
    setup: 'const ' + condition + ' = ' + flag,
    actions: [action],
    calls: { [action]: Number(flag) }
  })))
}

export function validateRepeats(code, stage) {
  if (!stage) return Promise.resolve(false)
  const { action, count } = stage
  if (action === 'energy') return validateValue(code, 'energy', 12)
  return validateProgram(code, [{actions:[action], calls:{[action]:count}}])
}

export async function validateAlchemy(code, stage) {
  if (!Number.isInteger(stage) || stage < 0 || stage > 4) return Promise.resolve(false)
  if (stage === 0) {
    return validateProgram(code, [{
      values: { 'potion.name': 'Луна', 'potion.power': 3 }
    }])
  }
  if (stage === 1) {
    if (typeof code !== 'string' || code.length > 2000) return Promise.resolve(false)
    try {
      const tree = parse(code, {ecmaVersion:'latest'})
      const names = tree.body.flatMap(n=>n.declarations?.map(d=>d.id) || [])
        .flatMap(id=>id.type==='ObjectPattern'?id.properties.map(p=>p.value?.name):[id.name]).filter(Boolean)
      for (const name of names) {
        if (await validateProgram(code,[4,9].map(power=>({
          setup:'const potion = '+JSON.stringify({name:'Луна',power}),
          values:{[name]:power,'potion.power':power,'potion.name':'Луна'}
        })))) return true
      }
    } catch { return false }
    return false
  }
  if (stage === 2) {
    const fixtures = [4, 9]
    return validateProgram(code, fixtures.map(power => ({
      setup: 'const potion = ' + JSON.stringify({ name: 'Луна', power }),
      values: { 'potion.name': 'Луна', 'potion.power': power + 2 }
    })))
  }
  if (stage === 3) {
    const fixtures = [6, 2]
    return validateProgram(code, fixtures.map(power => ({
      setup: 'const potion = ' + JSON.stringify({ name: 'Луна', power }),
      values: { 'potion.name': 'Луна', 'potion.power': power, 'potion.ready': true }
    })))
  }
  return validateProgram(code, [{
    values: { 'cauldron.name': 'Арка', 'cauldron.power': 7, 'cauldron.ready': true }
  }])
}

export function validateCrystal(code, index, colors) {
  if (index === 0) return validateValue(code, 'crystals', colors.slice(0, 3))
  const names = [null, 'first', 'third', 'count', 'crystals']
  if (!names[index]) return Promise.resolve(false)
  const fixtures = [colors.slice(0, 3), ['медь', 'стекло', 'опал', 'янтарь']]
  const scenarios = fixtures.map(list => ({
    setup: 'const crystals = ' + JSON.stringify(list),
    values: { ...(index===4?{}:{crystals:list}), [names[index]]: [null, list[0], list[2], list.length, [...list, ...colors.slice(3)]][index] }
  }))
  return validateProgram(code, scenarios)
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
