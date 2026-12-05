import test from 'node:test'
import assert from 'node:assert/strict'
import {stages,validateWhile} from './whilePractice.js'
test('while exercises: valid solutions',()=>{
 for(const [i,s] of ['let i=0; while(i<3){wakeFirefly();i++;}','let i = 0; while (i < 4) { lightLantern(); i = i + 1; }','let i=0;while(i<5){collectStar();i++}'].entries()) assert.equal(validateWhile(stages[i],s),true)
})
test('stops omissions, wrong counts, extra code and unrecognised input',()=>{
 for(const s of ['let i=0;while(i<3){wakeFirefly();}','let i=0;while(i<4){wakeFirefly();i++;}','let i=0;while(i<3){wakeFirefly();i++;alert(1)}','let i=0;while(i<3){wakeFirefly();i++};alert(1)']) assert.equal(validateWhile(stages[0],s),false)
 assert.equal(validateWhile(stages[0],null),false)
})
