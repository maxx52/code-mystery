import test from 'node:test'
import assert from 'node:assert/strict'
import { alchemyStages, validateAlchemyStage } from './alchemyPractice.js'

test('alchemy lesson exposes five tasks with three progressive hints', () => {
  assert.equal(alchemyStages.length, 5)
  for (const stage of alchemyStages) {
    assert.equal(stage.hints.length, 3)
    assert.ok(stage.task.length > 20)
  }
})

test('task 1 creates an object with the right property types', async () => {
  for (const code of [
    'const potion = { name: "Луна", power: 3 };',
    "let potion = { name: 'Луна', power: 3 }",
    'const potion = { power: 3, name: `Луна` } // рецепт',
    'const potion = {\n  name: "Луна",\n  power: 3,\n};'
  ]) assert.equal(await validateAlchemyStage(0, code), true, code)
  for (const code of [
    'const potion = { name: "Луна", power: "3" }',
    'const potion = { name: "Тьма", power: 3 }',
    'const potion = { name: "Луна" }',
    'const potion = ["Луна", 3]',
    'const flask = { name: "Луна", power: 3 }'
  ]) assert.equal(await validateAlchemyStage(0, code), false, code)
})

test('task 2 reads a property and works for other values', async () => {
  for (const code of [
    'const strength = potion.power;',
    'var strength = potion.power;',
    'const strenght = potion.power',
    'let storedValue = potion["power"]',
    "const $alchemyPower = potion['power'];",
    "const strength = potion['power']",
    '// читаем силу\nlet strength = potion.power'
  ]) assert.equal(await validateAlchemyStage(1, code), true, code)
  for (const code of [
    'const strength = 4;',
    'let answer = 9',
    'const strength = "4";',
    'const strength = potion.name;',
    'potion.power;',
    'const strength = 4; potion.power;',
  ]) assert.equal(await validateAlchemyStage(1, code), false, code)
  assert.doesNotMatch(alchemyStages[1].task, /переменн\w+ strength/i)
  assert.ok(alchemyStages[1].task.includes('выбранным тобой именем'))
  assert.ok(alchemyStages[1].hints.every(hint => !hint.includes('potion.power =')))
})

test('task 3 changes a number without hardcoding the result', async () => {
  for (const code of [
    'potion.power = potion.power + 2;',
    'potion.power += 2',
    "potion['power'] = potion['power'] + 2"
  ]) assert.equal(await validateAlchemyStage(2, code), true, code)
  for (const code of [
    'potion.power = 6;',
    'potion.power = 9;',
    'potion.power++;',
    'potion.name = "Луна";'
  ]) assert.equal(await validateAlchemyStage(2, code), false, code)
})

test('task 4 adds a boolean property and keeps existing values', async () => {
  for (const code of [
    'potion.ready = true;',
    "potion['ready'] = true",
    'potion.ready = true; // зелье готово'
  ]) assert.equal(await validateAlchemyStage(3, code), true, code)
  for (const code of [
    'potion.ready = "true";',
    'potion.ready = 1;',
    'potion.name = "Луна";',
    'potion.power = poiton.power;'
  ]) assert.equal(await validateAlchemyStage(3, code), false, code)
})

test('task 5 restores the kettle object with three typed properties', async () => {
  for (const code of [
    'const cauldron = { name: "Арка", power: 7, ready: true };',
    "const cauldron = { ready: true, power: 7, name: 'Арка' }",
    'const cauldron = {\n  name: `Арка`,\n  power: 7,\n  ready: true\n}'
  ]) assert.equal(await validateAlchemyStage(4, code), true, code)
  for (const code of [
    'const cauldron = { name: "Арка", power: "7", ready: true }',
    'const cauldron = { name: "Арка", power: 7, ready: "true" }',
    'const cauldron = { name: "Арка", power: 7 }',
    'const cauldron = {}'
  ]) assert.equal(await validateAlchemyStage(4, code), false, code)
})

test('alchemy checks keep the sandbox limits', async () => {
  assert.equal(await validateAlchemyStage(0, 'const potion = { name: "Луна", power: 3 }; alert(1)'), false)
  assert.equal(await validateAlchemyStage(0, 'const potion = { name: "Луна", power: 3 }; fetch("https://example.com")'), false)
  assert.equal(await validateAlchemyStage(0, 'const potion = { name: "Луна", power: 3 }; while (true) {}'), false)
  assert.equal(await validateAlchemyStage(9, 'const potion = { name: "Луна", power: 3 };'), false)
})
