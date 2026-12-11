import test from 'node:test'
import assert from 'node:assert/strict'
import { validateProgram } from './learningRuntime.js'

test('a browser without Worker never runs student code on the main thread', async () => {
  const workerDescriptor = Object.getOwnPropertyDescriptor(globalThis, 'Worker')
  const windowDescriptor = Object.getOwnPropertyDescriptor(globalThis, 'window')
  Object.defineProperty(globalThis, 'Worker', { configurable: true, value: undefined })
  Object.defineProperty(globalThis, 'window', { configurable: true, value: {} })
  try {
    assert.equal(await validateProgram('while (true) {}', [{}]), false)
  } finally {
    if (workerDescriptor) Object.defineProperty(globalThis, 'Worker', workerDescriptor)
    else delete globalThis.Worker
    if (windowDescriptor) Object.defineProperty(globalThis, 'window', windowDescriptor)
    else delete globalThis.window
  }
})
