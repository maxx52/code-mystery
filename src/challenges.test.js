import test from 'node:test'
import assert from 'node:assert/strict'
import {validateChallenge} from './challenges.js'
test('new variable',()=>{assert.equal(validateChallenge('portal','let crystal = 250;'),true);assert.equal(validateChallenge('portal','let energy = 100;'),false)})
test('string',()=>assert.equal(validateChallenge('library','let word = "луна";'),true))
test('number',()=>assert.equal(validateChallenge('robot','let distance = 12;'),true))
test('condition',()=>{assert.equal(validateChallenge('forest','if (hasLight) { showPath(); }'),true);assert.equal(validateChallenge('forest','if (hasLight) { showPath(); alert(1); }'),false)})
