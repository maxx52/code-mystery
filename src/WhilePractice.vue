<script setup>
import {ref,onBeforeUnmount,watch} from 'vue'
import {stages,validateWhile} from './whilePractice.js'
const emit=defineEmits(['complete','repeat','advance','pixel-state','repeat-theory'])
const props=defineProps({count:Number})
const index=ref(props.count),code=ref(''),message=ref(''),passed=ref(false),finished=ref(false)
watch(()=>props.count,value=>{index.value=value;message.value='';passed.value=false;finished.value=false})
const checking=ref(false)
let mounted=true
onBeforeUnmount(()=>{mounted=false})
async function check(){
 if(checking.value)return
 checking.value=true
 const correct=await validateWhile(stages[index.value],code.value)
 if(!mounted)return
  session.value.checked(correct)
 checking.value=false
 if(correct){passed.value=true;message.value='✨ '+stages[index.value].success}else{passed.value=false}}
function next(){if(passed.value)emit('advance')}
import StudyHelp from './StudyHelp.vue'
import DraftTools from './DraftTools.vue'
import {useDraft} from './drafts.js'
const session=useDraft(code,()=>'while',()=>index.value)
import {watch as watchDraft} from 'vue'
watchDraft(code,()=>{message.value='';passed.value=false},{flush:'sync'})
</script>
<template>
<section><button class="muted" @click="emit('repeat')">📖 Повторить объяснение</button>
<template v-if="!finished"><p class="note">ИСПЫТАНИЕ {{index+1}} / {{stages.length}}</p><h3>{{stages[index].title}}</h3><p>{{stages[index].description}}</p>
<p class="note" v-if="session">{{session.task.example}}</p><StudyHelp v-if="session" :task="session.task"/><label for="while-code">Твой магический код:</label><textarea :disabled="checking" id="while-code" v-model="code" maxlength="2000" placeholder="Напиши своё заклинание…" spellcheck="false"></textarea><DraftTools :session="session" :busy="checking" :code="code" @repeat-theory="emit(&quot;repeat-theory&quot;)" @pixel-state="emit(&quot;pixel-state&quot;, $event)"/>
<div class="modal-actions"><button :disabled="checking" @click="check">▶ Применить заклинание</button></div><p v-if="message" class="result" role="status">{{message}}</p>
<button v-if="passed" @click="next">{{index===stages.length-1?'Завершить урок ✨':'Следующее испытание →'}}</button>
<small class="note">Код проверяется в отдельной среде с ограничением времени. Имя счётчика выбирай сама.</small>
</template><p v-else class="result">🌟 Отличная работа! Ты разбудила светлячков, зажгла огни и собрала звёзды. Урок сохранён!</p></section>
</template>
