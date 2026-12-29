import {reactive} from 'vue'
import {tasks,lessonTasks} from './tasks.js'
import {quests} from './quests.js'
import {draft,replaceDraft} from './drafts.js'
import {framesFor,primer} from './pages.js'

const ids=quests.map(q=>q.id)
const list=Object.values(tasks)
const prefix='code-mystery-'
const counts={arrays:'crystals',alchemy:'alchemy',functions:'spells','function-parameters':'tower','creature-sanctuary':'sanctuary','magic-library':'magic-library'}
const badges={
 arrays:['crystal-keeper','Хранитель кристаллов'],alchemy:['alchemist','Юный алхимик'],
 functions:['spell-master','Мастер заклинаний'],'function-parameters':['tower-engineer','Магический инженер'],
 'creature-sanctuary':['sanctuary-keeper','Хранитель волшебных существ'],'magic-library':['knowledge-keeper','Хранитель знаний']
}
export const storageKey=prefix+'reading-v2'
export const firstKey=prefix+'first-steps-v1'
export const initial=()=>({section:'theory',page:0,index:0})
export const pagesFor=id=>id==='portal'?primer:framesFor(id)
const validInt=(n,max)=>Number.isSafeInteger(n)&&n>=0&&n<max
const object=x=>x!==null&&typeof x==='object'&&!Array.isArray(x)
function requireData(ok){if(!ok)throw Error('Файл повреждён или относится к другой версии курса.')}
function checkPositions(data){
 requireData(object(data)&&object(data.positions)&&(data.last===null||ids.includes(data.last)))
 for(const [id,p] of Object.entries(data.positions)){
  requireData(ids.includes(id)&&object(p)&&['theory','practice','review'].includes(p.section)&&
    validInt(p.page,pagesFor(id).length)&&validInt(p.index,lessonTasks(id).length))
 }
 requireData(!data.last||data.positions[data.last])
}
export function validateBackup(data){
 requireData(object(data)&&data.version===2&&data.course==='code-mystery-I'&&object(data.records))
 checkPositions(data)
 requireData(data.first===null||data.first==='done'||/^(?:[0-9]|10)$/.test(String(data.first))&&typeof data.first==='string')
 requireData(Object.keys(data.records).length===list.length)
 for(const t of list){
  const r=data.records[t.key]
  requireData(object(r)&&r.version===1&&r.lesson===t.lesson&&r.task===t.id&&
   typeof r.text==='string'&&r.text.length<=2000&&(r.success===null||typeof r.success==='string'&&r.success.length<=2000)&&
   typeof r.completed==='boolean'&&typeof r.restart==='boolean'&&!(r.completed&&r.restart)&&
   (r.updated===null||typeof r.updated==='string'&&Number.isFinite(Date.parse(r.updated)))&&
   validInt(r.attempts,Number.MAX_SAFE_INTEGER)&&validInt(r.hint,4))
 }
 return data
}
export function totals(records,previous=[]){
 const done=[],mastered=[],achievements=[],stages={}
 for(const id of ids){
  const group=lessonTasks(id), mandatory=group.filter(t=>t.id!=='trial')
  const n=mandatory.filter(t=>records[t.key].completed).length
  stages[id]=n
  if(n!==mandatory.length)continue
  done.push(id)
  if(group.some(t=>t.id==='trial'&&records[t.key].completed))mastered.push(id)
  if(badges[id]){
   const [key,title]=badges[id]
   achievements.push({id:key,title,at:previous.find(a=>a?.id===key)?.at||new Date().toISOString()})
  }
 }
 return {done,mastered,achievements,stages}
}
export function writeBatch(storage,entries){
 const undo=[]
 try{
  for(const [key,value] of entries){
   const old=storage.getItem(key)
   if(old===value)continue
   if(value===null)storage.removeItem(key)
   else storage.setItem(key,value)
   undo.push([key,old])
  }
 }catch{
  for(const [k,v] of undo.reverse())v===null?storage.removeItem(k):storage.setItem(k,v)
  throw Error('Не удалось записать данные. Проверь свободное место в браузере.')
 }
}
export function createCourse(storage){
 function read(k,otherwise){try{return JSON.parse(storage.getItem(k))??otherwise}catch{return otherwise}}
 const saved=read(storageKey,null)
 const nav=reactive({positions:{},last:null})
 try{checkPositions(saved);nav.positions=saved.positions;nav.last=saved.last}catch{}
 const legacy={}
 const done=read(prefix+'progress-v1',[]),mastered=read(prefix+'mastery-v1',[])
 for(const id of ids){
  const n=Number(read(prefix+counts[id]+'-v1',0))
  lessonTasks(id).forEach((t,i)=>{
   const prior=t.id==='trial'?Array.isArray(mastered)&&mastered.includes(id):
    (Array.isArray(done)&&done.includes(id))||(counts[id]&&i<n)
   if(prior&&!draft(t).restart&&!draft(t).completed)legacy[t.key]=true
  })
 }
 function snapshot(){
  const records={}
  for(const t of list){
   const r=draft(t)
   records[t.key]={...r,restart:!!r.restart,completed:!!(r.completed||legacy[t.key])}
  }
  return {version:2,course:'code-mystery-I',records,first:storage.getItem(firstKey),...JSON.parse(JSON.stringify(nav))}
 }
 function remember(id,p){
  nav.positions[id]={...p}
  nav.last=id
  storage.setItem(storageKey,JSON.stringify(nav))
 }
 function apply(data,affected){
  validateBackup(data)
  const {positions,last,records,first}=data
  const old=read(prefix+'achievements-v1',[])
  const result=totals(records,Array.isArray(old)?old:[])
  const changes=[[storageKey,JSON.stringify({positions,last})],[firstKey,first]]
  for(const k of ['done','mastered','achievements']){
   const key={done:'progress',mastered:'mastery',achievements:'achievements'}[k]
   changes.push([prefix+key+'-v1',JSON.stringify(result[k])])
  }
  for(const [id,key] of Object.entries(counts))changes.push([prefix+key+'-v1',String(result.stages[id])])
  // Preserve partial progress inherited from versions without per-task records.
  for(const t of list.filter(t=>legacy[t.key]&&!affected.includes(t)&&affected.some(other=>other.lesson===t.lesson))){
   changes.push([prefix+'solutions-v1/'+t.key,JSON.stringify(records[t.key])])
  }
  for(const t of affected) changes.push([prefix+'solutions-v1/'+t.key,JSON.stringify(records[t.key])])
  writeBatch(storage,changes)
  for(const t of affected){delete legacy[t.key];replaceDraft(t,records[t.key])}
  nav.last=last
  nav.positions=positions
  return result
 }
 function reset(scope,task,erase){
  const data=snapshot()
  const affected=scope==='chapter'?list:scope==='lesson'?lessonTasks(task.lesson):[task]
  if(scope==='chapter'){data.positions={};data.last=null;data.first='done'}
  if(scope==='lesson'){
   delete data.positions[task.lesson]
   if(data.last===task.lesson)data.last=null
  }
  for(const t of affected){
   const r=data.records[t.key]
   Object.assign(r,{completed:false,restart:true,hint:0,attempts:0,updated:new Date().toISOString()})
   if(erase)r.text=''
  }
  return apply(data,affected)
 }
 return {nav,remember,snapshot,reset,restore:data=>apply(data,list),
  sync:()=>apply(snapshot(),[]),complete:t=>!!(draft(t).completed||legacy[t.key])}
}
