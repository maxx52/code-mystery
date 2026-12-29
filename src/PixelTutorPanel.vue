<script setup>
import {computed,ref,watch,onBeforeUnmount} from 'vue'
import {analyzeDraft,tutorAnswer,PIXEL_LEVELS} from './pixelTutor.js'
import {channelVolume} from './audioSettings.js'

const props=defineProps({code:String,task:Object,open:Boolean})
const emit=defineEmits(['close','repeat-theory','pixel-state','log'])
const level=ref('simple')
const open=ref(props.open!==false)
const answer=ref(null)
const storageKey=computed(()=>props.task?.key?'code-mystery-pixel-v1/'+props.task.key:null)
try{
  if(storageKey.value){
    const saved=JSON.parse(localStorage.getItem(storageKey.value)||'null')
    if(saved?.level&&PIXEL_LEVELS.some(x=>x.id===saved.level))level.value=saved.level
  }
}catch{}
watch(level,value=>{try{if(storageKey.value)localStorage.setItem(storageKey.value,JSON.stringify({level:value}))}catch{}})
watch(storageKey,(key,old)=>{if(key===old)return;try{const saved=JSON.parse(localStorage.getItem(key)||'null');if(saved?.level&&PIXEL_LEVELS.some(x=>x.id===saved.level))level.value=saved.level}catch{}})
const stepIndex=ref(-1)
const steps=ref([])
const analysis=computed(()=>analyzeDraft(props.code||''))
const current=computed(()=>steps.value[stepIndex.value]||null)
let timer=null

watch(()=>props.open,v=>{open.value=v!==false})
watch(()=>props.code,()=>{
  stepIndex.value=-1
  steps.value=[]
  answer.value=null
})

function ask(action){
  answer.value=tutorAnswer(action,props.code||'',props.task,level.value)
  emit('pixel-state',action==='error'||action==='analyze'?'thinking':'explain')
  emit('log',{action,level:level.value,task:props.task?.key||null})
}

function makeSteps(){
  const source=analysis.value
  if(source.status!=='parsed')return []
  const snapshots=[]
  const variables={}
  let changes=[]
  for(const line of source.lines){
    const text=line.text.trim()
    if(!text||text.startsWith('//'))continue
    const declared=source.variables.find(v=>v.line===line.line)
    if(declared){
      variables[declared.name]=declared.known?declared.value:'неизвестно'
      changes=[declared.name+' получает '+(declared.known?JSON.stringify(declared.value):'неизвестно')]
    } else if(source.members.some(m=>m.line===line.line)) {
      changes=['Проверяется изменение свойства или элемента массива']
    } else if(source.calls.some(c=>c.line===line.line)) {
      changes=['Вызывается команда '+source.calls.find(c=>c.line===line.line).name]
    } else if(source.returns.some(r=>r.line===line.line)) {
      changes=['Возвращается значение '+source.returns.find(r=>r.line===line.line).value]
    } else if(source.conditions.some(c=>c.line===line.line)) {
      changes=['Проверяется условие — точный ответ требует исходных данных']
    } else if(source.loops.some(l=>l.line===line.line)) {
      changes=['Начинается цикл — точное число шагов известно только при выполнении условия']
    } else {
      changes=['Без известных изменений значения']
    }
    snapshots.push({line:line.line,text:line.text,variables:{...variables},changes:[...changes],limit:source.status==='parsed'})
  }
  return snapshots
}

function start(){
  clearInterval(timer)
  steps.value=makeSteps()
  stepIndex.value=steps.value.length?0:-1
  emit('pixel-state','thinking')
}
function next(){if(stepIndex.value<steps.value.length-1)stepIndex.value++}
function previous(){if(stepIndex.value>0)stepIndex.value--}
function pause(){clearInterval(timer);emit('pixel-state','idle')}
function restart(){clearInterval(timer);start()}
function play(){
  clearInterval(timer)
  if(!steps.value.length)start()
  emit('pixel-state','speaking')
  timer=setInterval(()=>{
    if(stepIndex.value<steps.value.length-1)next()
    else pause()
  },900)
}

const speechText=computed(()=>{
  if(answer.value?.body) return answer.value.title+' '+answer.value.body
  if(current.value) return `Строка ${current.value.line}. ${current.value.text}. Изменения: ${current.value.changes.join('; ')}.`
  return 'Пиксель готов объяснить твою программу.'
})

function speak(){
  if(!('speechSynthesis' in window)||!('SpeechSynthesisUtterance' in window)||!channelVolume('voice'))return
  window.speechSynthesis.cancel()
  const voice=new SpeechSynthesisUtterance(speechText.value)
  voice.lang='ru-RU'
  voice.volume=channelVolume('voice')
  voice.onend=()=>emit('pixel-state','idle')
  window.speechSynthesis.speak(voice)
}
function stopSpeech(){if('speechSynthesis' in window)window.speechSynthesis.cancel();emit('pixel-state','idle')}

