import test from 'node:test'
import assert from 'node:assert/strict'
import {validateChallenge} from './challenges.js'
test('new variable', async () =>{assert.equal(await validateChallenge('portal','let crystal = 250;'),true);assert.equal(await validateChallenge('portal','let energy = 100;'),false)})
test('string', async () =>assert.equal(await validateChallenge('library','let word = "луна";'),true))
test('number', async () =>assert.equal(await validateChallenge('robot','let distance = 12;'),true))
test('condition', async () =>{assert.equal(await validateChallenge('forest','if (hasLight) { showPath(); }'),true);assert.equal(await validateChallenge('forest','if (hasLight) { showPath(); alert(1); }'),false)})
