<script setup>
import QuestCompass from './QuestCompass.vue'
import {nextLesson} from './navigation.js'
const pose=ref(null), yaw=ref(0.09), classic=ref(null), worldPanel=ref(false)
const goal=computed(()=>nextLesson(quests,done.value,pending))
import FirstSteps from './FirstSteps.vue'
const props=defineProps({startPortal:Boolean})
import LibraryPractice from './LibraryPractice.vue'
import {libraryId} from './magicLibrary.js'
const libraryCount=ref(0)
import SanctuaryPractice from './SanctuaryPractice.vue'
import { sanctuaryId } from './sanctuary.js'
import TowerPractice from './TowerPractice.vue'
import { towerId } from './tower.js'
import { computed,ref,onMounted,onUnmounted,watch,nextTick } from 'vue'
import { quests,validateQuest } from './quests.js'
import { challenges,validateChallenge } from './challenges.js'
import LessonMovie from './LessonMovie.vue'
import LoopPractice from './LoopPractice.vue'
import WhilePractice from './WhilePractice.vue'
import ArrayPractice from './ArrayPractice.vue'
import AlchemyPractice from './AlchemyPractice.vue'
import RunicHallPractice from './RunicHallPractice.vue'
import { stages as crystalStages } from './arrayPractice.js'
import { alchemyStages } from './alchemyPractice.js'
import { runicStages } from './runicHall.js'
import { audioSettings, resetAudioSettings } from './audioSettings.js'
import { unlockAudio, syncAudioVolumes, playEffect } from './audioEngine.js'
import { createWorld } from './world3d.js'
const bookOpen=ref(false),settingsOpen=ref(false),arrayCount=ref(0),alchemyCount=ref(0),sanctuaryCount=ref(0),towerCount=ref(0),spellCount=ref(0),achievements=ref([])
const ARRAY_PROGRESS_KEY='code-mystery-crystals-v1'
const ALCHEMY_PROGRESS_KEY='code-mystery-alchemy-v1'
const SPELL_PROGRESS_KEY='code-mystery-spells-v1'
const ACHIEVEMENTS_KEY='code-mystery-achievements-v1'
const canvas=ref(null),godotFrame=ref(null),godotMode=ref(false),done=ref([]),active=ref(null),code=ref(""),result=ref(""),nearby=ref(null),error=ref(""),dialog=ref("Добро пожаловать! Исследуй Академию и раскрой тайны магического кода.")
const showLesson=ref(true), mastered=ref([]), practice=ref(false), passed=ref(false)
const challenge=computed(()=>challenges[active.value])
function startPractice(){practice.value=true;showLesson.value=false;passed.value=false;result.value=''}
let world=null
const xp=computed(()=>quests.filter(q=>done.value.includes(q.id)).reduce((sum,q)=>sum+q.xp,0)+mastered.value.length*40)
const level=computed(()=>Math.floor(xp.value/150)+1)
const quest=computed(()=>quests.find(q=>q.id===active.value))
function move(x,z){if(!active.value)world?.move(x,z)}
function interact(){if(!nearby.value){dialog.value="Подойди к светящемуся предмету.";return}openQuest(nearby.value)}
let submission=0
const checking=ref(false)
import {lessonTasks} from './tasks.js'
import {draft} from './drafts.js'
import Rehearsal from './Rehearsal.vue'
const retryKey=ref('')
const retryTask=computed(()=>lessonTasks(active.value).find(t=>t.key===retryKey.value))
function pending(id){
 const counts={arrays:arrayCount.value,alchemy:alchemyCount.value,functions:spellCount.value,
   [libraryId]:libraryCount.value,[sanctuaryId]:sanctuaryCount.value,[towerId]:towerCount.value}
 return lessonTasks(id).find((t,index)=>draft(t).restart && (t.id==='trial'
   ? mastered.value.includes(id) : done.value.includes(id)||index<counts[id]))
}
function openQuest(id){retryKey.value=pending(id)?.key||'';submission++;checking.value=false;practice.value=false;passed.value=false;showLesson.value=true;active.value=id;result.value=""}
async function solve(){
 if(!quest.value||checking.value)return
 const ticket=++submission
 const wasPractice=practice.value
 checking.value=true
 const correct=await (wasPractice?validateChallenge(active.value,code.value):validateQuest(quest.value,code.value))
 if(ticket!==submission)return
 session.value.checked(correct)
 checking.value=false
 if(correct){playEffect('success');setPixelState('success')}else setPixelState('error')
 if(practice.value){if(!correct){result.value='';return}const fresh=!mastered.value.includes(active.value);if(fresh)mastered.value=[...mastered.value,active.value];passed.value=true;result.value=fresh?'Пиксель: Отлично! Ты справилась самостоятельно! +40 XP':'Пиксель: Отлично! Знание закреплено.';return}if(!correct){result.value='';return}const fresh=!done.value.includes(active.value);if(fresh)done.value=[...done.value,active.value];passed.value=true;result.value=fresh?"✨ Магия пробудилась! +"+quest.value.xp+" XP":"✨ Магия пробудилась снова!";dialog.value=({portal:"Портал пробудился! Посмотри, как он сияет.",library:"Книга теперь излучает магический свет.",robot:"Робот ожил! Посмотри на него.",forest:"Лесные ворота открылись!"})[active.value]}
