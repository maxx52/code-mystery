<script setup>
import {ref,watch,onBeforeUnmount} from 'vue'
import {useDraft} from './drafts.js'
import {lessonTasks,rehearse} from './tasks.js'
import StudyHelp from './StudyHelp.vue'
import DraftTools from './DraftTools.vue'
const props=defineProps({task:Object,exercise:Boolean})
const emit=defineEmits(['solved','repeat','pixel-state','repeat-theory'])
const code=ref(''), busy=ref(false), passed=ref(false)
const session=useDraft(code,()=>props.task.lesson,()=>lessonTasks(props.task.lesson).indexOf(props.task))
watch(code,()=>passed.value=false)
let live=true
onBeforeUnmount(()=>{live=false})
async function check(){
  busy.value=true
  try{
    passed.value=await rehearse(props.task,code.value)
    if(!live)return
    await session.value.checked(passed.value)
    if(live&&passed.value)emit("solved")
  } finally {busy.value=false}
}
</script>
<template>
  <p>Работаешь со своим черновиком. После верной проверки обновится и успешное решение.</p>
  <StudyHelp v-if="session" :task="session.task"/><textarea aria-label="Повторение" maxlength="2000" v-model="code" :disabled="busy" spellcheck="false"></textarea>
  <DraftTools :session="session" :busy="busy" :code="code" @repeat-theory="emit(&quot;repeat-theory&quot;)" @pixel-state="emit(&quot;pixel-state&quot;, $event)"/>
  <button :disabled="busy" @click="check">{{exercise?'Проверить решение':'Проверить без XP'}}</button>
  <p v-if="passed" role="status">Верно! Решение обновлено.</p>
</template>