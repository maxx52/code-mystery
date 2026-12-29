<script setup>
import {computed,ref,onBeforeUnmount,onMounted,watch} from 'vue'
import {challengeStages,knowledgeTopics,CHALLENGE_XP} from './academyChallenge.js'
import {checkChallenge} from './academyChallengeCheck.js'
import {loadChallenge,saveChallenge,setChallengeDraft,recordAttempt,setChallengeHint,challengeTotals,awardChallengeXp,resetChallengeTask,resetChallenge} from './academyChallengeState.js'
import PixelTutorPanel from './PixelTutorPanel.vue'
import {channelVolume} from './audioSettings.js'

const emit=defineEmits(['close','open-lesson','pixel','xp'])
const storage={getItem:k=>localStorage.getItem(k),setItem:(k,v)=>localStorage.setItem(k,v)}
const state=ref(loadChallenge(storage))
const stage=computed(()=>challengeStages[state.value.index]||challengeStages[0])
const totals=computed(()=>challengeTotals(state.value))
const code=ref('')
const busy=ref(false),feedback=ref(''),hintLevel=ref(0),tutorOpen=ref(false)
const box=ref(),reading=ref(),confirmReset=ref(false)

function persist(){saveChallenge(storage,state.value)}
function loadDraft(){code.value=state.value.drafts[stage.value.id]||'';hintLevel.value=state.value.hint[stage.value.id]||0;feedback.value='';}
watch(()=>state.value.index,()=>{loadDraft();persist()})
watch(code,v=>{setChallengeDraft(state.value,stage.value.id,v);persist()},{flush:'sync'})
watch(state,()=>persist(),{deep:true})

onMounted(()=>{box.value.showModal();loadDraft()})
onBeforeUnmount(()=>{stopVoice();persist();box.value?.close()})

function goPage(page){state.value.page=page;persist();reading.value?.scrollTo({top:0})}
function next(){if(state.value.index<challengeStages.length-1){state.value.index++;persist()}else goPage('map')}
function previous(){if(state.value.index>0){state.value.index--;persist()}else goPage('intro')}
function start(){goPage('practice')}
function repeatIntro(){state.value.page='intro';persist()}

async function check(){
 if(busy.value)return
 busy.value=true
 feedback.value='Пиксель проверяет требуемый результат…'
 const result=await checkChallenge(stage.value,code.value)
 busy.value=false
 if(result.ok){
  recordAttempt(state.value,stage.value.id,true,hintLevel.value>0)
  feedback.value='Испытание восстановило свою часть кристалла!'
  emit('pixel','success')
  if(totals.value.completed===challengeStages.length){awardChallengeXp(state.value);emit('xp',CHALLENGE_XP)}
  persist()
 }else{
  recordAttempt(state.value,stage.value.id,false,hintLevel.value>0)
  feedback.value=result.reason
  emit('pixel','error')
  persist()
 }
}

function hint(){if(hintLevel.value<3){hintLevel.value++;setChallengeHint(state.value,stage.value.id,hintLevel.value);persist()}}
function resetTask(){resetChallengeTask(state.value,stage.value.id);loadDraft();persist();confirmReset.value=false}
function resetAll(){resetChallenge(state.value);loadDraft();goPage('intro');persist();confirmReset.value=false}

function stopVoice(){if('speechSynthesis'in window)window.speechSynthesis.cancel();emit('pixel','idle')}
function speakIntro(){
 if(!('speechSynthesis'in window)||!('SpeechSynthesisUtterance'in window)||!channelVolume('voice'))return
 stopVoice()
 const u=new SpeechSynthesisUtterance('Кира, Кристалл знаний погас. Мы пройдём испытания хранителей, восстановим каждую часть и не торопим друга. Можно остановиться и продолжить позже.')
 u.lang='ru-RU';u.volume=channelVolume('voice');window.speechSynthesis.speak(u)
}

