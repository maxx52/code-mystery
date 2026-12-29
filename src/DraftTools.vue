<script setup>

import {computed,ref} from 'vue'
import {explain} from './pixel.js'
import {channelVolume} from './audioSettings.js'
import PixelTutorPanel from './PixelTutorPanel.vue'
const props=defineProps({session:Object,busy:Boolean,code:String})
const tutorOpen=ref(false)
const emit=defineEmits(['repeat-theory','pixel-state'])
const info=computed(()=>props.session.feedback||explain(props.session.task))
const text=computed(()=>info.value.levels.slice(0,props.session.level).join(' '))
function clear(){
  if(window.confirm('Очистить черновик? Последнее успешное решение сохранится.'))props.session.replace('')
}
function speak(){
  if(!('speechSynthesis' in window)||!('SpeechSynthesisUtterance' in window))return
  const voice=new SpeechSynthesisUtterance(text.value)
  voice.lang='ru-RU'
  voice.volume=channelVolume('voice')
  window.speechSynthesis.cancel()
  window.speechSynthesis.speak(voice)
}
const speech=!!window.speechSynthesis
</script>
<template>
<section class="draft-tools" v-if="session">
  <small role="status">{{session.error || (session.saving?'Сохранение…':session.record.updated?'Все изменения сохранены':'Новый черновик')}}</small>
  <div class="tools">
    <button class="muted" :disabled="busy" @click="clear">Очистить редактор</button>
    <button v-if="session.record.success!==null" :disabled="busy" @click="session.replace(session.record.success)">Восстановить успешное решение</button>
    <button :disabled="busy||session.level===3" @click="session.hint">🐉 Подсказка {{Math.min(3,session.level+1)}} из 3</button>
    <button type="button" :disabled="busy" @click="tutorOpen=!tutorOpen" :aria-expanded="tutorOpen">Помощь Пикселя</button>
  </div>

  <PixelTutorPanel :open="tutorOpen" :code="props.code" :task="session.task" @close="tutorOpen=false" @repeat-theory="emit('repeat-theory')" @pixel-state="emit('pixel-state',$event)"/>

  <div v-if="session.level" aria-live="polite">
    <p v-for="line in info.levels.slice(0,session.level)" :key="line">{{line}}</p>
    <table v-if="info.comparison" class="comparison">
      <caption>Пример 1 совпал. Вот результат для примера 2</caption>
      <thead><tr><th>Кто</th><th>Было</th><th>У тебя</th><th>Нужно</th></tr></thead>
      <tbody><tr v-for="row in info.comparison" :key="row.label">
        <th scope="row">{{row.label}}</th><td>{{row.before}}</td>
        <td :class="row.matches?'match':'miss'">{{row.actual??'нет числа'}} {{row.matches?'✓':'✗'}}</td>
        <td>{{row.expected}}</td>
      </tr></tbody>
    </table>
    <strong v-for="row in info.rows" :key="row" :class="{miss:row.endsWith('✗')}">{{row}}<br></strong>
    <button v-if="speech" :disabled="!channelVolume('voice')" @click="speak">🔊 Озвучить объяснение</button>
  </div>
</section>
</template>
<style scoped>
.draft-tools{margin:10px 0;overflow-wrap:anywhere;line-height:1.55}
.tools{display:flex;flex-wrap:wrap;gap:6px;margin-top:6px}
.tools button{font-size:.85rem;padding:8px;white-space:normal}
strong,.match{color:#92ebcc}.miss{color:#ffb19e;font-weight:bold}
.comparison{width:100%;border-collapse:collapse;font-variant-numeric:tabular-nums;background:#10132b}
.comparison caption{text-align:left;padding:6px 0;color:#ffe7a4}
.comparison td,.comparison th{text-align:center;border-bottom:1px solid #494566;padding:6px 3px}
.comparison th:first-child{text-align:left;padding-left:8px}
</style>
