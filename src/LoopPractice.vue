<script setup>
import {ref,onBeforeUnmount} from 'vue'
import {stages,validateLoop} from './loopPractice.js'
const emit=defineEmits(['complete','repeat'])
const index=ref(0),code=ref(''),message=ref(''),passed=ref(false),finished=ref(false)
const checking=ref(false)
let mounted=true
onBeforeUnmount(()=>{mounted=false})
async function check(){
 if(checking.value)return
 checking.value=true
 const correct=await validateLoop(stages[index.value],code.value)
 if(!mounted)return
  session.value.checked(correct)
 checking.value=false
 if(correct){passed.value=true;message.value='✨ Получилось! '+['На мосту появились три плиты.','Пять огней осветили путь.','Четыре кристалла собраны.','Портал получил 12 единиц энергии.'][index.value]}else{passed.value=false}}
function next(){if(!passed.value)return;if(index.value===stages.length-1){finished.value=true;emit('complete');return}index.value++;message.value='';passed.value=false}
import StudyHelp from './StudyHelp.vue'
import DraftTools from './DraftTools.vue'
import {useDraft} from './drafts.js'
const session=useDraft(code,()=>'loops',()=>index.value)
import {watch as watchDraft} from 'vue'
watchDraft(code,()=>{message.value='';passed.value=false},{flush:'sync'})
</script>
<template>
<section>
<button class="muted" @click="emit('repeat')">📖 Повторить объяснение</button>
<template v-if="!finished">
<p class="note">ИСПЫТАНИЕ {{index+1}} / {{stages.length}}</p><h3>{{stages[index].title}}</h3><p>{{stages[index].description}}</p>
<p class="note" v-if="session">{{session.task.example}}</p><StudyHelp v-if="session" :task="session.task"/><label for="loop-code">Твой магический код:</label><textarea :disabled="checking" id="loop-code" v-model="code" maxlength="2000" placeholder="Напиши свой цикл…" spellcheck="false"></textarea><DraftTools :session="session" :busy="checking"/>

<div class="modal-actions"><button :disabled="checking" @click="check">▶ Применить заклинание</button></div><p v-if="message" class="result" role="status">{{message}}</p>
<button v-if="passed" @click="next">{{index===stages.length-1?'Открыть звёздный мост ✨':'Следующее испытание →'}}</button>
<small class="note">Код проверяется в отдельной среде с ограничением времени.</small>
</template><template v-else><p class="result">🌟 Отличная работа! Ты построила мост и зарядила портал. Вернись в Академию, чтобы увидеть мост.</p></template>
</section>
</template>
