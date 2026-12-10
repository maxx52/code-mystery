import test from 'node:test'
import assert from 'node:assert/strict'
import {stages,validateWhile} from './whilePractice.js'
test('while exercises: valid solutions', async () =>{
 for(const [i,s] of ['let i=0; while(i<3){wakeFirefly();i++;}','let i = 0; while (i < 4) { lightLantern(); i = i + 1; }','let i=0;while(i<5){collectStar();i++}'].entries()) assert.equal(await validateWhile(stages[i],s),true)
})
test('while exercises accept alternative counters and comments', async () =>{
 assert.equal(await validateWhile(stages[0],'let i = 0\nwhile (i < 3) {\n  // зажигаем\n  wakeFirefly()\n  i += 1\n}'),true)
 assert.equal(await validateWhile(stages[1],'let i = 0; while (i < 4) { lightLantern(); i = i + 1; }'),true)
 assert.equal(await validateWhile(stages[2],'let i = 0; while (i < 5) { i++; collectStar(); }'),true)
})
test('stops omissions, wrong counts, extra code and unrecognised input', async () =>{
 for(const s of ['let i=0;while(i<3){wakeFirefly();}','let i=0;while(i<4){wakeFirefly();i++;}','let i=0;while(i<3){wakeFirefly();i++;alert(1)}','let i=0;while(i<3){wakeFirefly();i++};alert(1)','let i=0;for(i=0;i<3;i++){wakeFirefly();}','let i=0;while(true){wakeFirefly();}']) assert.equal(await validateWhile(stages[0],s),false)
 assert.equal(await validateWhile(stages[0],null),false)
})
