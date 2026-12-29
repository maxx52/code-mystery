import { computed, shallowReactive, watch } from 'vue'
import { lessonTasks } from './tasks.js'
import { diagnose, explain } from './pixel.js'

const records = shallowReactive(new Map())
const errors = shallowReactive(new Map())
const keyOf = task => 'code-mystery-solutions-v1/'+task.key
const warning = 'Не удалось сохранить на устройстве. Скопируй код перед выходом.'
function blank(task){
  return {version:1, lesson:task.lesson, task:task.id, text:'', success:null,
    updated:null, completed:false, attempts:0, hint:0}
}
const resets=shallowReactive(new Map())
export function resetTask(task){
  const next={...blank(task),updated:new Date().toISOString(),restart:true}
  try {
    localStorage.setItem(keyOf(task),JSON.stringify(next))
  } catch {return false}
  errors.delete(task.key)
  records.set(task.key,next)
  resets.set(task.key,(resets.get(task.key)||0)+1)
  return true
}
export function loadDraft(task, storage=()=>localStorage) {
  const empty=blank(task)
  try {
    const raw = storage().getItem(keyOf(task))
    if(raw===null)return empty
    const saved=JSON.parse(raw)
    if(saved.version!==1 || saved.lesson!==task.lesson || saved.task!==task.id ||
       typeof saved.text!=='string' || (saved.success!==null && typeof saved.success!=='string') ||
       typeof saved.completed!=='boolean'||(saved.completed&&saved.restart===true) || !Number.isSafeInteger(saved.attempts) || saved.attempts<0 ||
       ![0,1,2,3].includes(saved.hint) || saved.updated!==null&&typeof saved.updated!=='string')throw Error()
    return saved
  } catch {
    errors.set(task.key,warning)
    return empty
  }
}
export function draft(task){
  if(!records.has(task.key)) records.set(task.key,loadDraft(task))
  return records.get(task.key)
}
export function save(task,patch){
  const next={...draft(task),...patch,updated:new Date().toISOString()}
  records.set(task.key,next)
  try {
    const key=keyOf(task)
    if(errors.has(task.key)){
      const old=localStorage.getItem(key)
      if(old!==null)localStorage.setItem(key+'/backup',old)
    }
    localStorage.setItem(key,JSON.stringify(next))
    errors.delete(task.key)
  } catch { errors.set(task.key,warning) }
}
export function useDraft(code,lesson,index){
  const task=computed(()=>lessonTasks(lesson())[index()])
  const state=shallowReactive({feedback:null,saving:false,level:0})
  let loading=false, timer, revision=0
  function reset(){
    revision++
    state.feedback=null
    state.level=0
    state.saving=false
  }
  watch([task,()=>resets.get(task.value?.key)],([t])=>{
    reset()
    loading=true
    code.value=t?draft(t).text:''
    loading=false
  },{immediate:true,flush:'sync'})
  watch(code,text=>{
    if(loading||!task.value)return
    reset()
    state.saving=true
    save(task.value,{text})
    clearTimeout(timer)
    timer=setTimeout(()=>state.saving=false,300)
  },{flush:'sync'})
  async function checked(ok){
    const t=task.value, text=code.value, id=++revision
    save(t,{attempts:draft(t).attempts+1,...(ok?{success:text,completed:true,restart:false}:{})})
    state.feedback=null
    if(!ok){
      const result=await diagnose(t,text).catch(()=>explain(t))
      if(id===revision){
        state.feedback=result
        hint()
      }
    }
  }
  function hint(){
    const t=task.value
    state.level=Math.min(3,state.level+1)
    if(draft(t).hint<state.level)save(t,{hint:state.level})
  }
  return computed(()=> {
    const t=task.value
    if(!t)return null
    return {task:t,record:draft(t),error:errors.get(t.key),...state,hint,checked,
      replace:text=>code.value=text}
  })
}

export function replaceDraft(task,next){
  errors.delete(task.key)
  records.set(task.key,next)
  resets.set(task.key,(resets.get(task.key)||0)+1)
}
