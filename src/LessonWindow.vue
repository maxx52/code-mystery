<script setup>
import {computed,ref,watch,nextTick,onMounted,onBeforeUnmount} from 'vue'
import {lessonTasks} from './tasks.js'
import {draft} from './drafts.js'
import {initial,pagesFor} from './courseState.js'
import FirstSteps from './FirstSteps.vue'
import LessonMovie from './LessonMovie.vue'
import Rehearsal from './Rehearsal.vue'
import LoopPractice from './LoopPractice.vue'
import WhilePractice from './WhilePractice.vue'
import ArrayPractice from './ArrayPractice.vue'
import AlchemyPractice from './AlchemyPractice.vue'
import RunicHallPractice from './RunicHallPractice.vue'
import SanctuaryPractice from './SanctuaryPractice.vue'
import TowerPractice from './TowerPractice.vue'
import LibraryPractice from './LibraryPractice.vue'
const props=defineProps({quest:Object,course:Object,opening:Object,globalIntro:Boolean})
const emit=defineEmits(['book','close','sync','reset','pixel'])
const id=props.quest.id, tasks=lessonTasks(id), pages=pagesFor(id)
const practice={loops:LoopPractice,while:WhilePractice,arrays:ArrayPractice,alchemy:AlchemyPractice,
 functions:RunicHallPractice,'creature-sanctuary':SanctuaryPractice,'function-parameters':TowerPractice,'magic-library':LibraryPractice}[id]
const primerReader=ref()
const pos=ref({...initial(),...props.opening})
const task=computed(()=>tasks[pos.value.index])
const theory=computed(()=>pos.value.section==='theory')
const review=computed(()=>pos.value.section==='review')
const movie=ref(false),list=ref(false),body=ref(),box=ref(),sound=ref(),notice=ref('')
const solved=t=>props.course.complete(t)
const full=computed(()=>tasks.every(solved))
const title=(p)=>p[id==='portal'?0:1]
const label=computed(()=>theory.value?(pos.value.page+1)+' из '+pages.length:review.value?'Итоги':(pos.value.index+1)+' из '+tasks.length)
function remember(){
 if(!props.globalIntro)try{props.course.remember(id,pos.value)}catch{notice.value='Не удалось сохранить позицию.'}
}
onMounted(()=>{box.value.showModal();remember()})
function windowPause(){window.speechSynthesis?.pause()}
function windowResume(){window.speechSynthesis?.resume()}
function stop(){sound.value?.pause?.();window.speechSynthesis?.cancel()}
onBeforeUnmount(()=>{stop();box.value.close()})
watch([pos,movie,list],()=>{stop();nextTick(()=>{if(body.value){body.value.scrollTop=0;body.value.focus({preventScroll:true})}})})
function go(section,n){
 list.value=false;movie.value=false;notice.value=''
 pos.value={...pos.value,section,...(section==='theory'?{page:n??pos.value.page}:section==='practice'?{index:n??pos.value.index}:{})}
 remember()
}
function step(d){
 const {page,index}=pos.value
 if(theory.value){
  if(page+d<0)return
  if(page+d===pages.length)return props.globalIntro?emit('close'):go('practice')
  return go('theory',page+d)
 }
 if(review.value)return d>0?emit('book'):go('practice')
 if(index+d<0)return go('theory')
 if(index+d===tasks.length)return go('review')
 go('practice',index+d)
}
function advance(){
 if(!solved(task.value))return
 if(pos.value.index<tasks.length-1)step(1)
 else go('review')
}
function leave(){
 if(movie.value)movie.value=false
 else if(list.value)list.value=false
 else emit('close')
}
watch(()=>draft(task.value), (current,old)=>{
 if(current.task===old.task&&current.attempts>old.attempts&&current.completed)emit('sync')
},{flush:'sync'})
</script>
<template>
<dialog class="reader" ref="box" @cancel.prevent="leave" @wheel.stop @pointerdown.stop @keydown.stop>
 <div class="reader-top">
  <div class="row"><strong>{{globalIntro?'Введение в игру':quest.name}}</strong>
    <button @click="emit('book')">В книгу</button><button aria-label="Закрыть" @click="leave">✕</button>
  </div>
  <div class="row" v-if="globalIntro">
   <button @click="go('theory',0)">С начала</button>
   <button @click="primerReader?.speak()">Начать просмотр</button>
   <button @click="windowPause">Пауза</button>
   <button @click="windowResume">Продолжить</button>
   <button @click="stop">Без звука</button>
   <button @click="leave">Пропустить вступление</button>
  </div>
  <div class="row" v-if="!globalIntro&&!movie">
   <button v-for="(name,key) in {theory:'Теория',practice:'Практика',review:'Закрепление'}" :key="key" :aria-pressed="!list&&pos.section===key" @click="go(key)">{{name}}</button>
   <button @click="movie=true;list=false">Посмотреть вступление</button>
  </div>
 </div>
 <div class="reading" ref="body" tabindex="-1">
  <p v-if="notice" role="alert">{{notice}}</p>
  <LessonMovie v-if="movie" ref="sound" :id="id" @finish="movie=false" @pixel-state="emit('pixel',$event)"/>
  <template v-else-if="list">
   <h2>Оглавление</h2>
   <button @click="go('theory',0)">В начало теории</button>
   <button v-for="(page,i) in pages" :key="i" class="entry" @click="go('theory',i)">{{i+1}}. {{title(page)}}</button>
   <template v-if="!globalIntro"><h3>Задания</h3>
   <button class="entry" v-for="(t,i) in tasks" :key="t.key" @click="go('practice',i)">{{solved(t)?'✓ ':''}}{{i+1}}. {{t.title}}</button></template>
  </template>
  <template v-else-if="theory">
   <FirstSteps ref="primerReader" v-if="id==='portal'" :page="pos.page" :key="pos.page"/>
   <LessonMovie v-else ref="sound" :id="id" :page="pos.page" reading @pixel-state="emit('pixel',$event)"/>
  </template>
  <template v-else-if="review">
   <h2>{{full?'Все задания пройдены':'Проверь себя'}}</h2>
   <p>{{tasks.filter(solved).length}} из {{tasks.length}} · Повторение не приносит дополнительных XP.</p>
   <button class="entry" v-for="(t,i) in tasks" :key="t.key" @click="go('practice',i)">{{solved(t)?'✓ Повторить':'Открыть'}} · {{t.title}}</button>
   <component v-if="full&&practice&&!['loops','while'].includes(id)" :is="practice" :marks="tasks.map(solved)" :count="tasks.length" @repeat="movie=true" @close="emit('book')"/>
  </template>
  <template v-else>
   <label>Задание <select aria-label="Выбрать задание" :value="pos.index" @change="go('practice',Number($event.target.value))">
    <option v-for="(t,i) in tasks" :key="t.key" :value="i">{{solved(t)?'✓ ':''}}{{i+1}}. {{t.title}}</option>
   </select></label>
   <p v-if="solved(task)" role="status">✓ Задание пройдено. Можно повторить.</p>
   <component v-if="practice" :is="practice" :marks="tasks.map(solved)" :key="task.key" :count="pos.index" @advance="advance" @repeat="movie=true" @repeat-theory="go('theory')" @close="emit('book')" @pixel-state="emit('pixel',$event)"/>
   <template v-else>
    <h3>{{task.title}}</h3><p>{{task.instruction}}</p><p>{{task.example}}</p>
    <Rehearsal exercise :task="task" :key="task.key" @solved="advance" @repeat-theory="go('theory')" @repeat="movie=true"/>
   </template>
  </template>
 </div>
 <div class="row reader-nav">
  <template v-if="movie"><button @click="movie=false">Вернуться к уроку</button><button @click="movie=false">Пропустить вступление</button></template>
  <template v-else>
   <button @click="step(-1)" :disabled="theory&&pos.page===0">Назад</button>
   <button @click="list=!list">{{list?'Вернуться':'Оглавление'}}</button>
   <span aria-live="polite">{{label}}</span>
   <button v-if="!globalIntro" @click="stop();emit('reset',task)">Сброс</button>
   <button class="forward" @click="step(1)">{{review?'В книгу':globalIntro&&pos.page===pages.length-1?'Закрыть':'Далее'}}</button>
  </template>
 </div>
