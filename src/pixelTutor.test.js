import test from 'node:test'
import assert from 'node:assert/strict'
import fs from 'node:fs'
import { analyzeDraft, tutorAnswer } from './pixelTutor.js'

test('analyzer reports syntax locations instead of executing code', () => {
  const result = analyzeDraft('const energy = 100;\nif (energy < 100) {')
  assert.equal(result.status, 'syntax')
  assert.equal(result.line, 2)
  assert.match(result.summary, /Синтаксис не читается/)
})

test('analyzer explains variables, arrays, members, conditions and loops safely', () => {
  const code = 'const pets = [{energy:4},{energy:7}];\nconst first = pets[0];\nfirst.energy += 3;\nif (first.energy < 10) first.energy += 1;\nlet i = 0; while (i < 2) { i++; }'
  const result = analyzeDraft(code)
  assert.equal(result.status, 'parsed')
  assert.ok(result.variables.some(v => v.name === 'pets'))
  assert.ok(result.members.some(m => m.name === 'pets[0]'))
  assert.ok(result.members.some(m => m.name === 'first.energy'))
  assert.equal(result.conditions.length, 1)
  assert.equal(result.loops.length, 1)
  assert.equal(result.functions.length, 0)
  assert.doesNotMatch(result.summary, /готовый ответ|solution/i)
})

test('analyzer detects functions, calls and return values', () => {
  const result = analyzeDraft('function sum(a, b) {\n  return a + b;\n}\nsum(2, 3);')
  assert.equal(result.status, 'parsed')
  assert.equal(result.functions.length, 1)
  assert.equal(result.functions[0].name, 'sum')
  assert.deepEqual(result.returns.map(r => r.value), ['a + b'])
  assert.ok(result.calls.some(c => c.name === 'sum'))
})

test('analyzer recognizes undeclared names and keeps unknown values unknown', () => {
  const result = analyzeDraft('const total = missing + 1;')
  assert.ok(result.undeclared.includes('missing'))
  assert.ok(result.variables.find(v => v.name === 'total').known === false)
})

test('shared tutor UI exposes every required action and debugger controls', () => {
  const source = fs.readFileSync(new URL('./PixelTutorPanel.vue', import.meta.url), 'utf8')
  for(const label of ['Я не понимаю задание','Объясни проще','Что я сделал правильно?','Где моя ошибка?','Разбери мой код','Покажи, как работает программа','Приведи другой пример','Повторить теорию','Озвучить объяснение'])assert.match(source,new RegExp(label.replace(/[?]/g,'\\?')))
  for(const label of ['Запустить','Следующий шаг','Предыдущий шаг','Пауза','Начать заново'])assert.match(source,new RegExp(label))
  assert.doesNotMatch(source,/\.click\(|eval\s*\(|new Function/)
})

test('tutor level uses isolated existing-task localStorage key and no XP', () => {
  const source = fs.readFileSync(new URL('./PixelTutorPanel.vue', import.meta.url), 'utf8')
  assert.match(source,/code-mystery-pixel-v1\//)
  assert.doesNotMatch(source,/XP|xp\+|award|reward/)
})

test('tutor actions never return solution or write to editor', () => {
  const task = { title: 'Забота о существе', instruction: 'Измени энергию первого питомца.' }
  for (const action of ['ununderstand', 'simpler', 'right', 'error', 'analyze', 'trace', 'example', 'repeat-theory']) {
    const answer = tutorAnswer(action, 'pets[0].energy += 3', task, 'detail')
    assert.equal(answer.noSolution, true)
    assert.ok(answer.body.length > 10)
  }
})

test('real Kira feed loop is analyzed as a loop and member access without acceptance', () => {
  const code = 'for(let i=0; i < pets.length; i++){ if(pets[i].energy < 7){ pets[i].energy += 3 } }'
  const result = analyzeDraft(code)
  assert.equal(result.status, 'parsed')
  assert.equal(result.loops.length, 1)
  assert.ok(result.members.some(m => m.name === 'pets[i].energy'))
  assert.ok(result.conditions.length >= 1)
})
