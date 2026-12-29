<script setup>
import { ref, computed, onBeforeUnmount } from 'vue'
import {feedExamples,feedGoal} from './feedExamples.js'
import { stages, theory, quiz, checkSanctuary } from './sanctuary.js'
const props = defineProps({marks:Array,count:Number})
const emit = defineEmits(['advance','repeat','close','pixel-state','repeat-theory'])
const stage = computed(()=>stages[props.count])
const code=ref(''), busy=ref(false), message=ref('')

const answers=ref([]), graded=ref(false)
import {channelVolume} from './audioSettings.js'
const pets=ref([{name:'Роса',energy:2},{name:'Свет',energy:8},{name:'Уголёк',energy:3}])
const selected=ref(0), name=ref(''), step=ref(-1), trace=ref(''), total=ref(0)
let timer, live=true
function speak(text){
 if(!window.speechSynthesis||!channelVolume('voice'))return
 speechSynthesis.cancel()
 const voice=new SpeechSynthesisUtterance(text)
 voice.lang='ru-RU'
 voice.voice=speechSynthesis.getVoices().find(v=>v.name.includes('Irina'))||null
 voice.volume=channelVolume('voice')
 speechSynthesis.speak(voice)
}
function select(i){
 clearTimeout(timer)
 selected.value=i
 step.value=-1
 trace.value=''
}
function feed(){
 const i=selected.value
 select(i)
 const p=pets.value[i]
 trace.value='park['+i+'].energy++  // '+p.energy+' → '+(++p.energy)
}
function add(){
 if(!name.value.trim())return
 const p={name:name.value.trim(),energy:4}
 select(pets.value.length)
 pets.value.push(p)
 trace.value='park.push('+JSON.stringify(p)+')\npark.length // '+selected.value+' → '+pets.value.length
 name.value=''
}
function next(auto){
 clearTimeout(timer)
 if(step.value===pets.value.length-1)step.value=-1
 if(step.value<0)total.value=0
 selected.value=++step.value
 const energy=pets.value[step.value].energy
 if(energy<4)total.value++
 trace.value='i = '+step.value+' · '+energy+' < 4 → '+(energy<4?'да':'нет')+' · найдено '+total.value
 if(auto&&step.value<pets.value.length-1)timer=setTimeout(()=>next(true),1600)
}

async function check(){
  if(busy.value||!stage.value)return
  busy.value=true
  emit('pixel-state','thinking')
  const error=await checkSanctuary(props.count,code.value)
  if(!live)return
  session.value.checked(!error)
  busy.value=false
  if(error){
    if(props.count!==2)message.value=error
    emit('pixel-state','error')
    return
  }
  message.value='Отлично, Кира! Страница №'+(props.count+1)+' восстановлена!'; speak(props.count===5?'Кира, бестиарий восстановлен! Ты настоящий хранитель!':message.value)
  emit('pixel-state','success')
  emit('advance')
}
onBeforeUnmount(()=>{window.speechSynthesis?.cancel();live=false;clearTimeout(timer);emit('pixel-state','idle')})
import StudyHelp from './StudyHelp.vue'
import DraftTools from './DraftTools.vue'
import {useDraft} from './drafts.js'
const session=useDraft(code,()=>'creature-sanctuary',()=>props.count)
import {watch as watchDraft} from 'vue'
watchDraft(code,()=>{message.value=''},{flush:'sync'})
</script>
<template>
<section class="tower">
  <div class="drive" :class="{awake:!stage}">
    <span v-for="i in 6" :key="i" :class="{live:marks[i-1]}">📖</span>
    <strong>{{ marks.filter(Boolean).length }}/6 · {{ Math.round(marks.filter(Boolean).length*100/6) }}%</strong>
  </div>
  <template v-if="stage">
