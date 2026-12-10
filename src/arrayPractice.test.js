import test from 'node:test'
import assert from 'node:assert/strict'
import { validateArrayStage } from './arrayPractice.js'

test('all five crystal checks accept their required JavaScript operations', () => {
  const examples = [
    'const crystals = ["розовый", "золотой", "зелёный",];',
    'let first = crystals /* the pedestal list */ [0]',
    'const third = crystals[2];',
    'const count = crystals.length; // total',
    'crystals.push("голубой", "фиолетовый");'
  ]
  examples.forEach((code, index) => assert.equal(validateArrayStage(index, code), true))
  assert.equal(validateArrayStage(4, 'crystals.push("голубой")\ncrystals.push("фиолетовый")'), true)
})

test('crystal checks reject hardcoded answers, wrong order and extra execution', () => {
  assert.equal(validateArrayStage(1, 'const first = crystals[1]'), false)
  assert.equal(validateArrayStage(2, 'const third = "зелёный";'), false)
  assert.equal(validateArrayStage(3, 'const count = 3;'), false)
  assert.equal(validateArrayStage(4, 'crystals.push("фиолетовый", "голубой")'), false)
  assert.equal(validateArrayStage(4, 'crystals.push("голубой") crystals.push("фиолетовый")'), false)
  assert.equal(validateArrayStage(4, 'crystals.push("голубой", "фиолетовый"); while (true) {}'), false)
})
