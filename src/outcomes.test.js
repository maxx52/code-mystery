import test from 'node:test'
import assert from 'node:assert/strict'
import {tasks,rehearse} from './tasks.js'
import {archiveKey,freshStart} from './freshStart.js'
import {diagnose} from './pixel.js'

test('reset archives only learning data and never repeats',()=>{
 const s={'code-mystery-first-steps-v1':'done','code-mystery-progress-v1':'["portal"]','code-mystery-solutions-v1/portal/mission':'old','code-mystery-audio-v1':'keep',other:'keep'}
 Object.setPrototypeOf(s,{getItem(k){return this[k]??null},setItem(k,v){this[k]=v},removeItem(k){delete this[k]}})
 assert.ok(freshStart(s))
 assert.equal(s['code-mystery-progress-v1'],undefined)
 assert.equal(s['code-mystery-first-steps-v1'],undefined)
 assert.equal(JSON.parse(s[archiveKey])['code-mystery-first-steps-v1'],'done')
 assert.equal(JSON.parse(s[archiveKey])['code-mystery-solutions-v1/portal/mission'],'old')
 assert.equal(s['code-mystery-audio-v1'],'keep')
 assert.equal(s.other,'keep')
 s['code-mystery-progress-v1']='new'
 assert.equal(freshStart(s),false)
 assert.equal(s['code-mystery-progress-v1'],'new')
})
test('unavailable archive storage prevents reset',()=>{
 const s={'code-mystery-progress-v1':'old',getItem(k){return this[k]??null},setItem(){throw Error('quota')}}
 assert.throws(()=>freshStart(s),/quota/)
 assert.equal(s['code-mystery-progress-v1'],'old')
})
test('alternate methods produce matching outcomes',async()=>{
 for(const [key,code] of [
 ['forest/mission','hasKey && openGate()'],
 ['loops/createTile','[1,2,3].forEach(createTile)'],
 ['while/wakeFirefly','for(let n=3;n;n--)wakeFirefly()'],
 ['arrays/first','let [first]=crystals'],
 ['alchemy/read','const {power}=potion'],
 ['function-parameters/collect','let n=energy+8'],
 ['function-parameters/switch','const f=x=>x<10?"ждём":"пуск"'],
 ['function-parameters/heart','const coil=x=>2*x,lens=y=>y+5,heart=(x,y)=>2*x+y+5'],
 ['creature-sanctuary/join','pets[pets.length]={name:"Искра",energy:9}'],
 ['creature-sanctuary/count','let total=pets.filter(p=>p.energy<5).length'],
 ['creature-sanctuary/feed','pets[0]={...pets[0],energy:pets[0].energy+3}'],
 ['magic-library/treasury','let r=0;for(const b of books)r+=b.points']
 ]) assert.equal(await rehearse(tasks[key],code),true,key)
})
test('matching the first example alone is insufficient',async()=>{
 const t=tasks['creature-sanctuary/feed']
 const code='for(const pet of pets)if(pet.energy<7)pet.energy+=3'
 assert.equal(await rehearse(t,code),false)
 assert.match((await diagnose(t,code)).levels[0],/очереди/)
})
