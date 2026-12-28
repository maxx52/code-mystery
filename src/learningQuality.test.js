import test from 'node:test'
import assert from 'node:assert/strict'
import {ref} from 'vue'
import {tasks,lessonTasks} from './tasks.js'
import {checkSanctuary} from './sanctuary.js'
import {diagnose} from './pixel.js'
import {loadDraft,useDraft} from './drafts.js'
import {quests} from './quests.js'

const kira = `const kjgfd = pets[0]
const hdhc = pets[1]
const dfgh = kjgfd.energy
const fyre = dfgh + 3`
const feed=tasks['creature-sanctuary/feed']

test('Kira computed the new energy but did not change the original pet',async()=>{
  assert.ok(await checkSanctuary(2,kira))
  const result=await diagnose(feed,kira)
  assert.match(result.levels[0],/не записан обратно/)
  assert.deepEqual(result.rows,['Пух · было 4, получилось 4, нужно 7 ✗','Мая · было 7, получилось 7, нужно 7 ✓'])
  assert.equal(await checkSanctuary(2,kira+'\nkjgfd.energy = fyre'),'')
  assert.ok(await checkSanctuary(2,'pets[0].energy = 7'))
  assert.match((await diagnose(feed,'pets[1].energy += 8')).rows[1],/15/)
})
test('feeding feedback explains a bounded condition and a whole-list loop',async()=>{
  const loopCode='for(let i=0;i<pets.length;i++){ if(pets[i].energy < 7) pets[i].energy += 3 }'
  assert.ok(await checkSanctuary(2,loopCode))
  const loopResult=await diagnose(feed,loopCode)
  assert.match(loopResult.levels[0],/9 < 7/)
  assert.match(loopResult.levels[0],/0 < 7/)
  assert.match(loopResult.levels[0],/по месту в очереди/)
  assert.deepEqual(loopResult.comparison.map(r=>[r.before,r.actual,r.expected]),[[9,9,12],[0,3,0]])
  const conditionCode='if(pets[0].energy < 7) pets[0].energy += 3'
  assert.ok(await checkSanctuary(2,conditionCode))
  const conditionResult=await diagnose(feed,conditionCode)
  assert.deepEqual(conditionResult.comparison.map(r=>[r.before,r.actual,r.expected]),[[9,9,12],[0,0,0]])
  assert.match(conditionResult.levels[0],/энергией 9/)
  assert.match(conditionResult.levels[0],/порция/)
  assert.doesNotMatch(conditionResult.levels[0],/цикл/)
  assert.equal(await checkSanctuary(2,'for(let i=0;i<pets.length;i++){ if(i===0) pets[i].energy += 3 }'),'')
})
test('all lessons have guidance and distinct storage IDs',()=>{
  assert.equal(quests.length,12)
  assert.deepEqual(quests.map(q=>lessonTasks(q.id).length),[2,2,2,2,4,3,5,5,5,6,6,6])
  for(const t of Object.values(tasks))assert.ok(t.title&&t.id&&t.example&&t.instruction)
})
test('diagnoses use the submitted code', async()=>{
  for(const [key,code,pattern] of [
    ['portal/mission','const energy =','строки'],
    ['portal/mission','let energy = "100"','тип'],
    ['robot/mission','let steps = unknown','unknown'],
    ['arrays/third','const third=crystals[1]','Индекс'],
    ['alchemy/read','let value=potion.powr','powr'],
    ['functions/wake','wakeRune','вызова'],
    ['function-parameters/area','function a(x){x*x}','return'],
    ['function-parameters/collect','collect(energy)','переменной'],
    ['forest/mission','if(!hasKey)openGate()','лишний'],
    ['loops/createTile','for(let i=0;i<2;i++)createTile()','Вызовов 2'],
    ['creature-sanctuary/feed','pets[0].energy','осталась']
  ]){
    const d=await diagnose(tasks[key],code)
    assert.equal(d.levels.length,3)
    assert.match([...d.levels,...d.rows].join(' '),new RegExp(pattern),key)
  }
})
test('exact drafts, intentional empty, attempts and success survive task switches and remount',async()=>{
  const data=new Map()
  Object.defineProperty(globalThis,'localStorage',{configurable:true,value:{
    getItem:k=>data.get(k)??null,setItem:(k,v)=>data.set(k,v)
  }})
  const index=ref(0),text=ref('')
  const session=useDraft(text,()=>'portal',()=>index.value)
  const solution='  // ✨\nconst energy=100  \n'
  text.value=solution
  await session.value.checked(true)
  text.value='bad'
  await session.value.checked(false)
  session.value.hint()
  index.value=1
  assert.equal(text.value,'')
  text.value=' // second'
  index.value=0
  assert.equal(text.value,'bad')
  text.value=''
  const saved=loadDraft(tasks['portal/mission'])
  assert.equal(saved.success,solution)
  assert.equal(saved.attempts,2)
  assert.equal(saved.hint,2)
  assert.equal(saved.text,'')
  assert.equal(saved.completed,true)
  assert.equal(loadDraft(tasks['portal/trial']).text,' // second')
  assert.equal(data.size,2)
  delete globalThis.localStorage
})
test('storage unavailable or malformed keeps editable session and backs up damaged record',()=>{
  const code=ref('')
  const s=useDraft(code,()=>'robot',()=>0)
  code.value='mine'
  assert.ok(s.value.error)
  assert.equal(s.value.record.text,'mine')
  const data=new Map([['code-mystery-solutions-v1/library/mission','{bad']])
  Object.defineProperty(globalThis,'localStorage',{configurable:true,value:{
    getItem:k=>data.get(k)??null,setItem:(k,v)=>data.set(k,v)
  }})
  const second=ref('')
  const recovered=useDraft(second,()=>'library',()=>0)
  assert.ok(recovered.value.error)
  assert.equal(data.size,1)
  second.value='new'
  assert.equal(data.get('code-mystery-solutions-v1/library/mission/backup'),'{bad')
  assert.equal(loadDraft(tasks['library/mission']).text,'new')
  delete globalThis.localStorage
})

test('all 48 task keys keep exact independent drafts after reopening',()=>{
  const data=new Map()
  Object.defineProperty(globalThis,'localStorage',{configurable:true,value:{
    getItem:k=>data.get(k)??null,setItem:(k,v)=>data.set(k,v)
  }})
  for(const q of quests){
    const text=ref(''), i=ref(0)
    useDraft(text,()=>q.id,()=>i.value)
    for(const [index,t] of lessonTasks(q.id).entries()){
      i.value=index
      text.value='  // '+t.key+'  \n\n'
    }
  }
  assert.equal(data.size,48)
  for(const t of Object.values(tasks)){
    assert.equal(loadDraft(t).text,'  // '+t.key+'  \n\n')
  }
  delete globalThis.localStorage
})
