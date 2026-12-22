import test from 'node:test'
import assert from 'node:assert/strict'
import {checkSanctuary,stages,theory,movie,quiz,sanctuaryId} from './sanctuary.js'
import {quests} from './quests.js'
const valid=[
 'let ряд = [{energy:4,name:"Пух"},{name:"Мая",energy:7}]',
 'const x=pets[1]; let y=x["name"] // прочли',
 'const a=pets[0]; a.energy=3+a.energy',
 "let a={energy:9,name:'Искра'}; pets['push'](a)",
 'let n=0; for(const a of pets) n+=Number(a.energy<5)',
 'const care = zoo=>{let i=zoo.length,n=0;while(i--){const a=zoo[i];if(a.energy<=5){a.energy+=2;n++}}return n}'
]
const invalid=[
 'let a=[{energy:"4",name:"Пух"},{name:"Мая",energy:7}]',
 "let a='Мая';if(false)a=pets[1].name",
 'pets[0].energy=7',
 "pets[pets.length]={name:'Искра',energy:9}",
 'let n=0; for(const a of pets)if(a.energy<=5)n++',
 'function f(a){for(const x of a)x.energy+=2;return a.length}'
]
test('lesson eleven is independently listed with six pages',()=>{
 assert.equal(quests[10].id,sanctuaryId)
 assert.equal(quests[10].xp,225)
 assert.deepEqual([stages.length,theory.length,movie.length,quiz.length],[6,7,7,6])
 assert.ok(stages.every(x=>x.length===6))
})
for(const [k,code] of valid.entries())test('sanctuary page '+(k+1),async()=>{
 assert.equal(await checkSanctuary(k,code),'')
 assert.ok(await checkSanctuary(k,invalid[k]))
})
test('unrelated writes, dead calls, isolation and nontermination',async()=>{
 for(const bad of ['pets[1].energy++','pets[1]={...pets[1]}','window.document','globalThis','for(;;){}','function r(){r()}r()','fetch("/")'])
   assert.ok(await checkSanctuary(2,valid[2]+';'+bad))
 assert.ok(await checkSanctuary(3,'if(false){'+valid[3]+'};'+invalid[3]))
})
