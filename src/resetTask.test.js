import test from 'node:test'
import assert from 'node:assert/strict'
import {ref} from 'vue'
import {tasks} from './tasks.js'
import {draft,loadDraft,resetTask,save,useDraft} from './drafts.js'

function storage(t){
 const memory=new Map()
 Object.defineProperty(globalThis,'localStorage',{configurable:true,value:{
   getItem:key=>memory.get(key)??null,
   setItem:(key,value)=>memory.set(key,value)
 }})
 t.after(()=>delete globalThis.localStorage)
 return memory
}

test('each reset affects just one task, including after reload',t=>{
 const memory=storage(t)
 const list=Object.values(tasks)
 assert.equal(list.length,48)
 for(const task of list)save(task,{success:'ok',text:'copy',completed:true,hint:3,attempts:6})
 for(const task of list){
   const before=new Map(memory)
   assert.ok(resetTask(task))
   const r=loadDraft(task)
   assert.deepEqual([r.text,r.success,r.completed,r.hint,r.attempts,r.restart],['',null,false,0,0,true])
   assert.deepEqual([...memory.keys()].filter(k=>memory.get(k)!==before.get(k)),['code-mystery-solutions-v1/'+task.key])
 }
})

test('reset clears the mounted editor, hint and pending feedback, then saves new attempts',async t=>{
 storage(t)
 const code=ref('')
 const session=useDraft(code,()=>'portal',()=>0)
 const task=session.value.task
 code.value='let energy=100'
 await session.value.checked(true)
 code.value='let energy=0'
 session.value.hint()
 const feedback=session.value.checked(false)
 resetTask(task)
 await feedback
 assert.equal(code.value,'')
 assert.equal(session.value.feedback,null)
 assert.equal(session.value.level,0)
 assert.equal(draft(task).attempts,0)
 code.value='let energy=50+50'
 await session.value.checked(true)
 assert.equal(loadDraft(task).restart,false)
 assert.equal(loadDraft(task).attempts,1)
 assert.equal(loadDraft(task).success,code.value)
})

test('failed write leaves the current solution intact',t=>{
 storage(t)
 const task=tasks['portal/trial']
 save(task,{text:'keep'})
 localStorage.setItem=()=>{throw Error('quota')}
 assert.equal(resetTask(task),false)
 assert.equal(draft(task).text,'keep')
 assert.equal(loadDraft(task).text,'keep')
})
