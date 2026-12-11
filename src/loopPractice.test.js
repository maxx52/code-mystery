import test from 'node:test'
import assert from 'node:assert/strict'
import {stages,validateLoop} from './loopPractice.js'
test('all four lessons accept their intended cycles', async () =>{
 for(const [i,code] of ['for(let i=0;i<3;i++){createTile();}','for (let n=0; n<5; n++) {lightLamp();}','for(let x=0;x<4;x++){collectCrystal()}','let energy=0; for(let i=0;i<4;i++){energy=energy+3;}'].entries()) assert.equal(await validateLoop(stages[i],code),true)
})
test('loops accept equivalent counters and loop forms', async () =>{
 assert.equal(await validateLoop(stages[0],'for (let i = 1; i <= 3; i++) createTile();'),true)
 assert.equal(await validateLoop(stages[0],'for (const n of [1, 2, 3]) { createTile() }'),true)
 assert.equal(await validateLoop(stages[0],'let i = 0; while (i < 3) { createTile(); i++ }'),true)
 assert.equal(await validateLoop(stages[3],'let energy = 0; for (let i = 0; i < 4; i++) energy += 3;'),true)
 assert.equal(await validateLoop(stages[3],'let energy = 0; while (energy < 12) { energy = energy + 3; }'),true)
 assert.equal(await validateLoop(stages[3],'let energy = 0; for (const step of [1,2,3,4]) { energy = 3 + energy }'),true)
})
test('rejects wrong counts, mismatched counters, extra actions and arbitrary code', async () =>{
 for(const code of ['for(let i=0;i<2;i++){createTile();}','for(let i=0;j<3;i++){createTile();}','for(let i=0;i<3;i++){createTile(); alert(1)}','for(let i=0;i<3;i++){createTile()} alert(1)','createTile();createTile();createTile();','[1,2,3].forEach(()=>createTile())']) assert.equal(await validateLoop(stages[0],code),false)
 assert.equal(await validateLoop(stages[3],'let energy=0;for(let i=0;i<4;i++){energy=energy+2;}'),false)
 assert.equal(await validateLoop(stages[3],'let energy=0;for(let i=0;i<4;i++){energy=12;}'),false)
 assert.equal(await validateLoop(stages[3],'let energy=12;'),false)
 assert.equal(await validateLoop(stages[3],'let energy=0;for(let i=0;i<5;i++){energy=energy+3;}'),false)
 assert.equal(await validateLoop(stages[0],'for(let i=0;i<3;i++){createTile();} while(true){}'),false)
})

test('energy must be accumulated by a live loop and depend on its starting value', async () => {
 assert.equal(await validateLoop(stages[3], 'let energy = 0; energy = 12; while (false) { energy = energy + 3; }'), false)
 assert.equal(await validateLoop(stages[3], 'let energy = 0; for (let i = 0; i < 4; i++) energy += 3;'), true)
 assert.equal(await validateLoop(stages[3], 'let energy = 0; let i = 0; while (i < 4) { energy = 3 + energy; i++; }'), true)
})
