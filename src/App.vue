<script setup>
import {challenges} from './challenges.js'
import QuestCompass from './QuestCompass.vue'
import {nextLesson} from './navigation.js'
const pose=ref(null), yaw=ref(0.09), classic=ref(null), worldPanel=ref(false)
const goal=computed(()=>nextLesson(quests,done.value,pending))
const libraryCount=ref(0)
import { computed,ref,onMounted,onUnmounted,watch,nextTick } from 'vue'
import { quests } from './quests.js'
import { audioSettings, resetAudioSettings } from './audioSettings.js'
import { unlockAudio, syncAudioVolumes, playEffect } from './audioEngine.js'
import { createWorld } from './world3d.js'
const bookOpen=ref(false),settingsOpen=ref(false),arrayCount=ref(0),alchemyCount=ref(0),sanctuaryCount=ref(0),towerCount=ref(0),spellCount=ref(0),achievements=ref([])
const canvas=ref(null),godotFrame=ref(null),godotMode=ref(false),done=ref([]),active=ref(null),nearby=ref(null),error=ref(""),dialog=ref("Добро пожаловать! Исследуй Академию и раскрой тайны магического кода.")
const mastered=ref([])
let world=null
const xp=computed(()=>quests.filter(q=>done.value.includes(q.id)).reduce((sum,q)=>sum+q.xp,0)+mastered.value.length*40)
const level=computed(()=>Math.floor(xp.value/150)+1)
const quest=computed(()=>quests.find(q=>q.id===active.value))
function move(x,z){if(!active.value)world?.move(x,z)}
function interact(){if(!nearby.value){dialog.value="Подойди к светящемуся предмету.";return}openQuest(nearby.value)}
import LessonWindow from './LessonWindow.vue'
import ProgressDialog from './ProgressDialog.vue'
import MySolutions from './MySolutions.vue'
import {createCourse,firstKey,initial} from './courseState.js'
import {lessonTasks} from './tasks.js'
import {draft} from './drafts.js'
const storage={
 getItem:k=>localStorage.getItem(k),
 setItem:(k,v)=>localStorage.setItem(k,v),
 removeItem:k=>localStorage.removeItem(k)
}
const course=createCourse(storage)
const reset=ref(null),intro=ref(false),opening=ref(null),offer=ref(course.nav.last),revision=ref(0)
const warning=ref('')
const blocked=computed(()=>!!(active.value||intro.value||bookOpen.value||settingsOpen.value||reset.value||offer.value))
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
 if(!quests.some(q=>q.id===id))return
 offer.value=null;bookOpen.value=false;settingsOpen.value=false
 const firstOpen=initial()
 const index=lessonTasks(id).findIndex(t=>!course.complete(t))
 if(index>0)firstOpen.index=index
 opening.value=pos||course.nav.positions[id]||firstOpen
 active.value=id
}
function practiceTask(t){openQuest(t.lesson,{...initial(),...course.nav.positions[t.lesson],section:'practice',index:lessonTasks(t.lesson).indexOf(t)})}
function close(){
 if(intro.value){intro.value=false;return}
 active.value=null;setPixelState('idle')
 if(!godotMode.value)nextTick(()=>canvas.value?.focus({preventScroll:true}))
}
function book(){
 intro.value=false;close();settingsOpen.value=false
 if(godotMode.value)bookOpen.value=true
 else nextTick(()=>document.querySelector('.chapter-book')?.scrollIntoView({block:'start'}))
}
function applied(data,scope){
 install(data);reset.value=null;offer.value=null
 if(scope==='chapter'||scope==='import'){active.value=null;offer.value=course.nav.last;if(offer.value)bookOpen.value=settingsOpen.value=false}
 else if(active.value){
  opening.value=scope==='lesson'?initial():course.nav.positions[active.value]
  revision.value++
 }
}
function key(event){
 if(event.code==='Escape'&&!active.value&&!intro.value&&!reset.value){
  settingsOpen.value=false;bookOpen.value=false;offer.value=null
 }
}
function setPixelState(state){const target=godotFrame.value?.contentWindow;if(godotMode.value&&target)target.postMessage({source:'code-mystery-vue',payload:{type:'pixel_state',state}},window.location.origin)}
function unlockOnce(){unlockAudio();window.removeEventListener('pointerdown',unlockOnce);window.removeEventListener('keydown',unlockOnce)}
watch(audioSettings,()=>syncAudioVolumes(),{deep:true})
function sendGodotProgress(){const target=godotFrame.value?.contentWindow||document.querySelector('iframe.godot-frame')?.contentWindow;const progress={done:Array.from(done.value),mastered:Array.from(mastered.value),xp:Number(xp.value),arrayCount:arrayCount.value,alchemyCount:alchemyCount.value,libraryCount:libraryCount.value,sanctuaryCount:sanctuaryCount.value,towerCount:towerCount.value,spellCount:spellCount.value};target?.postMessage({source:'code-mystery-vue',payload:{type:'progress_sync',progress}},window.location.origin)}
function sendGodotHello(){const target=godotFrame.value?.contentWindow||document.querySelector('iframe.godot-frame')?.contentWindow;target?.postMessage({source:'code-mystery-vue',payload:{type:'bridge_hello'}},window.location.origin)}
let godotHandshake=null
function stopGodotHandshake(){if(godotHandshake){clearInterval(godotHandshake);godotHandshake=null}}
function startGodotHandshake(){stopGodotHandshake();sendGodotHello();let tries=0;godotHandshake=setInterval(()=>{sendGodotHello();tries+=1;if(tries>=40)stopGodotHandshake()},500)}
function focusGodotFrame(){nextTick(()=>{const frame=godotFrame.value;if(!frame)return;frame.focus();try{frame.contentWindow?.focus();frame.contentDocument?.querySelector('canvas')?.focus()}catch{}})}
function notifyGodotModal(opened){const target=godotFrame.value?.contentWindow;if(target)target.postMessage({source:'code-mystery-vue',payload:{type:'ui_modal',opened}},window.location.origin);if(!opened)focusGodotFrame()}
function startBabylon(){if(!canvas.value||godotMode.value)return;try{world=createWorld(canvas.value,{getGoal:()=>goal.value,onBearing:r=>classic.value=r,onNearby:id=>{nearby.value=id;if(id)dialog.value="Рядом: "+quests.find(q=>q.id===id)?.name+". Нажми E."},onInteract:openQuest,isPaused:()=>blocked.value,isDone:id=>done.value.includes(id),getCrystalCount:()=>arrayCount.value,getLibraryCount:()=>libraryCount.value,getTowerCount:()=>towerCount.value,getRuneCount:()=>spellCount.value});world.pauseInput(blocked.value)}catch(e){error.value="Не удалось запустить 3D. Проверь поддержку WebGL и аппаратное ускорение браузера.";console.error(e)}}
function toggleGodot(){pose.value=null;yaw.value=0.09;worldPanel.value=false;classic.value=null;godotMode.value=!godotMode.value;bookOpen.value=false;settingsOpen.value=false;if(godotMode.value){world?.dispose();world=null;nextTick(()=>{sendGodotProgress();startGodotHandshake();focusGodotFrame()})}else{stopGodotHandshake();nextTick(startBabylon)}}
function onGodotMessage(event){const message=event.data;if(event.origin!==window.location.origin||event.source!==godotFrame.value?.contentWindow||message?.source!=='code-mystery-godot')return;const payload=message.payload||{}
if(payload.type==='player_state' && Number.isFinite(payload.position?.x) && Number.isFinite(payload.position?.z))
 pose.value={x:payload.position.x,z:payload.position.z,grounded:payload.grounded}
if(payload.type==='camera_state' && Number.isFinite(payload.yaw))yaw.value=payload.yaw
if(payload.type==='ui_panel')worldPanel.value=!!payload.opened
if(payload.type==='godot_ready'){stopGodotHandshake();sendGodotProgress();notifyGodotModal(blocked.value);requestAnimationFrame(sendGodotProgress)}if(!blocked.value&&payload.type==='quest_request'&&quests.some(q=>q.id===payload.questId))openQuest(payload.questId)}
watch(blocked,v=>{
 if(godotMode.value)notifyGodotModal(v)
 world?.pauseInput(v)
})
onMounted(()=>{
 sync()
 try{
  const first=storage.getItem(firstKey)
  if(first!=='done'&&!offer.value){
   const page=Number(first)
   openQuest('portal',{...initial(),page:Number.isInteger(page)&&page>=0&&page<11?page:0})
  }
  storage.setItem(firstKey,'done')
 }catch{warning.value='Хранилище браузера недоступно.'}
 nextTick(startBabylon);window.addEventListener("keydown",key);window.addEventListener('message',onGodotMessage);window.addEventListener('pointerdown',unlockOnce);window.addEventListener('keydown',unlockOnce)})