const statusFor=topic=>{
 const stageFor=challengeStages.find(s=>s.topic===topic.id)
 if(!stageFor)return 'not-checked'
 if(state.value.completed[stageFor.id])return state.value.knowledge[stageFor.id]==='with-pixel'?'with-pixel':'independent'
 if(state.value.attempts[stageFor.id]>0)return 'repeat'
 return 'not-checked'
}
const statusText={independent:'Освоено самостоятельно', 'with-pixel':'Освоено с помощью Пикселя', repeat:'Рекомендуется повторить','not-checked':'Пока не проверено'}
</script>

<template>
<dialog ref="box" class="challenge" aria-label="Испытание хранителей Академии" @cancel.prevent="emit('close')" @wheel.stop @pointerdown.stop @keydown.stop>
 <header class="challenge-top"><strong>Испытание хранителей Академии</strong><button class="muted" aria-label="Закрыть" @click="emit('close')">✕</button></header>
 <div ref="reading" class="challenge-reading" tabindex="-1">
  <template v-if="state.page==='intro'">
   <div class="crystal">💎</div><h1>Кристалл знаний погас</h1>
   <p>Кира, Пиксель рядом. Восстановим Академию по частям: переменные, счёт, слова, условия, циклы, структуры данных и функции.</p>
   <p>Это не экзамен и не таймер. Можно остановиться и продолжить позднее.</p>
   <div class="actions"><button @click="start">Начать испытание</button><button class="muted" @click="speakIntro">🔊 Озвучить вступление</button><button class="muted" @click="stopVoice">■ Остановить озвучивание</button><button class="muted" @click="repeatIntro">Повторить вступление</button></div>
  </template>

  <template v-else-if="state.page==='practice'">
   <p class="step">Испытание {{state.index+1}} из {{challengeStages.length}} · {{stage.level}}</p>
   <h2>{{stage.title}}</h2><p>{{stage.story}}</p>
   <h3>Что уже известно</h3><p>{{stage.given}}</p><pre>{{stage.memory}}</pre>
   <h3>Что сделать</h3><p>{{stage.action}}</p>
   <h3>Что должно получиться</h3><p>{{stage.expected}}</p>
   <p class="note">Нельзя менять: {{stage.forbidden}}</p>
   <p><b>Независимый пример:</b> {{stage.example}}</p>
   <label for="challenge-code">Твой JavaScript</label>
   <textarea id="challenge-code" v-model="code" maxlength="2000" spellcheck="false"></textarea>
   <p v-if="feedback" role="status" class="feedback">{{feedback}}</p>
   <div class="challenge-actions"><button :disabled="busy" @click="check">Проверить испытание</button><button class="muted" @click="hint">🐉 Подсказка {{Math.min(3,hintLevel+1)}} из 3</button><button class="muted" @click="tutorOpen=!tutorOpen" :aria-expanded="tutorOpen">Помощь Пикселя</button></div>
   <div v-if="hintLevel" class="hints"><p v-for="line in stage.hints.slice(0,hintLevel)" :key="line">{{line}}</p></div>
   <PixelTutorPanel :open="tutorOpen" :code="code" :task="{key:'academy-challenge/'+stage.id,title:stage.title,instruction:stage.action,example:stage.example}" @close="tutorOpen=false" @repeat-theory="goPage('theory')" @pixel-state="emit('pixel',$event)"/>
  </template>

  <template v-else-if="state.page==='theory'">
   <h2>Повторение темы</h2><p>{{stage.topic}} · {{stage.level}}</p><p>{{stage.example}}</p><p>Вернись к практике: код и подсказки сохранятся.</p>
   <button @click="goPage('practice')">Вернуться к заданию</button>
   <button class="muted" v-if="stage.topic==='variables'||stage.topic==='arithmetic'" @click="emit('open-lesson',stage.topic==='variables'?'portal':'robot')">Открыть соответствующий урок</button>
  </template>

  <template v-else-if="state.page==='map'">
   <h2>Карта знаний Киры</h2><p>{{totals.completed}} из {{totals.total}} частей кристалла восстановлено.</p>
   <div class="knowledge"><article v-for="topic in knowledgeTopics" :key="topic.id"><h3>{{topic.title}}</h3><p :class="statusFor(topic)">{{statusText[statusFor(topic)]}}</p><button class="muted" @click="emit('open-lesson',topic.lesson)">Открыть {{topic.lessonName}}</button></article></div>
  </template>

  <template v-else-if="state.page==='complete'">
   <h2>Кристалл знаний сияет</h2><p>Все {{challengeStages.length}} хранителей восстановлены. Награда {{CHALLENGE_XP}} XP начисляется только один раз.</p>
   <button @click="goPage('map')">Показать карту знаний</button>
  </template>
 </div>
 <footer class="challenge-nav">
  <button :disabled="state.page==='intro'" @click="previous">Назад</button>
  <button @click="confirmReset=true" class="muted">Сброс</button>
  <span v-if="state.page==='practice'">{{state.index+1}} / {{challengeStages.length}}</span>
  <button v-if="state.page==='practice'&&state.completed[stage.id]" @click="next">Далее</button>
  <button v-if="state.page==='map'||state.page==='complete'" @click="emit('close')">В Академию</button>
 </footer>
 <dialog v-if="confirmReset" open class="confirm-reset" aria-label="Сброс контрольного приключения"><h2>Сбросить контрольное приключение?</h2><p>Предыдущие уроки и их XP не изменяются.</p><button @click="resetAll">Сбросить всё приключение</button><button @click="resetTask" class="muted">Сбросить только это задание</button><button @click="confirmReset=false">Отмена</button></dialog>
