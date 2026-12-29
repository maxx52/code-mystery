<script setup>
import {computed,ref,watch,onBeforeUnmount,nextTick} from 'vue'
import {libraryId,stages,theory,given,quiz} from './magicLibrary.js'
import {validateLibrary} from './libraryCheck.js'
import {useDraft} from './drafts.js'
import StudyHelp from './StudyHelp.vue'
import DraftTools from './DraftTools.vue'
import {channelVolume} from './audioSettings.js'
const props=defineProps({marks:Array,count:Number})
const emit=defineEmits(['advance','repeat','pixel-state','close'])
const stage=computed(()=>stages[props.count])
const code=ref(''),busy=ref(false)
const session=useDraft(code,()=>libraryId,()=>props.count)
const page=ref(0),mode=ref('find'),limit=ref(5),choice=ref(0),step=ref(0)
const answers=ref([]),graded=ref(false),panel=ref(null),task=ref(null)
const samples=[{name:'Мак',height:3},{name:'Ирис',height:6},{name:'Лён',height:8}]
const methods=['find','filter','map','reduce']
const cards=computed(()=>mode.value==='reduce'?samples.map(x=>x.height):samples)
const pass=x=>x.height>=limit.value
const transform=x=>[x.name,x.height*2,{name:x.name,height:x.height+1}][choice.value]
const seen=computed(()=>samples.slice(0,step.value))
const total=computed(()=>seen.value.reduce((n,x)=>n+x.height,0))
const finished=computed(()=>step.value===samples.length||mode.value==='find'&&seen.value.some(pass))
const output=computed(()=>{
 if(mode.value==='find')return seen.value.find(pass)??(finished.value?'undefined':'Идёт поиск')
 if(mode.value==='filter')return seen.value.filter(pass)
 if(mode.value==='map')return seen.value.map(transform)
 return total.value
})
let timer,live=true
function reset(){clearTimeout(timer);step.value=0}
function next(auto=false){
 clearTimeout(timer)
 if(finished.value)return
 step.value++
 if(auto&&!finished.value)timer=setTimeout(()=>next(true),1400)
}
watch([mode,limit,choice],reset)
function read(i){
 page.value=i
 if(i>=2&&i<=5)mode.value=methods[i-2]
 panel.value.open=true
 panel.value.scrollIntoView({block:'start'})
}
async function check(){
 if(busy.value||!stage.value)return
 busy.value=true
 emit('pixel-state','thinking')
 const ok=await validateLibrary(props.count,code.value)
 if(!live)return
 await session.value.checked(ok)
 busy.value=false
 if(!live)return
 if(!ok){
   emit('pixel-state','error')
   task.value?.querySelector('.draft-tools')?.scrollIntoView({block:'center'})
   return
 }
 if(props.count===5&&window.speechSynthesis&&channelVolume('voice')){
   const voice=new SpeechSynthesisUtterance('Кира, все шесть печатей сияют! Ты теперь Хранитель знаний!')
   voice.lang='ru-RU'
   voice.volume=channelVolume('voice')
   speechSynthesis.speak(voice)
 }
 emit('pixel-state','success')
 emit('advance')
 await nextTick()
 task.value?.scrollIntoView()
}
onBeforeUnmount(()=>{live=false;clearTimeout(timer)})
</script>
<template>
<section class="archive">
 <div class="seals" :class="{complete:!stage}"><span v-for="i in 6" :key="i" :class="{lit:marks[i-1]}">{{marks[i-1]?'✦':'◇'}}</span> {{marks.filter(Boolean).length}} / 6</div>
 <details ref="panel" :open="count===0" v-if="stage">
  <summary>📚 Учебник и тренажёр · 7 глав</summary>
  <div class="tabs"><button class="muted" v-for="([title],i) in theory" :key="title" @click="read(i)" :aria-pressed="page===i">{{i+1}} · {{title.split(' · ')[0]}}</button></div>
  <article><h3>{{page+1}}. {{theory[page][0]}}</h3>
   <p>{{theory[page][1]}}</p><pre>{{theory[page][2]}}</pre><p>{{theory[page][3]}}</p>
   <button v-if="page<6" @click="read(page+1)">Дальше →</button>
   <button class="muted" @click="panel.open=false;task.scrollIntoView()">К печати ↓</button>
  </article>
  <h3>Тренажёр · сад Академии</h3>
  <div class="tabs"><button v-for="m in methods" :key="m" @click="mode=m" :aria-pressed="m===mode">{{m}}</button></div>
  <label v-if="mode==='find'||mode==='filter'">Высота не меньше {{limit}} <input type="range" min="1" max="10" v-model.number="limit"></label>
  <select v-if="mode==='map'" v-model="choice" aria-label="Что получить"><option v-for="(v,i) in ['Название','Удвоенную высоту','Новую карточку с высотой на 1 больше']" :value="i" :key="v">{{v}}</option></select>
  <p>Исходный список {{mode==='reduce'?'· высоты цветов':'· name — имя, height — высота'}}</p>
  <div class="cards"><div v-for="(item,i) in cards" :key="i" :class="{current:i===step-1,match:i<step&&(['map','reduce'].includes(mode)||pass(item))}">{{JSON.stringify(item)}}<strong v-if="mode==='map'&&i<step"> → {{JSON.stringify(transform(item))}}</strong></div></div>
  <p v-if="mode==='reduce'&&step">Было {{total-cards[step-1]}} + берём {{cards[step-1]}} → стало {{total}}</p>
  <pre aria-live="polite">{{finished?'Ответ':'Сейчас'}} · {{typeof output==='string'?output:JSON.stringify(output)}}</pre>
  <button @click="next()" :disabled="finished">Один шаг</button><button @click="next(true)" :disabled="finished">▶ Авто</button><button @click="reset">Сброс</button>
 </details>
 <div ref="task">
 <template v-if="stage">
  <h3>{{count+1}}. {{stage.title}}</h3><p>{{stage.goal}}</p>
  <button class="muted" @click="read(stage.block)">↗ Учебник · {{theory[stage.block][0]}}</button>
  <p>{{stage.start}}</p><pre>{{count===5?given.slice(14):given}}</pre>
  <p>{{stage.rule}}</p><ol><li v-for="line in stage.steps" :key="line">{{line}}</li></ol>
  <strong>Что должно получиться на примере</strong><pre>{{stage.example}}</pre>
  <StudyHelp v-if="session" :task="session.task"/><label for="library-code">Твой JavaScript</label>
  <textarea id="library-code" v-model="code" :disabled="busy" maxlength="2000" spellcheck="false"></textarea>
  <DraftTools :session="session" :busy="busy" :code="code" @repeat-theory="emit(&quot;repeat-theory&quot;)" @pixel-state="emit(&quot;pixel-state&quot;, $event)"/>
  <button :disabled="busy" @click="check">{{busy?'Проверяю…':'Зажечь печать'}}</button>
  <button class="muted" @click="emit('repeat')">Повторить вступление</button>
 </template>
 <template v-else>
  <h3>📖 Кира, ты — Хранитель знаний!</h3><p>Все шесть печатей сияют. Книга открылась! Награда за урок · 250 XP.</p>
  <pre>{{theory[6][2]}}</pre><h3>Проверь себя</h3>
  <fieldset v-for="([question,a,b,right],i) in quiz" :key="question"><legend>{{question}}</legend>
    <button v-for="(v,j) in [a,b]" class="muted" :key="v" :aria-pressed="answers[i]===j" @click="answers[i]=j;graded=false">{{v}}</button>
    <p v-if="graded">{{answers[i]===right?'Верно!':theory[[2,3,4,5,1,6][i]][3]}}</p>
  </fieldset><button @click="graded=true">Проверить ответы</button>
 </template>
 </div>
 <button class="muted" @click="emit('close')">В Академию</button>
</section>
</template>
<style scoped>
.archive{line-height:1.55;overflow-wrap:anywhere;min-width:0}
.archive pre,.archive article,.archive details,.archive fieldset{padding:12px;background:#12132b;border:1px solid #49416e;border-radius:14px;min-width:0;white-space:pre-wrap;margin:10px 0}
.archive pre{color:#a7f6de;overflow:auto;line-height:1.45}
.archive button,.archive select{margin:4px;max-width:96%;white-space:normal;padding:9px 13px}
.archive summary{cursor:pointer;color:#ffe1a3}
.archive [aria-pressed=true],.current{outline:2px solid #ffdc8a}
.cards,.tabs,.seals{display:flex;flex-wrap:wrap;gap:6px}
.cards>div{flex:1 1 120px;padding:8px;border-radius:10px;background:#35324f}
.cards .match{background:#215552}
.seals{align-items:center;color:#bbb1dc;justify-content:center;padding:12px;background:radial-gradient(ellipse,#4a2965,transparent)}
.seals span{font-size:1.7rem}
.lit{color:#ffdc8a;text-shadow:0 0 14px gold}
.complete .lit{animation:pulse 2s infinite alternate}
@keyframes pulse{to{transform:translateY(-5px)}}
</style>