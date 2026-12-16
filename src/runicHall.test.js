import test from 'node:test'
import assert from 'node:assert/strict'
import { validateRunicStage, runicStages, runicQuiz } from './runicHall.js'

test('stage 1 accepts a declaration whose body runs only when called', async () => {
  assert.equal(await validateRunicStage(0, 'function lightRune() { glow(); }'), true)
  assert.equal(await validateRunicStage(0, 'function lightRune()\n{\n  glow()\n}'), true)
  assert.equal(await validateRunicStage(0, '// моё первое заклинание\nfunction lightRune() {\n  glow();\n}'), true)
})

test('stage 1 rejects an implicit call, a wrong name and a missing action', async () => {
  assert.equal(await validateRunicStage(0, 'const lightRune = () => { glow(); }'), false)
  assert.equal(await validateRunicStage(0, 'function lightRune() { }'), false)
  assert.equal(await validateRunicStage(0, 'function lightRune() { glow(); }\nlightRune();'), false)
  assert.equal(await validateRunicStage(0, 'function glow() { lightRune(); }'), false)
  assert.equal(await validateRunicStage(0, 'lightRune();'), false)
})

test('stage 2 accepts only a call to the given function', async () => {
  assert.equal(await validateRunicStage(1, 'wakeRune();'), true)
  assert.equal(await validateRunicStage(1, '// будим руну\nwakeRune()'), true)
  assert.equal(await validateRunicStage(1, 'wakeRune( );'), true)
  assert.equal(await validateRunicStage(1, 'function wakeRune() { glow(); }'), false)
  assert.equal(await validateRunicStage(1, 'glow();'), false)
  assert.equal(await validateRunicStage(1, 'openRune();'), false)
})

test('stage 3 checks the actual order of three actions', async () => {
  assert.equal(await validateRunicStage(2, 'function castSpell() {\n  openBook();\n  lightCandle();\n  ringBell();\n}'), true)
  assert.equal(await validateRunicStage(2, 'function castSpell(){ openBook()\nlightCandle()\nringBell() }'), true)
  assert.equal(await validateRunicStage(2, 'function castSpell() {\n  openBook();\n  ringBell();\n  lightCandle();\n}'), false)
  assert.equal(await validateRunicStage(2, 'function castSpell() {\n  openBook();\n  lightCandle();\n}'), false)
  assert.equal(await validateRunicStage(2, 'openBook(); lightCandle(); ringBell();'), false)
  assert.equal(await validateRunicStage(2, 'function castSpell() { openBook(); lightCandle(); ringBell(); }\ncastSpell(); castSpell();'), false)
})

test('stage 4 accepts three calls by repetition or by a loop', async () => {
  assert.equal(await validateRunicStage(3, 'spark();\nspark();\nspark();'), true)
  assert.equal(await validateRunicStage(3, 'for (let i = 0; i < 3; i++) { spark(); }'), true)
  assert.equal(await validateRunicStage(3, 'let i = 0;\nwhile (i < 3) {\n  spark();\n  i++;\n}'), true)
  assert.equal(await validateRunicStage(3, 'spark();\nspark();'), false)
  assert.equal(await validateRunicStage(3, 'spark();\nspark();\nspark();\nspark();'), false)
  assert.equal(await validateRunicStage(3, 'glow(); glow(); glow();'), false)
  assert.equal(await validateRunicStage(3, 'function spark() { glow(); }'), false)
})

test('stage 5 composes named helper functions inside a main function', async () => {
  const good = [
    'function openGrimoire() { openBook(); }',
    'function lightRunes() { glow(); }',
    'function readSpell() { chime(); }',
    'function restoreHall() {',
    '  openGrimoire();',
    '  lightRunes();',
    '  readSpell();',
    '}',
    'restoreHall();'
  ].join('\n')
  assert.equal(await validateRunicStage(4, good), true)
  assert.equal(await validateRunicStage(4, good.replace('restoreHall();', 'restoreHall( );')), true)

  const noHelpers = 'function restoreHall() { openBook(); glow(); chime(); }\nrestoreHall();'
  assert.equal(await validateRunicStage(4, noHelpers), false)

  const helpersOutside = good.replace('  openGrimoire();\n  lightRunes();\n  readSpell();', '  openBook();\n  glow();\n  chime();')
  assert.equal(await validateRunicStage(4, helpersOutside), false)

  const wrongOrder = good.replace('  openGrimoire();\n  lightRunes();\n  readSpell();', '  lightRunes();\n  openGrimoire();\n  readSpell();')
  assert.equal(await validateRunicStage(4, wrongOrder), false)

  const eager = good.replace('restoreHall();', 'openGrimoire();\nrestoreHall();')
  assert.equal(await validateRunicStage(4, eager), false)

  const extraAction = good.replace('function lightRunes() { glow(); }', 'function lightRunes() { glow(); chime(); }')
  assert.equal(await validateRunicStage(4, extraAction), false)
})

test('the lesson keeps five tasks, four quiz questions and safe progressive hints', () => {
  assert.equal(runicStages.length, 5)
  assert.equal(runicQuiz.length, 4)
  for (const stage of runicStages) {
    assert.equal(stage.hints.length, 3)
    assert.ok(stage.task.length > 20)
    assert.ok(stage.goal.length > 10)
  }
  assert.match(runicStages[0].task, /lightRune/)
  assert.match(runicStages[2].task, /castSpell/)
  assert.match(runicStages[4].task, /openGrimoire/)
})

test('only observed invocations count, including aliases, Unicode and loops', async () => {
  for (const bad of ['if(false) wakeRune(); glow()', 'wakeRune', 'function wakeRune(){}; wakeRune()', 'while(true){}', 'function again(){again()} again()', 'document.title; wakeRune()', 'fetch("x"); wakeRune()', 'globalThis.wakeRune()']) {
    assert.equal(await validateRunicStage(1, bad), false)
  }
  assert.equal(await validateRunicStage(3, 'if(false) spark(); glow();glow();glow()'), false)
  assert.equal(await validateRunicStage(3, 'const пуск = spark; for (const ключ of ["а","б","в"]) пуск()'), true)
  assert.equal(await validateRunicStage(1, "const label = 'звезда'; wakeRune()"), true)
  assert.equal(await validateRunicStage(2, 'function castSpell(){if(false) openBook(); lightCandle(); ringBell()}'), false)
})
