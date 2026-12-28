import test from 'node:test'
import assert from 'node:assert/strict'
import {checkSanctuary} from './sanctuary.js'
import {diagnose} from './pixel.js'
import {publicPetEnergies} from './learningRuntime.js'
const task={lesson:'creature-sanctuary',id:'feed'}
const attempt='for(let i=0;i<pets.length;i++){if(pets[i].energy<7){pets[i].energy+=3}}'
test('matching first example does not conceal two failures in the second',async()=>{
  assert.ok(await checkSanctuary(2,attempt))
  assert.deepEqual(await publicPetEnergies(attempt),[7,7])
  const result=await diagnose(task,attempt)
  assert.match(result.levels[0],/9 < 7/)
  assert.match(result.levels[0],/0 < 7/)
  assert.deepEqual(result.rows,[])
  assert.deepEqual(result.comparison.map(r=>[r.before,r.actual,r.expected,r.matches]),[[9,9,12,false],[0,3,0,false]])
})
test('one mismatch, changed neighbour and longer lists are distinguished',async()=>{
  for(const [code,flags] of [['pets[0].energy=7',[false,true]],['for(const p of pets)if(p.energy!==7)p.energy+=3',[true,false]],['if(pets.length===2)pets[0].energy+=3',[true,true]]]){
    assert.ok(await checkSanctuary(2,code))
    const result=await diagnose(task,code)
    assert.deepEqual(result.comparison.map(r=>r.matches),flags)
    if(flags.every(Boolean))assert.match(result.levels[0],/пяти/)
  }
})
test('first example errors and valid variants',async()=>{
  assert.match((await diagnose(task,'pets[1].energy+=3')).rows[1],/✗/)
  for(const code of ['pets[0].energy+=3','const first=pets[0]; first.energy=first.energy+3','for(let i=0;i<pets.length;i++) if(i===0)pets[i].energy+=3'])
    assert.equal(await checkSanctuary(2,code),'')
})
