<script setup>
const props=defineProps({available:{type:Array,required:true}})
const emit=defineEmits(['reset','practice'])
import {ref,computed,watch} from 'vue'
import {quests} from './quests.js'
import {lessonTasks} from './tasks.js'
import Rehearsal from './Rehearsal.vue'
import {draft} from './drafts.js'
const lesson=ref(quests[0].id), selected=ref('')
const unlocked=id=>props.available.some(q=>q.id===id)
const archive=computed(()=>quests.filter(q=>unlocked(q.id)||lessonTasks(q.id).some(t=>{
 const record=draft(t)
 return record.text||record.success!==null
})))
watch(archive,items=>{if(!items.some(q=>q.id===lesson.value))lesson.value=items[0].id})
const list=computed(()=>lessonTasks(lesson.value))
const task=computed(()=>list.value.find(t=>t.key===selected.value)||list.value[0])
const record=computed(()=>draft(task.value))
const repeat=ref(false)
watch(task,()=>repeat.value=false)
</script>
<template>
<details class="solutions">
  <summary>Мои решения</summary>
  <select aria-label="Урок" v-model="lesson">
    <option v-for="q in archive" :key="q.id" :value="q.id">{{q.name}}</option>
  </select>
  <select aria-label="Задание" :value="task.key" @change="selected=$event.target.value">
    <option v-for="t in list" :key="t.key" :value="t.key">{{draft(t).restart?"↻ ":draft(t).completed?"✓ ":""}}{{t.title}}</option>
  </select>
  <pre v-if="task.given">{{task.given}}</pre>
  <p>{{task.instruction}}</p><p>{{task.example}}</p>
  <strong>Мой черновик</strong><pre>{{record.text || 'Пока пусто'}}</pre>
  <strong>Последнее успешное решение</strong><pre>{{record.success ?? 'Ещё нет сохранённого решения'}}</pre>
  <small>Попыток — {{record.attempts}} · Уровень подсказки — {{record.hint}}</small>
  <p v-if="!unlocked(lesson)">Решения сохранены. Для повторения пройди предыдущие уроки.</p>
  <button v-if="unlocked(lesson)" @click="emit('reset',task)">Сбросить задание</button>
  <button v-if="unlocked(lesson)" @click="emit('practice',task)">Открыть задание</button>
</details>
</template>
<style scoped>
.solutions{margin:10px 0;overflow-wrap:anywhere;min-width:0}
summary{cursor:pointer;color:#a6f5dc;font-weight:bold}
select,pre{display:block;width:100%;box-sizing:border-box;padding:8px;background:#171630;color:white;border:1px solid #736aa1;border-radius:8px;margin:6px 0;white-space:pre-wrap;overflow:auto;max-height:14rem}
</style>