function completeLoops(){setPixelState('success');const fresh=!done.value.includes('loops');if(fresh)done.value=[...done.value,'loops'];dialog.value='Звёздный мост пробудился! Пиксель поздравляет тебя.';result.value=fresh?'✨ Звёздный мост открыт! +150 XP':'✨ Мост снова сияет!';passed.value=true;playEffect('success')}
function completeWhile(){setPixelState('success');const fresh=!done.value.includes('while');if(fresh)done.value=[...done.value,'while'];dialog.value=fresh?'Светлячки проснулись! Ты заработала 150 XP.':'Светлячки снова сияют!';playEffect('success')}
function advanceCrystal(){
 if(arrayCount.value>=crystalStages.length)return
 arrayCount.value++
 if(arrayCount.value===crystalStages.length&&!done.value.includes('arrays')){
  setPixelState('success');done.value=[...done.value,'arrays']
  dialog.value='Сад сияет! Получено достижение «Хранитель кристаллов».'
 }
}
function advanceAlchemy(){
 if(alchemyCount.value>=alchemyStages.length)return
 alchemyCount.value++
 if(alchemyCount.value===alchemyStages.length&&!done.value.includes('alchemy')){
  setPixelState('success');done.value=[...done.value,'alchemy']
  dialog.value='Котёл сияет! Получено достижение «Юный алхимик».'
  playEffect('success')
 }
}
function grantAchievement(id,title){
 if(achievements.value.some(item=>item.id===id))return
 achievements.value=[...achievements.value,{id,title,at:new Date().toISOString()}]
}
const LIBRARY_KEY='code-mystery-magic-library-v1'
function advanceLibrary(){
 if(libraryCount.value>=6)return
 libraryCount.value++
 if(libraryCount.value===6&&!done.value.includes(libraryId)){
  done.value=[...done.value,libraryId]
  grantAchievement('knowledge-keeper','Хранитель знаний')
  dialog.value='Магическая книга открыта! Хранитель знаний · +250 XP'
  setPixelState('celebrate')
  playEffect('success')
 }
}
const SANCTUARY_KEY='code-mystery-sanctuary-v1'
function advanceSanctuary(){
 if(sanctuaryCount.value>=6)return
 sanctuaryCount.value++
 if(sanctuaryCount.value===6&&!done.value.includes(sanctuaryId)){
  done.value=[...done.value,sanctuaryId]
  grantAchievement('sanctuary-keeper','Хранитель волшебных существ')
  dialog.value='Бестиарий восстановлен! Хранитель волшебных существ · +225 XP'
  setPixelState('celebrate')
  playEffect('success')
 }
}
const TOWER_KEY='code-mystery-tower-v1'
function advanceTower(){
 if(towerCount.value>=6)return
 towerCount.value++
 if(towerCount.value===6&&!done.value.includes(towerId)){
  done.value=[...done.value,towerId]
  grantAchievement('tower-engineer','Магический инженер')
  dialog.value='Сердце башни ожило! Магический инженер · +200 XP'
  setPixelState('celebrate')
  playEffect('success')
 }
}
function advanceSpell(){
 if(spellCount.value>=runicStages.length)return
 spellCount.value++
 if(spellCount.value===runicStages.length&&!done.value.includes('functions')){
  setPixelState('celebrate');done.value=[...done.value,'functions']
  grantAchievement('spell-master','Мастер заклинаний')
  dialog.value='Пять рун горят, гримуар раскрыт! Получено достижение «Мастер заклинаний» и 175 XP.'
  playEffect('success')
 }
}
function setPixelState(state){const target=godotFrame.value?.contentWindow;if(godotMode.value&&target)target.postMessage({source:'code-mystery-vue',payload:{type:'pixel_state',state}},window.location.origin)}
function close(){submission++;checking.value=false;active.value=null;setPixelState('idle')}
function key(event){if(event.code==="Escape"&&active.value){event.preventDefault();close()}}
function unlockOnce(){unlockAudio();window.removeEventListener('pointerdown',unlockOnce);window.removeEventListener('keydown',unlockOnce)}
watch(audioSettings,()=>syncAudioVolumes(),{deep:true})
function sendGodotProgress(){const target=godotFrame.value?.contentWindow||document.querySelector('iframe.godot-frame')?.contentWindow;const progress={done:Array.from(done.value),mastered:Array.from(mastered.value),xp:Number(xp.value),arrayCount:arrayCount.value,alchemyCount:alchemyCount.value,libraryCount:libraryCount.value,sanctuaryCount:sanctuaryCount.value,towerCount:towerCount.value,spellCount:spellCount.value};target?.postMessage({source:'code-mystery-vue',payload:{type:'progress_sync',progress}},window.location.origin)}
function sendGodotHello(){const target=godotFrame.value?.contentWindow||document.querySelector('iframe.godot-frame')?.contentWindow;target?.postMessage({source:'code-mystery-vue',payload:{type:'bridge_hello'}},window.location.origin)}
let godotHandshake=null
function stopGodotHandshake(){if(godotHandshake){clearInterval(godotHandshake);godotHandshake=null}}
function startGodotHandshake(){stopGodotHandshake();sendGodotHello();let tries=0;godotHandshake=setInterval(()=>{sendGodotHello();tries+=1;if(tries>=40)stopGodotHandshake()},500)}
function focusGodotFrame(){nextTick(()=>{const frame=godotFrame.value;if(!frame)return;frame.focus();try{frame.contentWindow?.focus();frame.contentDocument?.querySelector('canvas')?.focus()}catch{}})}
function notifyGodotModal(opened){const target=godotFrame.value?.contentWindow;if(target)target.postMessage({source:'code-mystery-vue',payload:{type:'ui_modal',opened}},window.location.origin);if(!opened)focusGodotFrame()}
function startBabylon(){if(!canvas.value||godotMode.value)return;try{world=createWorld(canvas.value,{getGoal:()=>goal.value,onBearing:r=>classic.value=r,onNearby:id=>{nearby.value=id;if(id)dialog.value="Рядом: "+quests.find(q=>q.id===id)?.name+". Нажми E."},onInteract:openQuest,isPaused:()=>!!active.value,isDone:id=>done.value.includes(id),getCrystalCount:()=>arrayCount.value,getLibraryCount:()=>libraryCount.value,getTowerCount:()=>towerCount.value,getRuneCount:()=>spellCount.value})}catch(e){error.value="Не удалось запустить 3D. Проверь поддержку WebGL и аппаратное ускорение браузера.";console.error(e)}}
function toggleGodot(){pose.value=null;yaw.value=0.09;worldPanel.value=false;classic.value=null;godotMode.value=!godotMode.value;bookOpen.value=false;settingsOpen.value=false;if(godotMode.value){world?.dispose();world=null;nextTick(()=>{sendGodotProgress();startGodotHandshake();focusGodotFrame()})}else{stopGodotHandshake();nextTick(startBabylon)}}
function onGodotMessage(event){const message=event.data;if(event.origin!==window.location.origin||event.source!==godotFrame.value?.contentWindow||message?.source!=='code-mystery-godot')return;const payload=message.payload||{}
if(payload.type==='player_state' && Number.isFinite(payload.position?.x) && Number.isFinite(payload.position?.z))
 pose.value={x:payload.position.x,z:payload.position.z,grounded:payload.grounded}
if(payload.type==='camera_state' && Number.isFinite(payload.yaw))yaw.value=payload.yaw
if(payload.type==='ui_panel')worldPanel.value=!!payload.opened
if(payload.type==='godot_ready'){stopGodotHandshake();sendGodotProgress();requestAnimationFrame(sendGodotProgress)}if(payload.type==='quest_request'&&quests.some(q=>q.id===payload.questId))openQuest(payload.questId)}
watch(done,v=>{try{localStorage.setItem("code-mystery-progress-v1",JSON.stringify(v))}catch{};sendGodotProgress()})
watch(mastered,v=>{try{localStorage.setItem('code-mystery-mastery-v1',JSON.stringify(v))}catch{};sendGodotProgress()})
watch(arrayCount,value=>{try{localStorage.setItem(ARRAY_PROGRESS_KEY,String(value))}catch{};sendGodotProgress()})
watch(alchemyCount,value=>{try{localStorage.setItem(ALCHEMY_PROGRESS_KEY,String(value))}catch{};sendGodotProgress()})
watch(libraryCount,value=>{try{localStorage.setItem(LIBRARY_KEY,String(value))}catch{};sendGodotProgress()})
watch(sanctuaryCount,value=>{try{localStorage.setItem(SANCTUARY_KEY,String(value))}catch{};sendGodotProgress()})
watch(towerCount,value=>{try{localStorage.setItem(TOWER_KEY,String(value))}catch{};sendGodotProgress()})
watch(spellCount,value=>{try{localStorage.setItem(SPELL_PROGRESS_KEY,String(value))}catch{};sendGodotProgress()})
watch(achievements,value=>{try{localStorage.setItem(ACHIEVEMENTS_KEY,JSON.stringify(value))}catch{}})
watch([active,bookOpen,settingsOpen],()=>{if(godotMode.value)notifyGodotModal(!!(active.value||bookOpen.value||settingsOpen.value))})
onMounted(()=>{try{const m=JSON.parse(localStorage.getItem('code-mystery-mastery-v1')||'[]');if(Array.isArray(m))mastered.value=[...new Set(m.filter(id=>quests.some(q=>q.id===id)))]}catch{};try{const saved=JSON.parse(localStorage.getItem("code-mystery-progress-v1")||"[]");if(Array.isArray(saved))done.value=saved.filter(id=>quests.some(q=>q.id===id))}catch{}
try{
 const saved=Number(localStorage.getItem(ARRAY_PROGRESS_KEY))
 if(done.value.includes('arrays'))arrayCount.value=crystalStages.length
 else if(Number.isInteger(saved)&&saved>0&&saved<crystalStages.length)arrayCount.value=saved
}catch{}
try{
 const saved=Number(localStorage.getItem(ALCHEMY_PROGRESS_KEY))
 if(done.value.includes('alchemy'))alchemyCount.value=alchemyStages.length
 else if(Number.isInteger(saved)&&saved>0&&saved<alchemyStages.length)alchemyCount.value=saved
}catch{}
try{
 const saved=Number(localStorage.getItem(SPELL_PROGRESS_KEY))
 if(done.value.includes('functions'))spellCount.value=runicStages.length
 else if(Number.isInteger(saved)&&saved>0&&saved<runicStages.length)spellCount.value=saved
}catch{}
try{
 const saved=JSON.parse(localStorage.getItem(ACHIEVEMENTS_KEY)||'[]')
 if(Array.isArray(saved))achievements.value=saved.filter(item=>item&&typeof item.id==='string').map(item=>({id:item.id,title:String(item.title||item.id),at:String(item.at||'')}))
}catch{}
if(done.value.includes(libraryId)){
 libraryCount.value=6
 grantAchievement('knowledge-keeper','Хранитель знаний')
}else try{
 const n=Number(localStorage.getItem(LIBRARY_KEY))
 if(Number.isInteger(n)&&n>0&&n<6)libraryCount.value=n
}catch{}
if(done.value.includes(sanctuaryId)){
 sanctuaryCount.value=6
 grantAchievement('sanctuary-keeper','Хранитель волшебных существ')
}else try{
 const n=Number(localStorage.getItem(SANCTUARY_KEY))
 if(Number.isInteger(n)&&n>0&&n<6)sanctuaryCount.value=n
}catch{}
if(done.value.includes(towerId)){
 towerCount.value=6
 grantAchievement('tower-engineer','Магический инженер')
}else try{
 const n=Number(localStorage.getItem(TOWER_KEY))
 if(Number.isInteger(n)&&n>0&&n<6)towerCount.value=n
}catch{}
if(done.value.includes('functions')&&!achievements.value.some(item=>item.id==='spell-master'))grantAchievement('spell-master','Мастер заклинаний')
if(props.startPortal){openQuest('portal');showLesson.value=false}
nextTick(startBabylon);window.addEventListener("keydown",key);window.addEventListener('message',onGodotMessage);window.addEventListener('pointerdown',unlockOnce);window.addEventListener('keydown',unlockOnce)})
onUnmounted(()=>{world?.dispose();stopGodotHandshake();window.removeEventListener("keydown",key);window.removeEventListener('message',onGodotMessage);window.removeEventListener('pointerdown',unlockOnce);window.removeEventListener('keydown',unlockOnce)})
import StudyHelp from './StudyHelp.vue'
import DraftTools from './DraftTools.vue'
import {useDraft} from './drafts.js'
const session=useDraft(code,()=>challenges[active.value]?active.value:null,()=>Number(practice.value))
import MySolutions from './MySolutions.vue'
watch(code,()=>{passed.value=false;result.value=''},{flush:'sync'})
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
<section class="card"><div class="heading"><h2>Книга приключений</h2><span class="tag">{{done.length}}/{{quests.length}}</span></div><MySolutions/><button v-for="q in quests" :key="q.id" class="quest" @click="openQuest(q.id)"><span>{{pending(q.id)?'↻':mastered.includes(q.id)?'🏆':done.includes(q.id)?'✅':'🔮'}}</span><span><strong>{{q.name}}</strong><small>{{pending(q.id)?"Начать заново":q.topic+" · +"+q.xp+" XP"}}</small></span><b>›</b></button><p class="note">Задания можно открыть в книге. Некоторые артефакты можно найти на карте.</p></section>
<section class="card"><h2>🐉 Пиксель</h2><p class="note">Я буду рядом! После каждого урока попробуй самостоятельное испытание.</p><p class="note">Закреплено тем: {{mastered.length}} / {{Object.keys(challenges).length}}</p></section><section class="card"><h2>🏆 Достижения</h2><p v-if="!achievements.length" class="note">Пока пусто. Восстанови гримуар или башню, чтобы получить первую награду.</p><ul v-else class="achievements"><li v-for="item in achievements" :key="item.id">🏅 {{ item.title }}</li></ul></section><section class="card"><h2>📖 Как играть</h2><p class="note">Подойди к светящемуся предмету, нажми E, прочитай историю и напиши код. Ошибаться можно — подсказки помогут!</p></section></aside>
</main><footer>CODE MYSTERY · Твоя история начинается с одной строки кода ✦</footer>
<div v-if="quest" class="overlay" @wheel.stop @click.self="close"><section class="card modal" role="dialog" aria-modal="true" aria-labelledby="quest-title"><button class="close" @click="close" aria-label="Закрыть">✕</button><small class="purple">МИССИЯ · {{quest.topic}} · +{{quest.xp}} XP<span v-if="quest.duration"> · {{quest.duration}}</span></small><h2 id="quest-title">{{quest.name}}</h2><template v-if="retryTask">
  <h3>{{retryTask.title}}</h3>
  <pre v-if="retryTask.given">{{retryTask.given}}</pre>
  <p>{{retryTask.instruction}}</p><p>{{retryTask.example}}</p>
  <Rehearsal :key="retryTask.key" :task="retryTask"/>
  <button class="muted" @click="retryKey=''">К обычному уроку</button>