onUnmounted(()=>{world?.dispose();stopGodotHandshake();window.removeEventListener("keydown",key);window.removeEventListener('message',onGodotMessage);window.removeEventListener('pointerdown',unlockOnce);window.removeEventListener('keydown',unlockOnce)})
</script>
<template>
<div class="shell" :class="{'godot-fullscreen':godotMode}">
<header class="topbar"><div class="brand"><span class="star">✦</span><div><h1>CODE MYSTERY</h1><p>Академия тайного кода · Глава I</p></div></div><div class="stats"><span>💎 {{xp}} XP</span><span>✦ Уровень {{level}}</span><span>🏆 {{done.length}}/{{quests.length}}</span></div><button class="tag sound-button" @click="settingsOpen=true" aria-label="Открыть настройки звука">🔊 Звук</button><nav v-if="godotMode" class="game-actions" aria-label="Игровое меню"><button @click="bookOpen=!bookOpen;settingsOpen=false">Книга</button><button @click="settingsOpen=!settingsOpen;bookOpen=false">Настройки</button><button class="muted" @click="toggleGodot">Выйти</button></nav></header>
<main class="layout"><section class="card world"><div class="heading"><div><h2>Затерянная Академия</h2><p>Исследуй мир и возвращай ему магию!</p></div><button class="tag world-switch" @click="toggleGodot">{{godotMode?'Вернуться к текущей карте':'Открыть новую локацию Godot'}}</button></div>
<div class="viewport"><canvas v-show="!godotMode" ref="canvas" tabindex="0" aria-label="Трёхмерный мир Академии"></canvas><iframe v-if="godotMode" ref="godotFrame" class="godot-frame" src="/godot/index.html" title="Новая локация Академии Godot" allow="fullscreen 'self'; gamepad 'self'" allowfullscreen tabindex="0" @load="()=>{sendGodotProgress();startGodotHandshake();focusGodotFrame()}"></iframe>
<QuestCompass v-if="goal && !quest && !settingsOpen && !bookOpen && !worldPanel" :goal="goal" :godot="godotMode" :pose="pose" :yaw="yaw" :classic="classic"/>
<p v-if="error" class="note">{{error}}</p></div>
<div class="dialog"><span>🐉</span><p><strong>Пиксель · твой наставник</strong><br>{{dialog}}</p></div>
<div class="controls"><small>WASD — движение · Shift — бег · Space — прыжок · E — взаимодействие · мышь — камера</small><button :disabled="!nearby" @click="interact">{{nearby?'✧ Исследовать':'Подойди к артефакту'}}</button></div>
<div class="dpad"><button @click="move(0,-1)">↑</button><div><button @click="move(-1,0)">←</button><button @click="move(0,1)">↓</button><button @click="move(1,0)">→</button></div></div>
</section>
<aside><section class="card profile"><div class="avatar">🧙‍♀️</div><div><h2>Искательница</h2><p>Ученица тайного кода</p><div class="bar"><span :style="{width:(xp%150)/150*100+'%'}"></span></div><small>Уровень {{level}} · {{xp}} опыта</small></div></section>
<section class="card"><div class="heading"><h2>Книга приключений</h2><span class="tag">{{done.length}}/{{quests.length}}</span></div><div class="chapter-book"><button @click="intro=true">Введение в игру</button>
<button @click="reset={}">Сброс главы и резервная копия</button>
<MySolutions @practice="practiceTask" @reset="t=>reset={task:t}"/></div><button v-for="q in quests" :key="q.id" class="quest" @click="openQuest(q.id)"><span>{{pending(q.id)?'↻':mastered.includes(q.id)?'🏆':done.includes(q.id)?'✅':'🔮'}}</span><span><strong>{{q.name}}</strong><small>{{pending(q.id)?"Начать заново":q.topic+" · +"+q.xp+" XP"}}</small></span><b>›</b></button><p class="note">Задания можно открыть в книге. Некоторые артефакты можно найти на карте.</p></section>
<section class="card"><h2>🐉 Пиксель</h2><p class="note">Я буду рядом! После каждого урока попробуй самостоятельное испытание.</p><p class="note">Закреплено тем: {{mastered.length}} / {{Object.keys(challenges).length}}</p></section><section class="card"><h2>🏆 Достижения</h2><p v-if="!achievements.length" class="note">Пока пусто. Восстанови гримуар или башню, чтобы получить первую награду.</p><ul v-else class="achievements"><li v-for="item in achievements" :key="item.id">🏅 {{ item.title }}</li></ul></section><section class="card"><h2>📖 Как играть</h2><p class="note">Подойди к светящемуся предмету, нажми E, прочитай историю и напиши код. Ошибаться можно — подсказки помогут!</p></section></aside>
</main><footer>CODE MYSTERY · Твоя история начинается с одной строки кода ✦</footer>
<Teleport to="body">
 <LessonWindow v-if="quest||intro" :key="revision" :quest="quest||quests[0]" :opening="intro?initial():opening" :course="course" :global-intro="intro" @sync="sync" @reset="t=>reset={task:t}" @pixel="setPixelState" @book="book" @close="close"/>
 <ProgressDialog v-if="reset" :task="reset.task" :course="course" @applied="applied" @close="reset=null"/>
 <div v-if="offer" class="overlay hud-panel" @wheel.stop>
  <section class="card modal" role="dialog" aria-label="Продолжить урок">
   <h2>{{quests.find(q=>q.id===offer)?.name}}</h2>
   <p>Продолжить с последнего места?</p>
   <button @click="openQuest(offer)">Продолжить урок</button>
   <button @click="book();offer=null">В книгу</button>
  </section>
 </div>
 <div v-if="warning" role="alert">{{warning}}</div>
