<script setup>
import { ref, computed, onBeforeUnmount } from 'vue'
import { stages, quiz, checkTower } from './tower.js'
const props = defineProps({marks:Array,count:Number})
const emit = defineEmits(['advance','repeat','close','pixel-state','repeat-theory'])
const stage = computed(()=>stages[props.count])
const code=ref(''), busy=ref(false), message=ref('')

const tab=ref(0), energy=ref(4), factor=ref(3), output=ref(null), step=ref(-1)
const answers=ref([]), graded=ref(false)
const tabs=['Усилитель','Передача данных','Путь return','Вывод и результат']
const lines=['function next(n) {','  const value = n + 1','  return value','  console.log("Пропуск")','}', 'const answer = next(6)', 'console.log(answer)']
const route=[5,1,2,5,6]
const story=['Вызов передаёт 6 параметру n.','Получилось 7. Оно пока внутри функции.','return отдаёт 7. Следующая строка тела не запустится.','Вызов заменяется числом 7. Оно попадает в answer.','Теперь в консоли появится 7.']
let timer, live=true
function select(i){
  clearTimeout(timer)
  tab.value=i
  step.value=-1
  output.value=null
}
function amplify(source, gain){return source*gain}
function launch(){
  const result=amplify(energy.value,factor.value)
  step.value=0
  output.value=null
  emit('pixel-state','explain')
  function advance(){
    if(tab.value===2 && step.value<route.length-1){
      step.value++
      timer=setTimeout(advance,1300)
    }else{
      output.value=result
      emit('pixel-state','idle')
    }
  }
  timer=setTimeout(advance,tab.value===2?1300:750)
}

async function check(){
  if(busy.value||!stage.value)return
  busy.value=true
  emit('pixel-state','thinking')
  const error=await checkTower(props.count,code.value)
  if(!live)return
  session.value.checked(!error)
  busy.value=false
  if(error){
    message.value=error
    emit('pixel-state','error')
    return
  }
  message.value='Механизм №'+(props.count+1)+' заработал!'
  emit('pixel-state','success')
  emit('advance')
}
onBeforeUnmount(()=>{live=false;clearTimeout(timer);emit('pixel-state','idle')})
import StudyHelp from './StudyHelp.vue'
import DraftTools from './DraftTools.vue'
import {useDraft} from './drafts.js'
const session=useDraft(code,()=>'function-parameters',()=>props.count)
import {watch as watchDraft} from 'vue'
watchDraft(code,()=>{message.value=''},{flush:'sync'})
</script>
<template>
<section class="tower">
  <div class="drive" :class="{awake:!stage}">
    <span v-for="i in 6" :key="i" :class="{live:marks[i-1]}">⚙</span>
    <strong>{{ marks.filter(Boolean).length }}/6 · {{ Math.round(marks.filter(Boolean).length*100/6) }}%</strong>
  </div>
  <template v-if="stage">
    <button class="muted" @click="emit('repeat')">Повторить объяснение</button>
    <h3>Испытательный стенд</h3>
    <nav><button v-for="(label,i) in tabs" :key="label" :aria-pressed="tab===i" @click="select(i)">{{ label }}</button></nav>
    <article :key="tab">
      <template v-if="tab===0">
        <label>Исходная энергия · {{ energy }}<input v-model.number="energy" type="range" min="1" max="12" @input="select(0)"></label>
        <label>Коэффициент усиления · {{ factor }}<input v-model.number="factor" type="range" min="1" max="6" @input="select(0)"></label>
        <pre>function amplify(source, gain) {
  return source * gain
}
const result = amplify({{ energy }}, {{ factor }})</pre>
        <output>{{ output===null?'Нажми запуск': 'Возвращено '+output }}</output>
        <progress :value="output===null && step===0?undefined:output||0" max="72"/>
      </template>
      <template v-else-if="tab===1">
        <p>Меняй входы на первом стенде. Порядок задаёт, куда попадёт каждое число.</p>
        <pre>amplify(<b>{{ energy }}</b>, <em>{{ factor }}</em>)</pre>
        <div class="transfer" :class="{moving:step===0}"><b>{{energy}} ⟶ source</b><em>{{factor}} ⟶ gain</em></div>
        <p v-if="output!==null">Первый вход получил {{energy}}, второй получил {{factor}}. Ответ прибора — {{output}}.</p>
      </template>
      <template v-else-if="tab===2">
        <pre><span v-for="(line,i) in lines" :key="line" :class="{executing:route[step]===i,skipped:i===3&&step>=2}">{{line}}</span></pre>
        <p>{{story[step] || 'Проследи, куда попадёт результат.'}}</p>
      </template>
      <template v-else>
        <pre>function show() { console.log(9) }