onBeforeUnmount(()=>{clearInterval(timer);stopSpeech()})
</script>

<template>
<section v-if="open" class="pixel-tutor" aria-label="Помощь Пикселя">
  <header><strong>🐉 Помощь Пикселя</strong><button class="muted" type="button" @click="open=false;emit('close')" aria-label="Закрыть помощь Пикселя">✕</button></header>
  <div class="pixel-actions" aria-label="Действия помощника">
    <button type="button" @click="ask('ununderstand')">Я не понимаю задание</button>
    <button type="button" @click="ask('simpler')">Объясни проще</button>
    <button type="button" @click="ask('right')">Что я сделал правильно?</button>
    <button type="button" @click="ask('error')">Где моя ошибка?</button>
    <button type="button" @click="ask('analyze')">Разбери мой код</button>
    <button type="button" @click="ask('trace')">Покажи, как работает программа</button>
    <button type="button" @click="ask('example')">Приведи другой пример</button>
    <button type="button" @click="emit('repeat-theory')">Повторить теорию</button>
  </div>
  <fieldset class="levels"><legend>Уровень объяснения</legend>
    <label v-for="item in PIXEL_LEVELS" :key="item.id"><input type="radio" :value="item.id" v-model="level"> {{item.title}}</label>
  </fieldset>

  <article v-if="answer" class="pixel-answer" aria-live="polite">
    <h3>{{answer.title}}</h3><p>{{answer.body}}</p>
    <template v-if="answer.analysis.status==='parsed'">
      <h4>Что Пиксель прочитал в твоём коде</h4>
      <ol><li v-for="line in answer.analysis.lines" :key="line.line"><b>Строка {{line.line}}.</b> {{line.explanation}}</li></ol>
      <p v-if="answer.analysis.undeclared.length" class="miss">Проверь возможные необъявленные имена: {{answer.analysis.undeclared.join(', ')}}.</p>
    </template>
  </article>

  <div class="debugger">
    <h3>Пошаговый учебный режим</h3>
    <div class="debug-controls">
      <button type="button" @click="start">Запустить</button>
      <button type="button" :disabled="stepIndex<0||stepIndex>=steps.length-1" @click="next">Следующий шаг</button>
      <button type="button" :disabled="stepIndex<=0" @click="previous">Предыдущий шаг</button>
      <button type="button" @click="pause">Пауза</button>
      <button type="button" @click="restart">Начать заново</button>
      <button type="button" @click="play">Автозапуск</button>
    </div>
    <div v-if="current" class="snapshot">
      <p><b>Текущая строка {{current.line}}:</b> <code>{{current.text}}</code></p>
      <h4>Снимок переменных</h4>
      <pre v-if="Object.keys(current.variables).length">{{JSON.stringify(current.variables,null,2)}}</pre><p v-else>Переменные ещё не созданы.</p>
      <h4>Изменения</h4><ul><li v-for="change in current.changes" :key="change">{{change}}</li></ul>
    </div>
    <p v-else class="muted-note">Запуск строит только учебные снимки по строкам Acorn. Код не выполняется через eval или Function.</p>
  </div>

  <div class="pixel-speech"><button type="button" @click="speak">🔊 Озвучить объяснение</button><button class="muted" type="button" @click="stopSpeech">■ Остановить</button></div>
</section>
<button v-else type="button" class="pixel-open" @click="open=true" aria-expanded="false">🐉 Помощь Пикселя</button>
</template>

<style scoped>
.pixel-tutor{margin:12px 0;padding:12px;border:1px solid #7565a3;border-radius:14px;background:#17142a;max-height:min(62dvh,520px);overflow:auto;overscroll-behavior:contain}
.pixel-tutor header{display:flex;justify-content:space-between;align-items:center;gap:8px;position:sticky;top:-12px;padding:8px 0;background:#17142a;z-index:2}
.pixel-tutor header button{flex:none}.pixel-actions{display:flex;gap:6px;flex-wrap:wrap}.pixel-actions button{font-size:.82rem;max-width:100%;white-space:normal}
.levels{margin:10px 0;border:1px solid #49416e;border-radius:10px}.levels label{display:inline-block;margin:5px 8px 5px 0}.pixel-answer,.snapshot{background:#100e23;border:1px solid #49416e;border-radius:10px;padding:10px;margin:10px 0}.pixel-answer ol{padding-left:20px}.pixel-answer li{margin:6px 0}.debugger{margin-top:12px}.debug-controls{display:flex;flex-wrap:wrap;gap:5px}.debug-controls button{font-size:.82rem}.snapshot pre{white-space:pre-wrap;overflow-wrap:anywhere}.pixel-speech{display:flex;gap:6px;flex-wrap:wrap}.muted-note{color:#bfb5d7}.pixel-open{margin:8px 0}
@media(max-width:700px){.pixel-tutor{max-height:55dvh}.pixel-actions button,.debug-controls button{min-height:40px}}
</style>
