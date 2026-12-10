import { runScenarios } from './learningSandbox.js'

self.addEventListener('message', async ({ data: { id, code, scenarios } }) => {
  let correct = false
  try { correct = await runScenarios(code, scenarios) } catch { /* Treat VM failures as an unsuccessful check. */ }
  self.postMessage({ id, correct })
})