</template><FirstSteps v-else-if="showLesson && quest.id==='portal'" @finish="showLesson=false"/><LessonMovie v-else-if="showLesson"  :id="quest.id" @finish="showLesson=false" @pixel-state="setPixelState"/><LoopPractice v-else-if="quest.id==='loops'" @complete="completeLoops" @repeat="showLesson=true"/><ArrayPractice v-else-if="quest.id==='arrays'" :count="arrayCount" @advance="advanceCrystal" @repeat="showLesson=true" @close="close"/><AlchemyPractice v-else-if="quest.id==='alchemy'" :count="alchemyCount" @advance="advanceAlchemy" @repeat="showLesson=true" @close="close"/><LibraryPractice v-else-if="quest.id===libraryId" :count="libraryCount" @advance="advanceLibrary" @repeat="showLesson=true" @close="close" @pixel-state="setPixelState"/><SanctuaryPractice v-else-if="quest.id===sanctuaryId" :count="sanctuaryCount" @advance="advanceSanctuary" @repeat="showLesson=true" @close="close" @pixel-state="setPixelState"/><TowerPractice v-else-if="quest.id===towerId" :count="towerCount" @advance="advanceTower" @repeat="showLesson=true" @close="close" @pixel-state="setPixelState"/><RunicHallPractice v-else-if="quest.id==='functions'" :count="spellCount" @advance="advanceSpell" @repeat="showLesson=true" @close="close" @pixel-state="setPixelState"/><WhilePractice v-else-if="quest.id==='while'" @complete="completeWhile" @repeat="showLesson=true"/><template v-else><button class="muted" @click="practice=false;passed=false;showLesson=true;result=''">📖 Повторить объяснение</button><p>{{practice?challenge.description:quest.description}}</p><p class="note" v-if="session">{{session.task.example}}</p><StudyHelp v-if="session" :task="session.task"/><label for="spell">Твой магический код:</label><textarea :disabled="checking" id="spell" v-model="code" maxlength="2000" placeholder="Напиши свой код самостоятельно…" spellcheck="false"></textarea><DraftTools :session="session" :busy="checking"/><div class="modal-actions"><button class="muted" @click="close">На карту</button><button :disabled="checking" @click="solve">▶ Применить заклинание</button></div><p v-if="result" class="result" role="status">{{result}}</p><button v-if="passed&&!practice" class="muted" @click="close">Посмотреть изменения в мире</button><button v-if="passed&&!practice" @click="startPractice">Самостоятельное испытание · +40 XP →</button><button v-if="passed&&practice" @click="close">Вернуться в Академию</button><small class="note">Код проверяется в отдельной среде с ограничением времени.</small></template></section></div>
<button v-if="godotMode&&!bookOpen&&!settingsOpen&&!quest" class="open-solutions" @click="bookOpen=true">📖 Мои решения</button>
<div v-if="godotMode&&bookOpen" class="overlay hud-panel" @wheel.stop @click.self="bookOpen=false"><section class="card modal" role="dialog" aria-modal="true" aria-label="Книга приключений"><button class="close" @click="bookOpen=false">×</button><small class="purple">АКАДЕМИЯ · ТЕКУЩАЯ ГЛАВА</small><h2>Книга приключений</h2><MySolutions/><p class="note">Выбери найденную учебную точку. Пиксель поможет понять тему, но ответ придётся написать самостоятельно.</p><button v-for="q in quests" :key="q.id" class="quest" @click="bookOpen=false;openQuest(q.id)"><span>{{pending(q.id)?'↻':done.includes(q.id)?'✓':'✧'}}</span><span><strong>{{q.name}}</strong><small>{{pending(q.id)?"Начать заново":q.topic+" · +"+q.xp+" XP"}}</small></span><b>›</b></button></section></div>
<div v-if="settingsOpen" class="overlay hud-panel" @wheel.stop @click.self="settingsOpen=false"><section class="card modal" role="dialog" aria-modal="true" aria-label="Настройки"><button class="close" @click="settingsOpen=false">×</button><small class="purple">АКАДЕМИЯ · УПРАВЛЕНИЕ</small><h2>Настройки</h2><p>WASD — движение · Shift — бег · Space — прыжок</p><p>Мышь — камера · Esc — освободить курсор · E — исследовать точку</p><div class="audio-settings"><h3>Звук и озвучка</h3><label class="check"><input type="checkbox" v-model="audioSettings.sound"> Общий звук</label><label class="check"><input type="checkbox" v-model="audioSettings.voice"> Голос Пикселя</label><label>Общая громкость <input type="range" min="0" max="1" step="0.05" v-model.number="audioSettings.master" aria-label="Общая громкость"></label><label>Музыка <input type="range" min="0" max="1" step="0.05" v-model.number="audioSettings.music" aria-label="Громкость музыки"></label><label>Эффекты <input type="range" min="0" max="1" step="0.05" v-model.number="audioSettings.effects" aria-label="Громкость эффектов"></label><label>Голос <input type="range" min="0" max="1" step="0.05" v-model.number="audioSettings.voiceVolume" aria-label="Громкость голоса"></label><p class="note">Настройки сохраняются автоматически. Звук включается после первого касания или нажатия клавиши — так требуют браузеры.</p><button class="muted" @click="resetAudioSettings();unlockAudio()">Вернуть звук по умолчанию</button></div><p class="note">Учебный прогресс сохраняется автоматически в текущем профиле.</p></section></div>
</div>
</template>
