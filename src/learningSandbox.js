import { getQuickJS } from 'quickjs-emscripten'

const normalize = value => value.replace(/ё/gi, letter => letter === 'Ё' ? 'Е' : 'е')

function run(engine, code, scenario) {
  const runtime = engine.newRuntime()
  runtime.setMemoryLimit(4 * 1024 * 1024)
  runtime.setMaxStackSize(192 * 1024)
  try {
    const vm = runtime.newContext()
    const deadline = performance.now() + 150
    runtime.setInterruptHandler(() => performance.now() >= deadline)
    try {
      const inspectResult = (result, inspect) => {
        if (result.error) {
          result.error.dispose()
          return false
        }
        try { return inspect(result.value) } finally { result.value.dispose() }
      }
      const evaluate = (source, inspect = () => true) =>
        inspectResult(vm.evalCode(source, 'lesson.js', { type: 'global' }), inspect)
      const calls = Object.fromEntries((scenario.actions ?? []).map(name => [name, 0]))
      const trace = []
      for (const name of Object.keys(calls)) {
        vm.newFunction(name, () => { calls[name]++; if (scenario.trace && trace.length <= scenario.trace.length) trace.push(name) }).consume(handle => vm.setProp(vm.global, name, handle))
      }
      if (scenario.setup && !evaluate(scenario.setup)) return false
      // Capture the intrinsic before the guest can change its global bindings.
      return evaluate('Array.isArray', isArray => {
        if (!evaluate(code)) return false
        if (scenario.observeFeed) {
          // Only two numeric fields from the published exercise can leave this VM.
          const energies = []
          for (const expression of ['pets[0].energy', 'pets[1].energy']) {
            let energy = null
            evaluate(expression, handle => {
              if (vm.typeof(handle) === 'number') {
                const value = vm.getNumber(handle)
                if (Number.isFinite(value)) energy = value
              }
              return true
            })
            energies.push(energy)
          }
          return energies
        }
        // Lesson checks can invoke a declared function and observe only that call,
        // so actions executed by the student's own top-level code do not leak in.
        if (scenario.invoke) {
          for (const name of Object.keys(calls)) calls[name] = 0
          trace.length = 0
          if (!evaluate(scenario.invoke)) return false
        }
        if (scenario.observeLibrary) {
          let value='undefined', changed=false
          const ok=evaluate('JSON.stringify(__out)?.slice(0,480) ?? "undefined"',h=>{
            if(vm.typeof(h)!=='string')return false
            value=vm.getString(h).slice(0,480)
            return true
          })
          evaluate('__changed',h=>{changed=vm.eq(h,vm.true);return true})
          return ok?{value,changed}:false
        }
        const matches = (expression, expected) => {
          if (Array.isArray(expected)) {
            // The source is assembled exclusively from internal binding names and literal indexes.
            return evaluate(expression, value => inspectResult(
              vm.callFunction(isArray, vm.undefined, value),
              result => vm.eq(result, vm.true)
            )) &&
              matches(expression + '.length', expected.length) &&
              expected.every((item, index) => matches(expression + '[' + index + ']', item))
        }
        return evaluate(expression, handle => {
          if (vm.typeof(handle) !== typeof expected) return false
          if (typeof expected === 'number') return vm.getNumber(handle) === expected
          if (typeof expected === 'boolean') return vm.dump(handle) === expected
          return normalize(vm.getString(handle)) === normalize(expected)
        })
        }
        return Object.entries(scenario.values ?? {}).every(([name, expected]) => matches(name, expected)) &&
          Object.entries(scenario.calls ?? {}).every(([name, count]) => calls[name] === count) &&
          (!scenario.trace || (trace.length === scenario.trace.length && scenario.trace.every((name, index) => trace[index] === name)))
      })
    } finally { vm.dispose() }
  } finally { runtime.dispose() }
}

export async function runScenarios(code, scenarios) {
  const engine = await getQuickJS()
  return scenarios.every(scenario => run(engine, code, scenario))
}

import {feedExamples} from './feedExamples.js'
export async function observeFeed(code, example = 0) {
  const records = feedExamples[example].map((energy,i) => ({
    name: example ? 'Лис'+example+i : ['Пух','Мая'][i], energy
  }))
  return run(await getQuickJS(), code, {
    setup: 'const pets = '+JSON.stringify(records),
    observeFeed: true
  })
}

export async function observeLibrary(code,scenario){
  return run(await getQuickJS(),code,scenario)
}
