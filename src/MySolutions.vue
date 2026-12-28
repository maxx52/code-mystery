<script setup>
import ResetTask from './ResetTask.vue'
import {ref,computed,watch} from 'vue'
import {quests} from './quests.js'
import {lessonTasks} from './tasks.js'
import Rehearsal from './Rehearsal.vue'
import {draft} from './drafts.js'
const lesson=ref(quests[0].id), selected=ref('')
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
    <option v-for="q in quests" :key="q.id" :value="q.id">{{q.name}}</option>
  </select>
  <select aria-label="Задание" :value="task.key" @change="selected=$event.target.value">
    <option v-for="t in list" :key="t.key" :value="t.key">{{draft(t).restart?"↻ ":draft(t).completed?"✓ ":""}}{{t.title}}</option>
  </select>
  <pre v-if="task.given">{{task.given}}</pre>
  <p>{{task.instruction}}</p><p>{{task.example}}</p>
  <strong>Мой черновик</strong><pre>{{record.text || 'Пока пусто'}}</pre>
  <strong>Последнее успешное решение</strong><pre>{{record.success ?? 'Ещё нет сохранённого решения'}}</pre>
  <small>Попыток — {{record.attempts}} · Уровень подсказки — {{record.hint}}</small>
  <ResetTask v-if="!repeat" :key="task.key" :task="task"/>
  <button v-if="record.completed || record.restart" @click="repeat=!repeat">{{repeat?'Закрыть редактор':record.restart?'Начать заново без XP':'Повторить без XP'}}</button>
  <Rehearsal v-if="repeat" :key="task.key" :task="task"/>
</details>
</template>
<style scoped>
.solutions{margin:10px 0;overflow-wrap:anywhere;min-width:0}
summary{cursor:pointer;color:#a6f5dc;font-weight:bold}
select,pre{display:block;width:100%;box-sizing:border-box;padding:8px;background:#171630;color:white;border:1px solid #736aa1;border-radius:8px;margin:6px 0;white-space:pre-wrap;overflow:auto;max-height:14rem}
</style>