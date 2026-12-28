<script setup>
import { ref, watch } from 'vue'
import { resetTask } from './drafts.js'
import { quests } from './quests.js'
const props=defineProps({task:Object,busy:Boolean})
const status=ref('')
watch(()=>props.task.key,()=>status.value='')
function restart(){
  const t=props.task
  const lesson=quests.find(q=>q.id===t.lesson)
  if(props.busy || !window.confirm(`Начать задание «${t.title}» заново?\nУрок «${lesson.name}».\n\nИсчезнут код, сохранённое решение, попытки и подсказки этого задания. Остальные задания и награды сохранятся.`))return
  status.value=resetTask(t)?'Задание сброшено. Можно начать заново.':'Не удалось сбросить задание. Проверь доступ к памяти браузера.'
}
</script>
<template>
 <div class="reset-task">
  <button type="button" :disabled="busy" @click="restart">Сбросить задание</button>
  <small role="status" v-if="status">{{status}}</small>
 </div>
</template>
<style scoped>
.reset-task{margin:10px 0}
.reset-task button{border:1px solid #bd8297;color:#ffd2df;background:#372232;padding:9px 13px;font-size:.93rem;min-height:44px}
.reset-task small{display:block;margin-top:6px;color:#ffe1b3}
</style>
