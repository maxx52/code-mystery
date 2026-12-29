<script setup>
import {challenges} from './challenges.js'
import QuestCompass from './QuestCompass.vue'
import {nextLesson,unlockedLessons} from './navigation.js'
const pose=ref(null), yaw=ref(0.09), worldPanel=ref(false)
const available=computed(()=>unlockedLessons(quests,done.value))
const chapterDone=computed(()=>quests.every(q=>done.value.includes(q.id)))
const goal=computed(()=>nextLesson(available.value,done.value,pending))
const libraryCount=ref(0)
import { computed,ref,onMounted,onUnmounted,watch,nextTick } from 'vue'
import { quests } from './quests.js'
import { audioSettings, resetAudioSettings } from './audioSettings.js'
import { unlockAudio, syncAudioVolumes } from './audioEngine.js'
const bookOpen=ref(false),settingsOpen=ref(false),arrayCount=ref(0),alchemyCount=ref(0),sanctuaryCount=ref(0),towerCount=ref(0),spellCount=ref(0),achievements=ref([])
const godotFrame=ref(null),done=ref([]),active=ref(null)
const mastered=ref([])
const xp=computed(()=>quests.filter(q=>done.value.includes(q.id)).reduce((sum,q)=>sum+q.xp,0)+mastered.value.length*40+challengeAward.value)
const level=computed(()=>Math.floor(xp.value/150)+1)
const quest=computed(()=>quests.find(q=>q.id===active.value))
import LessonWindow from './LessonWindow.vue'
import ProgressDialog from './ProgressDialog.vue'
import MySolutions from './MySolutions.vue'
import {createCourse,firstKey,initial} from './courseState.js'
import {lessonTasks} from './tasks.js'
import {draft} from './drafts.js'
import AcademyChallenge from './AcademyChallenge.vue'
import {loadChallenge,challengeTotals} from './academyChallengeState.js'
const storage={
 getItem:k=>localStorage.getItem(k),
 setItem:(k,v)=>localStorage.setItem(k,v),
 removeItem:k=>localStorage.removeItem(k)
}
const course=createCourse(storage)
const reset=ref(null),intro=ref(false),opening=ref(null),revision=ref(0)
const challengeOpen=ref(false)
const challengeAward=ref(loadChallenge(storage).xpAwarded?300:0)
const warning=ref('')
const blocked=computed(()=>!!(active.value||intro.value||bookOpen.value||settingsOpen.value||reset.value||challengeOpen.value))
const pending=id=>lessonTasks(id).find(t=>draft(t).restart&&!course.complete(t))
function install({done:ids,mastered:extra,achievements:awards,stages}){
 done.value=ids;mastered.value=extra;achievements.value=awards
 arrayCount.value=stages.arrays;alchemyCount.value=stages.alchemy;spellCount.value=stages.functions
 towerCount.value=stages['function-parameters'];sanctuaryCount.value=stages['creature-sanctuary']
 libraryCount.value=stages['magic-library']
 sendGodotProgress()
}
function sync(){
 try{install(course.sync());warning.value=''}catch{warning.value='Не удалось сохранить учебный прогресс.'}
}
function openQuest(id,pos){
 if(!available.value.some(q=>q.id===id))return
 bookOpen.value=false;settingsOpen.value=false
 const firstOpen=initial()
 const index=lessonTasks(id).findIndex(t=>!course.complete(t))
 if(index>0)firstOpen.index=index
 opening.value=pos||course.nav.positions[id]||firstOpen
 active.value=id
}
function practiceTask(t){openQuest(t.lesson,{...initial(),...course.nav.positions[t.lesson],section:'practice',index:lessonTasks(t.lesson).indexOf(t)})}
function close(){
 if(intro.value){intro.value=false;return}
 if(challengeOpen.value){challengeOpen.value=false;setPixelState('idle');return}
  active.value=null;setPixelState('idle')
}
function openChallenge(){if(!chapterDone.value)return;bookOpen.value=false;challengeOpen.value=true}
function challengeXp(amount){if(challengeAward.value===0)challengeAward.value=amount}
function book(){
 intro.value=false;close();settingsOpen.value=false
 bookOpen.value=true
}
function applied(data,scope){
 install(data);reset.value=null
 if(scope==='chapter'||scope==='import')active.value=null
 else if(active.value){
  opening.value=scope==='lesson'?initial():course.nav.positions[active.value]
  revision.value++
 }
}
function key(event){
 if(event.code==='Escape'&&!active.value&&!intro.value&&!reset.value&&!challengeOpen.value){
  settingsOpen.value=false;bookOpen.value=false
 }
}
function setPixelState(state){const target=godotFrame.value?.contentWindow;if(target)target.postMessage({source:'code-mystery-vue',payload:{type:'pixel_state',state}},window.location.origin)}
function unlockOnce(){unlockAudio();window.removeEventListener('pointerdown',unlockOnce);window.removeEventListener('keydown',unlockOnce)}
watch(audioSettings,()=>syncAudioVolumes(),{deep:true})
function sendGodotProgress(){const target=godotFrame.value?.contentWindow||document.querySelector('iframe.godot-frame')?.contentWindow;const progress={done:Array.from(done.value),mastered:Array.from(mastered.value),xp:Number(xp.value),arrayCount:arrayCount.value,alchemyCount:alchemyCount.value,libraryCount:libraryCount.value,sanctuaryCount:sanctuaryCount.value,towerCount:towerCount.value,spellCount:spellCount.value};target?.postMessage({source:'code-mystery-vue',payload:{type:'progress_sync',progress}},window.location.origin)}
function sendGodotHello(){const target=godotFrame.value?.contentWindow||document.querySelector('iframe.godot-frame')?.contentWindow;target?.postMessage({source:'code-mystery-vue',payload:{type:'bridge_hello'}},window.location.origin)}
let godotHandshake=null
function stopGodotHandshake(){if(godotHandshake){clearInterval(godotHandshake);godotHandshake=null}}
function startGodotHandshake(){stopGodotHandshake();sendGodotHello();let tries=0;godotHandshake=setInterval(()=>{sendGodotHello();tries+=1;if(tries>=40)stopGodotHandshake()},500)}
function focusGodotFrame(){nextTick(()=>{const frame=godotFrame.value;if(!frame)return;frame.focus();try{frame.contentWindow?.focus();frame.contentDocument?.querySelector('canvas')?.focus()}catch{}})}
function notifyGodotModal(opened){const target=godotFrame.value?.contentWindow;if(target)target.postMessage({source:'code-mystery-vue',payload:{type:'ui_modal',opened}},window.location.origin);if(!opened)focusGodotFrame()}
function onGodotMessage(event){const message=event.data;if(event.origin!==window.location.origin||event.source!==godotFrame.value?.contentWindow||message?.source!=='code-mystery-godot')return;const payload=message.payload||{}
// The bridge can announce readiness before the first playable frame.
if(payload.type==='player_state' && Number.isFinite(payload.position?.x) && Number.isFinite(payload.position?.z)
 && (pose.value || !godotFrame.value.contentDocument?.getElementById('status')))
 pose.value={x:payload.position.x,z:payload.position.z,grounded:payload.grounded}
if(payload.type==='camera_state' && Number.isFinite(payload.yaw))yaw.value=payload.yaw
if(payload.type==='ui_panel')worldPanel.value=!!payload.opened
if(payload.type==='godot_ready'){stopGodotHandshake();sendGodotProgress();notifyGodotModal(blocked.value);requestAnimationFrame(sendGodotProgress)}if(!blocked.value&&payload.type==='quest_request'&&quests.some(q=>q.id===payload.questId))openQuest(payload.questId)}
watch(blocked,notifyGodotModal)
onMounted(()=>{
 sync()
 try{
  const first=storage.getItem(firstKey)
  if(first!=='done'&&!course.nav.last){
   const page=Number(first)
   openQuest('portal',{...initial(),page:Number.isInteger(page)&&page>=0&&page<11?page:0})
  }
  storage.setItem(firstKey,'done')
 }catch{warning.value='Хранилище браузера недоступно.'}
window.addEventListener("keydown",key);window.addEventListener('message',onGodotMessage);window.addEventListener('pointerdown',unlockOnce);window.addEventListener('keydown',unlockOnce)})
onUnmounted(()=>{stopGodotHandshake();window.removeEventListener("keydown",key);window.removeEventListener('message',onGodotMessage);window.removeEventListener('pointerdown',unlockOnce);window.removeEventListener('keydown',unlockOnce)})
</script>
<template>
<div class="shell godot-fullscreen">
<main class="layout"><section class="card world">
<div class="viewport"><iframe ref="godotFrame" class="godot-frame" src="/godot/index.html" title="Академия тайного кода" allow="fullscreen 'self'; gamepad 'self'" allowfullscreen tabindex="0" @load="()=>{pose=null;sendGodotProgress();startGodotHandshake();notifyGodotModal(blocked)}"></iframe>
<QuestCompass v-if="goal && !quest && !settingsOpen && !bookOpen && !worldPanel" :goal="goal" godot :pose="pose" :yaw="yaw"/>
</div>
</section>
</main>
<Teleport to="body">
 <AcademyChallenge v-if="challengeOpen" @close="close" @open-lesson="openQuest" @pixel="setPixelState" @xp="challengeXp"/>
 <LessonWindow v-if="quest||intro" :key="revision" :quest="quest||quests[0]" :opening="intro?initial():opening" :course="course" :global-intro="intro" @sync="sync" @reset="t=>reset={task:t}" @pixel="setPixelState" @book="book" @close="close"/>
 <ProgressDialog v-if="reset" :task="reset.task" :course="course" @applied="applied" @close="reset=null"/>
 <div v-if="warning" role="alert">{{warning}}</div>
