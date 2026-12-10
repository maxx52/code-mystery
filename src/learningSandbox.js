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
      const evaluate = (source, inspect = () => true) => {
        const result = vm.evalCode(source, 'lesson.js', { type: 'global' })
        if (result.error) {
          result.error.dispose()
          return false
        }
        try { return inspect(result.value) } finally { result.value.dispose() }
      }
      const calls = Object.fromEntries((scenario.actions ?? []).map(name => [name, 0]))
      for (const name of Object.keys(calls)) {
        vm.newFunction(name, () => { calls[name]++ }).consume(handle => vm.setProp(vm.global, name, handle))
      }
      if (scenario.setup && !evaluate(scenario.setup)) return false
      if (!evaluate(code)) return false
      if (Object.entries(scenario.calls ?? {}).some(([name, count]) => calls[name] !== count)) return false
      const matches = (expression, expected) => {
        if (Array.isArray(expected)) {
          // The source is assembled exclusively from internal binding names and literal indexes.
          return evaluate('Array.isArray(' + expression + ') === true ? 1 : 0', value => vm.getNumber(value) === 1) &&
            matches(expression + '.length', expected.length) &&
            expected.every((item, index) => matches(expression + '[' + index + ']', item))
        }
        return evaluate(expression, handle => {
          if (vm.typeof(handle) !== typeof expected) return false
          if (typeof expected === 'number') return vm.getNumber(handle) === expected
          return normalize(vm.getString(handle)) === normalize(expected)
        })
      }
      return Object.entries(scenario.values ?? {}).every(([name, expected]) => matches(name, expected))
    } finally { vm.dispose() }
  } finally { runtime.dispose() }
}

export async function runScenarios(code, scenarios) {
  const engine = await getQuickJS()
  return scenarios.every(scenario => run(engine, code, scenario))
}
