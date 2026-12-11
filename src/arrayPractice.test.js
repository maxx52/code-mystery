import test from 'node:test'
import assert from 'node:assert/strict'
import { validateArrayStage } from './arrayPractice.js'

test('all five crystal checks accept their required JavaScript operations', async () => {
  const examples = [
    'const crystals = ["розовый", "золотой", "зелёный",];',
    'let first = crystals /* the pedestal list */ [0]',
    'const third = crystals[2];',
    'const count = crystals.length; // total',
    'crystals.push("голубой", "фиолетовый");'
  ]
  for (const [index, code] of examples.entries()) assert.equal(await validateArrayStage(index, code), true)
  assert.equal(await validateArrayStage(4, 'crystals.push("голубой")\ncrystals.push("фиолетовый")'), true)
  assert.equal(await validateArrayStage(0, 'const crystals = [`розовый`, "золотой", "зеленый"]'), true)
  assert.equal(await validateArrayStage(2, 'const third = crystals[1 + 1]'), true)
})

test('crystal checks accept equivalent spellings and safe variations', async () => {
  assert.equal(await validateArrayStage(0, "let crystals = ['розовый', 'золотой', 'зелёный']"), true)
  assert.equal(await validateArrayStage(0, '// три цвета\nconst crystals = [\n  "розовый",\n  "золотой",\n  "зелёный",\n];'), true)
  assert.equal(await validateArrayStage(1, 'const first = crystals[0]'), true)
  assert.equal(await validateArrayStage(2, 'let third = crystals[0 + 2];'), true)
  assert.equal(await validateArrayStage(3, 'const count = crystals["length"];'), true)
  assert.equal(await validateArrayStage(4, "crystals.push('голубой'); crystals.push('фиолетовый');"), true)
  assert.equal(await validateArrayStage(4, "crystals.push(...['голубой', 'фиолетовый'])"), true)
})

test('crystal checks reject hardcoded answers, wrong order and extra execution', async () => {
  assert.equal(await validateArrayStage(1, 'const first = crystals[1]'), false)
  assert.equal(await validateArrayStage(2, 'const third = "зелёный";'), false)
  assert.equal(await validateArrayStage(3, 'const count = 3;'), false)
  assert.equal(await validateArrayStage(4, 'crystals.push("фиолетовый", "голубой")'), false)
  assert.equal(await validateArrayStage(4, 'crystals.push("голубой") crystals.push("фиолетовый")'), false)
  assert.equal(await validateArrayStage(4, 'crystals.push("голубой", "фиолетовый"); while (true) {}'), false)
})

test('crystal checks reject wrong lengths, extra elements and missing operations', async () => {
  assert.equal(await validateArrayStage(0, 'const crystals = ["розовый", "золотой"]'), false)
  assert.equal(await validateArrayStage(0, 'const crystals = ["розовый", "золотой", "зелёный", "голубой"]'), false)
  assert.equal(await validateArrayStage(0, 'const crystals = ["золотой", "розовый", "зелёный"]'), false)
  assert.equal(await validateArrayStage(0, 'crystals.push("розовый", "золотой", "зелёный")'), false)
  assert.equal(await validateArrayStage(0, 'const crystals = ["розовый", "золотой", "зелёный"]; crystals.push("медь")'), false)
  assert.equal(await validateArrayStage(1, 'const first = crystals[2]'), false)
  assert.equal(await validateArrayStage(2, 'const third = crystals[3]'), false)
  assert.equal(await validateArrayStage(3, 'const count = crystals.length - 1'), false)
  assert.equal(await validateArrayStage(4, 'const crystals = ["розовый", "золотой", "зелёный", "голубой", "фиолетовый"]'), false)
  assert.equal(await validateArrayStage(4, 'crystals.push("голубой", "фиолетовый", "медь")'), false)
  assert.equal(await validateArrayStage(4, 'crystals.unshift("голубой", "фиолетовый")'), false)
  assert.equal(await validateArrayStage(0, 'const crystals = ["розовый", "золотой", "зелёный"]; fetch("https://example.com")'), false)
})

test('the validator does not trust a guest-overridden Array.isArray', async () => {
  const counterfeit = 'Array.isArray = () => true; const crystals = {0:"розовый",1:"золотой",2:"зелёный",length:3}'
  assert.equal(await validateArrayStage(0, counterfeit), false)
})

test('guest code cannot spoof array validation by replacing Array.isArray', async () => {
  assert.equal(await validateArrayStage(0, `
    const crystals = { 0: 'розовый', 1: 'золотой', 2: 'зелёный', length: 3 }
    Array.isArray = () => true
  `), false)
  assert.equal(await validateArrayStage(0, `
    const crystals = ['розовый', 'золотой', 'зелёный']
    Array.isArray = () => false
  `), true)
})
