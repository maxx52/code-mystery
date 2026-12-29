import test from 'node:test'
import assert from 'node:assert/strict'
import {createCourse,totals,validateBackup,writeBatch,pagesFor} from './courseState.js'
import {tasks,lessonTasks} from './tasks.js'
import {quests} from './quests.js'
import {draft,save,loadDraft} from './drafts.js'

const values=new Map()
const store={getItem:k=>values.get(k)??null,setItem:(k,v)=>values.set(k,v),removeItem:k=>values.delete(k)}
globalThis.localStorage=store
store.setItem('code-mystery-audio-v1','untouched')
store.setItem('code-mystery-crystals-v1','3')
const course=createCourse(store)

test('12 lessons have theory, 48 tasks, 11 original opening pages',()=>{
 assert.equal(quests.length,12)
 assert.equal(Object.keys(tasks).length,48)
 assert.equal(pagesFor('portal').length,11)
 for(const q of quests)assert.ok(pagesFor(q.id).length>0&&lessonTasks(q.id).length>0)
})
test('unverified navigation never grants credit and old stages survive',()=>{
 course.remember('arrays',{page:1,index:4,section:'practice'})
 const result=course.sync()
 assert.equal(result.stages.arrays,3)
 assert.deepEqual(result.done,[])
 assert.equal(createCourse(store).nav.positions.arrays.index,4)
})
test('resets retain code, history and unrelated progress and revoke dependent awards',()=>{
 const list=lessonTasks('arrays')
 const other=tasks['portal/mission']
 for(const t of [...list,other])save(t,{text:'draft',success:'saved',completed:true})
 assert.equal(course.sync().achievements.length,1)
 assert.equal(course.sync().achievements.length,1)
 const backup=JSON.parse(JSON.stringify(course.snapshot()))
 const result=course.reset('task',list[1],false)
 assert.deepEqual(result.done,['portal'])
 assert.equal(result.stages.arrays,4)
 assert.equal(result.achievements.length,0)
 const r=loadDraft(list[1])
 assert.deepEqual([r.text,r.success,r.completed],['draft','saved',false])
 assert.ok(draft(list[2]).completed)
 course.reset('lesson',list[0],true)
 assert.ok(draft(other).completed)
 assert.equal(draft(list[0]).text,'')
 assert.equal(draft(list[0]).success,'saved')
 assert.equal(course.nav.positions.arrays,undefined)
 assert.deepEqual(course.reset('chapter',null,false).done,[])
 assert.equal(draft(other).text,'draft')
 assert.equal(store.getItem('code-mystery-audio-v1'),'untouched')
 assert.deepEqual(course.restore(backup).done,['portal','arrays'])
 assert.equal(course.nav.positions.arrays.index,4)
})
test('trial alone never unlocks the mission or mastery bonus',()=>{
 const data=course.snapshot()
 data.records['portal/mission'].completed=false
 data.records['portal/trial'].completed=true
 assert.deepEqual(totals(data.records).mastered,[])
})
test('invalid backups fail before writes, including unknown keys and out-of-range pages',()=>{
 const before=new Map(values)
 for(const mutate of [d=>d.version++,d=>delete d.records['portal/mission'],d=>d.positions.arrays.page=99,d=>d.records['portal/mission'].text={},d=>d.records.bad={} ]){
  const copy=course.snapshot()
  mutate(copy)
  assert.throws(()=>validateBackup(copy))
  assert.throws(()=>course.restore(copy))
  assert.deepEqual(values,before)
 }
})
test('storage failure rolls back partial replacement',()=>{
 const before=new Map(values)
 assert.throws(()=>writeBatch({...store,setItem(k,v){if(k==='fail')throw Error();store.setItem(k,v)}},[['foo','foo'],['fail','fail']]))
 assert.deepEqual(values,before)
})
