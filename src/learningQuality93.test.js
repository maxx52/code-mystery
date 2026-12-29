import test from 'node:test'
import assert from 'node:assert/strict'
import fs from 'node:fs'

const read = name => fs.readFileSync(new URL(name, import.meta.url), 'utf8')

test('FirstSteps quiz resets choice and question when page changes', () => {
  const source = read('./FirstSteps.vue')
  assert.match(source, /watch\(i,/)
  assert.match(source, /q\.value=0/)
  assert.match(source, /choice\.value=-1/)
})

test('Loop and While reset passed state when selected task changes', () => {
  for (const name of ['./LoopPractice.vue', './WhilePractice.vue']) {
    const source = read(name)
    assert.match(source, /watch\(\(\)=>props\.count/)
    assert.match(source, /passed\.value=false/)
  }
})

test('shared DraftTools guards unavailable Web Speech APIs', () => {
  const source = read('./DraftTools.vue')
  assert.match(source, /'speechSynthesis' in window/)
  assert.match(source, /'SpeechSynthesisUtterance' in window/) 
})

test('LessonWindow rehearsal completion advances shared XP/solution flow', () => {
  const source = read('./LessonWindow.vue')
  assert.match(source, /<Rehearsal exercise[^>]*@solved="advance"/)
})