const printed = show()</pre>
        <p v-if="output!==null">Консоль показала 9. В printed осталось undefined.</p>
        <pre>function give() { return 9 }
const saved = give()</pre>
        <p v-if="output!==null">В saved хранится число 9. Его можно удвоить и получить 18. Сама функция ничего не напечатала.</p>
      </template>
      <button class="launch" :disabled="step>=0&&output===null" @click="launch">▶ Запустить стенд</button>
    </article>
    <h3>{{count+1}}. {{stage[0]}}</h3>
    <pre class="source">{{stage[1]}}</pre>
    <p>{{stage[2]}}</p>
    <p class="note" v-if="session">{{session.task.example}}</p><StudyHelp v-if="session" :task="session.task"/><label for="tower-code">Твой код на JavaScript</label>
    <textarea id="tower-code" v-model="code" maxlength="2000" :disabled="busy" spellcheck="false"></textarea><DraftTools :session="session" :busy="busy" :code="code" @repeat-theory="emit(&quot;repeat-theory&quot;)" @pixel-state="emit(&quot;pixel-state&quot;, $event)"/>
    <p v-if="message" role="status">🐉 {{message}}</p>
    <button class="verify" :disabled="busy" @click="check">Проверить механизм</button>

  </template>
  <template v-else>
    <h3>✦ Сердце башни запущено!</h3>
    <p>Достижение «Магический инженер» · 200 XP за первое прохождение.</p>
    <p>Параметр — имя входа. Аргумент — значение при вызове. Порядок важен. return завершает вызов и отдаёт ответ, который можно сохранить. Печать в консоли сама по себе этого не делает.</p>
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
.tower{line-height:1.55}.drive,.tower article,.tower fieldset{background:linear-gradient(130deg,#23214a,#0c2334);padding:16px;border:1px solid #52668e;border-radius:16px;margin:12px 0}
.drive,.transfer{display:flex;align-items:center;justify-content:space-around;flex-wrap:wrap}
.drive span{font-size:30px;color:#7988a5}.drive .live{color:#ffd371;animation:rotate 4s linear infinite;text-shadow:0 0 12px #ec9846}
.awake{box-shadow:0 0 22px #35f5df88 inset;animation:pulse 1.4s ease-out}
.tower button{margin:3px;padding:9px 12px}.tower nav button[aria-pressed=false]{background:#373451}
.tower pre{padding:10px;background:#0d1023;color:#b8f5d2;border-radius:9px;white-space:pre-wrap;overflow-wrap:anywhere}
.tower .source{color:#ffe7a4}.tower label,.tower pre span{display:block}.tower input[type=range],progress{width:100%;accent-color:#5ce8d1}.tower input[type=radio]{width:auto;margin-right:8px}
.tower b,.tower output,.tower small{color:#78f3ed}.tower em{color:#ffcb77}.moving>*{animation:pulse .8s ease-out}
.executing{background:#69509d;color:white}.skipped{text-decoration:line-through;opacity:.5}
@keyframes rotate{to{transform:rotate(360deg)}}@keyframes pulse{from{transform:translateX(-20px);opacity:.2}}
</style>