</dialog>
</template>

<style scoped>
.challenge{position:fixed;inset:0;margin:auto;width:min(920px,100vw);height:min(920px,96dvh);padding:0;border:1px solid #625693;border-radius:20px;background:#1a1730;color:#faf7ff;overflow:hidden}
.challenge[open]{display:grid;grid-template-rows:auto minmax(0,1fr) auto}.challenge::backdrop{background:#09081bd9}.challenge-top,.challenge-nav{display:flex;align-items:center;gap:8px;justify-content:space-between;padding:10px 16px;background:#282240}.challenge-reading{overflow:auto;overscroll-behavior:contain;padding:clamp(12px,3vw,30px);line-height:1.55;overflow-wrap:anywhere}.challenge-reading textarea{width:100%;min-height:170px;background:#100e23;color:#c5f8e6;border:1px solid #7565a3;border-radius:10px;padding:12px;font:17px/1.5 monospace}.challenge-reading pre{white-space:pre-wrap;background:#100e23;padding:12px;border-radius:10px}.crystal{font-size:70px;text-align:center}.step{color:#dacfff}.actions,.challenge-actions{display:flex;flex-wrap:wrap;gap:8px}.hints{padding:8px;border-left:3px solid #83eed6}.feedback{background:#252048;padding:10px;border-radius:10px}.knowledge{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:10px}.knowledge article{border:1px solid #49416e;border-radius:12px;padding:10px}.knowledge .independent{color:#92ebcc}.knowledge .with-pixel{color:#ffdc95}.knowledge .repeat{color:#ffb19e}.confirm-reset{position:fixed;inset:0;margin:auto;width:min(480px,94vw);color:white;background:#211e3e;border:1px solid #8271ac;border-radius:16px;padding:16px}.challenge button{margin:3px}@media(max-width:700px){.challenge{height:100dvh;border-radius:0}.knowledge{grid-template-columns:1fr}.challenge-top,.challenge-nav{padding:6px 8px}.challenge-reading{padding:12px}}@media(max-height:620px){.challenge{height:100dvh;border-radius:0}}
</style>