<details><summary>📚 Семь страниц теории</summary>
<article v-for="[title,text,sample,why] in theory" :key="title"><h3>{{title}}</h3>{{text}}<pre>{{sample}}</pre>{{why}}</article></details>
<details :open="count!==2"><summary>{{count===2?'Тренажёр с другими питомцами':'Исследуй заповедник'}}</summary>
<div class="residents"><button v-for="(p,i) in pets" :key="i" :aria-pressed="selected===i" @click="select(i)">{{['🦄','🐲','🐦‍🔥'][i]||'🦊'}} {{p.name}} · ⚡{{p.energy}}</button></div>
<pre>const park = [<span v-for="(p,i) in pets" :class="{active:selected===i}" :key="i">  {{JSON.stringify(p)}}{{i+1===pets.length?'':','}} // индекс {{i}}</span>]</pre>
<button @click="feed">Покормить {{pets[selected].name}}</button>
<form @submit.prevent="add"><input aria-label="Имя" placeholder="Имя новичка" v-model="name" maxlength="16" required><button :disabled="pets.length>=8">Добавить</button></form>
<pre>let found = 0
for(let i=0; i&lt;park.length; i++){
  if(park[i].energy &lt; 4) found++
}</pre>
<button @click="next(false)">Шаг</button><button @click="next(true)">▶ Обход</button>
<pre aria-live="polite">{{trace || 'Выбери карточку или начни обход'}}</pre></details>
    <button class="muted" @click="emit('repeat')">Повторить фильм</button>
    <h3>{{count+1}}. {{stage[0]}}</h3>
    <p>Исходные данные · {{count>0&&count<5?"уже в памяти":"для чтения"}}</p>
    <pre class="source">{{stage[1]}}</pre>
    <p>{{stage[2]}}</p>
    <div v-if="count===2" class="feed">
      <strong>Одна порция для первого в очереди</strong>
      <p>Посмотри, как одно и то же правило работает в двух очередях.</p>
      <div class="examples">
        <article v-for="(pair,i) in feedExamples" :key="i">
          <b>Пример {{i+1}}</b>
          <div>{{i?'Первый':'Пух'}} · {{pair[0]}} + 3 → {{feedGoal(pair)[0]}}</div>
          <div>{{i?'Второй':'Мая'}} · {{pair[1]}} → {{pair[1]}} без изменений</div>
        </article>
      </div>
      <p>Во второй очереди у второго питомца 0. Он всё равно ждёт своей очереди. Список может быть длиннее, а имена могут меняться.</p>
      <details><summary>Как выбрать одну карточку?</summary>
        <p>В массиве отсчёт начинается с нуля. Например, в списке книг <code>books[0]</code> — первая книга, а <code>books[0].pages</code> — число её страниц.</p>
        <p>В этой задаче достаточно изменить одно поле. Цикл и проверка запаса энергии не нужны.</p>
      </details>
      <p>Массив уже создан. Напиши только команду кормления. Сохрани имена и порядок карточек.</p>
    </div>
    <p class="note" v-if="session && count!==2">{{session.task.example}}</p><StudyHelp v-if="session" :task="session.task"/><label for="sanctuary-code">Твой код на JavaScript</label>
    <textarea id="sanctuary-code" v-model="code" maxlength="2000" :disabled="busy" spellcheck="false"></textarea><DraftTools :session="session" :busy="busy" :code="code" @repeat-theory="emit(&quot;repeat-theory&quot;)" @pixel-state="emit(&quot;pixel-state&quot;, $event)"/>
    <p v-if="message" role="status">🐉 {{message}}</p>
    <button class="verify" :disabled="busy" @click="check">{{busy?'Проверяю…':count===2?'Проверить кормление':'Восстановить страницу'}}</button>

  </template>
  <template v-else>
    <h3>✦ 🐲 🦄 Бестиарий восстановлен!</h3>
    <p>Достижение «Хранитель волшебных существ» · 225 XP за первое прохождение.</p>
<p>Индекс выбирает карточку, ключ — поле. push расширяет список. Цикл обходит жителей, функция возвращает итог.</p>
    <fieldset v-for="(q,i) in quiz" :key="i">
      <legend>{{q[0]}}</legend>
      <label v-for="j in 2" :key="j"><input type="radio" :name="'tower-'+i" :value="j-1" v-model="answers[i]">{{q[j]}}</label>
      <small v-if="graded">{{answers[i]===q[3]?'Верно!':'Вспомни пример на стенде и попробуй ещё раз.'}}</small>
    </fieldset>
    <button @click="graded=true">Проверить ответы</button>
    <button class="muted" @click="emit('close')">В Академию</button>
  </template>
</section>
</template>
<style scoped>
.examples{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(205px,100%),1fr));gap:10px}
.feed p{margin:6px 0}.feed .examples article{margin:0;padding:10px 14px}
.feed code{color:#ffe7a4}
.tower{line-height:1.55}.drive,.tower article,.tower fieldset{background:linear-gradient(130deg,#23214a,#0c2334);padding:16px;border:1px solid #52668e;border-radius:16px;margin:12px 0}
.drive{display:flex;align-items:center;justify-content:space-around;flex-wrap:wrap}
.drive span{font-size:27px;filter:grayscale(1);opacity:.35}.drive .live{opacity:1;filter:none;text-shadow:0 0 12px #ec9846}
.awake{box-shadow:0 0 22px #35f5df88 inset;animation:pulse 1.4s ease-out}
.tower button{margin:3px;padding:9px 12px}
.tower pre{padding:10px;background:#0d1023;color:#b8f5d2;border-radius:9px;white-space:pre-wrap;overflow-wrap:anywhere}
.tower .source{color:#ffe7a4}.tower label,.tower pre span{display:block}.tower input[type=range],progress{width:100%;accent-color:#5ce8d1}.tower input[type=radio]{width:auto;margin-right:8px}
.tower b,.tower output,.tower small{color:#78f3ed}.tower em{color:#ffcb77}.moving>*{animation:pulse .8s ease-out}

@keyframes pulse{from{transform:translateX(-20px);opacity:.2}}
.residents{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(150px,100%),1fr))}.active,.residents [aria-pressed=true]{background:#356859;color:white}.tower{overflow-wrap:anywhere;min-width:0}.tower input,.tower textarea{max-width:100%;box-sizing:border-box}.tower summary{cursor:pointer;padding:12px;color:#ffdb91}.awake{animation:pulse 1s 3}</style>
