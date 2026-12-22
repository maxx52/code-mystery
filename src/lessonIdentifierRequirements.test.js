import {stages as pages} from './sanctuary.js'
import { stages as mechanisms } from './tower.js'
import test from 'node:test'
import assert from 'node:assert/strict'
import { quests } from './quests.js'
import { stages as loopStages } from './loopPractice.js'
import { stages as whileStages } from './whilePractice.js'
import { stages as arrayStages } from './arrayPractice.js'
import { alchemyStages } from './alchemyPractice.js'
import { runicStages } from './runicHall.js'

test('all eleven lesson prompts state the identifiers their validators require', () => {
  assert.equal(quests.length, 11)
  for(const page of pages.slice(1,5)) assert.match(page[1],/const pets =/)
  for(const name of ['collect','energy']) assert.ok(mechanisms[3][1].includes(name))
  for(const name of ['heart','lens','coil']) assert.ok(mechanisms[5][2].includes(name))
  for (const quest of quests.slice(0, 3)) {
    assert.ok(quest.description.includes(quest.variable), `${quest.id} prompt names ${quest.variable}`)
    assert.ok(quest.hint.includes(quest.variable), `${quest.id} hint explains the required name`)
  }
  assert.match(quests[3].description, /hasKey/)
  assert.match(quests[3].description, /openGate/)

  for (const stage of whileStages) {
    assert.match(stage.description, /\bi\b/)
    assert.match(stage.hint, /\bi\b/, 'feedback repeats the required counter name')
  }
  assert.match(loopStages[3].description, /\benergy\b/)
  assert.match(loopStages[3].hint, /\benergy\b/)

  for (const [index, name] of [[0, 'crystals'], [1, 'first'], [2, 'third'], [3, 'count'], [4, 'crystals']]) {
    assert.ok(arrayStages[index].task.includes(name), `array task ${index + 1} names ${name}`)
  }
  assert.match(alchemyStages[0].task, /\bpotion\b/)
  assert.match(alchemyStages[0].hints.join(' '), /\bpotion\b/)
  assert.doesNotMatch(alchemyStages[1].task, /\bstrength\b/)
  assert.match(alchemyStages[2].task, /potion.*power/)
  assert.match(alchemyStages[3].task, /potion.*ready/)
  assert.match(alchemyStages[4].task, /\bcauldron\b/)
  assert.match(alchemyStages[4].hints.join(' '), /\bcauldron\b/)

  for (const [index, name] of [[0, 'lightRune'], [1, 'wakeRune'], [2, 'castSpell'], [3, 'spark'], [4, 'restoreHall']]) {
    assert.match(runicStages[index].task, new RegExp('\\b' + name + '\\b'), `function task ${index + 1} names ${name}`)
  }
  for (const name of ['openGrimoire', 'lightRunes', 'readSpell']) assert.match(runicStages[4].task, new RegExp('\\b' + name + '\\b'))
})
