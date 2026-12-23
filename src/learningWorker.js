import { runScenarios, observeFeed, observeLibrary } from './learningSandbox.js'

self.addEventListener('message', async ({ data: { id, code, scenarios } }) => {
  let correct = false
  try { correct = scenarios === null ? await observeFeed(code) : scenarios.observeLibrary ? await observeLibrary(code,scenarios) : await runScenarios(code, scenarios) } catch { /* Treat VM failures as an unsuccessful check. */ }
  self.postMessage({ id, correct })
})
