import test from 'node:test'
import assert from 'node:assert/strict'
import {validateArray} from './arrayPractice.js'
test('valid array tasks',()=>{
 assert.equal(validateArray(0,'let lights = ["синий", "золотой"];'),true)
 assert.equal(validateArray(1,'const first = lights[0];'),true)
 assert.equal(validateArray(2,'lights[1] = "зелёный";'),true)
})
test('rejects wrong index, order, quotes, and extra code',()=>{
 for(const c of ['let first = lights[1];','let first = lights[0]; alert(1);'])assert.equal(validateArray(1,c),false)
 for(const c of ['let lights=["золотой","синий"];','let lights=["синий\',"золотой"];'])assert.equal(validateArray(0,c),false)
 assert.equal(validateArray(2,'lights[0]="зелёный"'),false)
})