</dialog>
</template>
<style scoped>
.reader{position:fixed;inset:0;margin:auto;padding:0;width:min(820px,100vw);height:min(920px,96dvh);max-height:100dvh;max-width:100vw;border:1px solid #625693;border-radius:20px;background:#1a1730;color:#faf7ff;overflow:hidden}
.reader[open]{display:grid;grid-template-rows:auto minmax(0,1fr) auto}
.reader::backdrop{background:#09081bd9}
.row{display:flex;align-items:center;gap:6px;flex-wrap:wrap}
.reader-top,.reader-nav{padding:10px 16px;background:#282240}
.row+.row{margin-top:7px}.row strong{flex:1;min-width:0}
.row button,.entry{padding:8px 11px;background:#40365f;min-height:36px}
.row button[aria-pressed=true],.row .forward{background:#83eed6;color:#122539}
.reader-nav{justify-content:space-between;border-top:1px solid #564873}
.reading{min-height:0;min-width:0;overflow:auto;overscroll-behavior:contain;padding:clamp(12px,3vw,30px);overflow-wrap:anywhere;outline:none;line-height:1.55}
.reading :deep(textarea){display:block;width:100%;min-height:160px;background:#100e23;color:#c5f8e6;border:1px solid #7565a3;border-radius:10px;padding:12px;font:17px/1.5 monospace}
.reading :deep(pre){white-space:pre-wrap;overflow-wrap:anywhere}
.reading select,.entry{display:block;width:100%;text-align:left;margin:6px 0;padding:10px;color:white;background:#382f55;border-radius:9px;font:inherit}
.reading :deep(p){margin:8px 0}
@media(max-height:620px),(max-width:700px){.reader{height:100dvh;border-radius:0}.reader-top,.reader-nav{padding:5px 8px}.row button{padding:6px 8px}.row{gap:4px}.row+.row{margin-top:4px}}
</style>
