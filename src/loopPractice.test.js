import test from 'node:test'
import assert from 'node:assert/strict'
import {stages,validateLoop} from './loopPractice.js'
test('all four lessons accept their intended cycles',()=>{
 for(const [i,code] of ['for(let i=0;i<3;i++){createTile();}','for (let n=0; n<5; n++) {lightLamp();}','for(let x=0;x<4;x++){collectCrystal()}','let energy=0; for(let i=0;i<4;i++){energy=energy+3;}'].entries()) assert.equal(validateLoop(stages[i],code),true)
})
test('rejects wrong counts, mismatched counters, extra actions and arbitrary code',()=>{
 for(const code of ['for(let i=0;i<2;i++){createTile();}','for(let i=0;j<3;i++){createTile();}','for(let i=0;i<3;i++){createTile(); alert(1)}','for(let i=0;i<3;i++){createTile()} alert(1)']) assert.equal(validateLoop(stages[0],code),false)
 assert.equal(validateLoop(stages[3],'let energy=0;for(let i=0;i<4;i++){energy=energy+2;}'),false)
})