</Teleport>
<button v-if="pose && !blocked" class="open-solutions" @click="bookOpen=true">📖 Мои решения</button>
<div v-if="bookOpen" class="overlay hud-panel" @wheel.stop @click.self="bookOpen=false"><section class="card modal" role="dialog" aria-modal="true" aria-label="Книга приключений"><button class="close" @click="bookOpen=false">×</button><small class="purple">АКАДЕМИЯ · ТЕКУЩАЯ ГЛАВА</small><h2>Книга приключений</h2><p>{{xp}} XP · Уровень {{level}} · Пройдено {{done.length}} из {{quests.length}}</p>
<details><summary>🏆 Достижения · {{achievements.length}}</summary>
<p>Закреплено тем {{mastered.length}} из {{Object.keys(challenges).length}}</p>
<ul class="achievements"><li v-for="item in achievements" :key="item.id">🏅 {{ item.title }}</li></ul></details>
<div class="chapter-book"><button @click="settingsOpen=true;bookOpen=false">Звук и озвучка</button><button @click="intro=true">Введение в игру</button><button v-if="chapterDone" @click="openChallenge">Испытание хранителей Академии</button>
<button @click="reset={}">Сброс главы и резервная копия</button>
<MySolutions :available="available" @practice="practiceTask" @reset="t=>reset={task:t}"/></div><p class="note">{{chapterDone?'Все уроки открыты. Можно повторить любой из них.':available.length===quests.length?'Заверши последний урок, чтобы открыть испытание хранителей.':'Выполни обязательные задания урока «'+available.at(-1).name+'», чтобы появился следующий артефакт.'}}</p><button v-for="q in available" :key="q.id" class="quest" @click="openQuest(q.id)"><span>{{pending(q.id)?'↻':mastered.includes(q.id)?'🏆':done.includes(q.id)?'✓':'✧'}}</span><span><strong>{{q.name}}</strong><small>{{pending(q.id)?"Начать заново":q.topic+" · +"+q.xp+" XP"}}</small></span><b>›</b></button></section></div>
<div v-if="settingsOpen" class="overlay hud-panel" @wheel.stop @click.self="settingsOpen=false"><section class="card modal" role="dialog" aria-modal="true" aria-label="Настройки"><button class="close" @click="settingsOpen=false">×</button><small class="purple">АКАДЕМИЯ · УПРАВЛЕНИЕ</small><h2>Настройки</h2><button @click="intro=true">Повторить знакомство с игрой</button><p>WASD — движение · Shift — бег · Space — прыжок</p><p>Мышь — камера · Esc — освободить курсор · E — исследовать точку</p><div class="audio-settings"><h3>Звук и озвучка</h3><label class="check"><input type="checkbox" v-model="audioSettings.sound"> Общий звук</label><label class="check"><input type="checkbox" v-model="audioSettings.voice"> Голос Пикселя</label><label>Общая громкость <input type="range" min="0" max="1" step="0.05" v-model.number="audioSettings.master" aria-label="Общая громкость"></label><label>Музыка <input type="range" min="0" max="1" step="0.05" v-model.number="audioSettings.music" aria-label="Громкость музыки"></label><label>Эффекты <input type="range" min="0" max="1" step="0.05" v-model.number="audioSettings.effects" aria-label="Громкость эффектов"></label><label>Голос <input type="range" min="0" max="1" step="0.05" v-model.number="audioSettings.voiceVolume" aria-label="Громкость голоса"></label><p class="note">Настройки сохраняются автоматически. Звук включается после первого касания или нажатия клавиши — так требуют браузеры.</p><button class="muted" @click="resetAudioSettings();unlockAudio()">Вернуть звук по умолчанию</button></div><p class="note">Учебный прогресс сохраняется автоматически в текущем профиле.</p></section></div>
</div>
</template>