</Teleport>
<button v-if="godotMode&&!bookOpen&&!settingsOpen&&!quest" class="open-solutions" @click="bookOpen=true">📖 Мои решения</button>
<div v-if="godotMode&&bookOpen" class="overlay hud-panel" @wheel.stop @click.self="bookOpen=false"><section class="card modal" role="dialog" aria-modal="true" aria-label="Книга приключений"><button class="close" @click="bookOpen=false">×</button><small class="purple">АКАДЕМИЯ · ТЕКУЩАЯ ГЛАВА</small><h2>Книга приключений</h2><div class="chapter-book"><button @click="intro=true">Введение в игру</button>
<button @click="reset={}">Сброс главы и резервная копия</button>
<MySolutions @practice="practiceTask" @reset="t=>reset={task:t}"/></div><p class="note">Выбери найденную учебную точку. Пиксель поможет понять тему, но ответ придётся написать самостоятельно.</p><button v-for="q in quests" :key="q.id" class="quest" @click="bookOpen=false;openQuest(q.id)"><span>{{pending(q.id)?'↻':done.includes(q.id)?'✓':'✧'}}</span><span><strong>{{q.name}}</strong><small>{{pending(q.id)?"Начать заново":q.topic+" · +"+q.xp+" XP"}}</small></span><b>›</b></button></section></div>
<div v-if="settingsOpen" class="overlay hud-panel" @wheel.stop @click.self="settingsOpen=false"><section class="card modal" role="dialog" aria-modal="true" aria-label="Настройки"><button class="close" @click="settingsOpen=false">×</button><small class="purple">АКАДЕМИЯ · УПРАВЛЕНИЕ</small><h2>Настройки</h2><button @click="intro=true">Повторить знакомство с игрой</button><p>WASD — движение · Shift — бег · Space — прыжок</p><p>Мышь — камера · Esc — освободить курсор · E — исследовать точку</p><div class="audio-settings"><h3>Звук и озвучка</h3><label class="check"><input type="checkbox" v-model="audioSettings.sound"> Общий звук</label><label class="check"><input type="checkbox" v-model="audioSettings.voice"> Голос Пикселя</label><label>Общая громкость <input type="range" min="0" max="1" step="0.05" v-model.number="audioSettings.master" aria-label="Общая громкость"></label><label>Музыка <input type="range" min="0" max="1" step="0.05" v-model.number="audioSettings.music" aria-label="Громкость музыки"></label><label>Эффекты <input type="range" min="0" max="1" step="0.05" v-model.number="audioSettings.effects" aria-label="Громкость эффектов"></label><label>Голос <input type="range" min="0" max="1" step="0.05" v-model.number="audioSettings.voiceVolume" aria-label="Громкость голоса"></label><p class="note">Настройки сохраняются автоматически. Звук включается после первого касания или нажатия клавиши — так требуют браузеры.</p><button class="muted" @click="resetAudioSettings();unlockAudio()">Вернуть звук по умолчанию</button></div><p class="note">Учебный прогресс сохраняется автоматически в текущем профиле.</p></section></div>
</div>
</template>
