<script setup>
import {libraryId} from './magicLibrary.js'
import {sanctuaryId} from './sanctuary.js'
import { towerId } from './tower.js'
import {ref,computed,watch,onUnmounted} from 'vue'

import {lessonGuide} from './lessonGuide.js'
import {crystalColors} from './arrayPractice.js'
import {alchemySceneMs} from './alchemyPractice.js'
import {runicSceneMs, runicColors} from './runicHall.js'
import {audioSettings, channelVolume} from './audioSettings.js'
const props=defineProps({id:String,page:{type:Number,default:0},reading:Boolean})
const emit=defineEmits(['finish','pixel-state'])
const index=ref(props.page),playing=ref(false),sound=ref(audioSettings.voice)
import {framesFor} from './pages.js'
const frames=computed(()=>framesFor(props.id))
watch(()=>props.page,n=>{pause();index.value=n})
const frame=computed(()=>frames.value[index.value])
const arrayMovieActive=computed(()=>props.id==='arrays')
const alchemyMovieActive=computed(()=>props.id==='alchemy')
const runicMovieActive=computed(()=>props.id==='functions')
const recordedMovie=computed(()=>arrayMovieActive.value||alchemyMovieActive.value||runicMovieActive.value||props.id===towerId||props.id===sanctuaryId||props.id===libraryId)
const sceneMs=computed(()=>props.id===libraryId?[13000,12000,14000,12000,11500,11000,12500]:props.id===sanctuaryId?Array(7).fill(12000):arrayMovieActive.value?[16400,14000,15100,13700,13500,15000]:alchemyMovieActive.value?alchemySceneMs:props.id===towerId?[10300,10100,8600,11600,8800,9800,9800,10700]:runicSceneMs)
let timer=null, audio=null
function stopVoice(){
 if(audio){audio.onplay=audio.onended=null;audio.pause();audio=null}
 if('speechSynthesis' in window){window.speechSynthesis.cancel();window.speechSynthesis.resume()}
 emit('pixel-state','idle')
}
let deadline=0, remaining=0
function pause(){playing.value=false;remaining=0;clearTimeout(timer);stopVoice()}
function suspend(){
 playing.value=false
 remaining=Math.max(1,deadline-performance.now())
 clearTimeout(timer)
 audio?.pause()
 window.speechSynthesis?.pause()
 emit('pixel-state','idle')
}
function narrate(){
 stopVoice()
 if(playing.value)emit('pixel-state','explain')
 if(!audioSettings.sound||!sound.value||!frame.value)return
 if(recordedMovie.value){
  audio=new Audio('/audio/'+(arrayMovieActive.value?'crystals':alchemyMovieActive.value?'alchemy':props.id===libraryId?libraryId:props.id===sanctuaryId?'sanctuary':props.id===towerId?'tower':'spells')+'/'+(index.value+1)+'.wav')
  audio.volume=channelVolume('voice')
  audio.onplay=()=>emit('pixel-state','speaking')
  audio.onended=()=>emit('pixel-state','idle')
  audio.play().catch(()=>{})
  return
 }
 if(!('speechSynthesis' in window))return
 const utterance=new SpeechSynthesisUtterance(frame.value[2])
 utterance.lang='ru-RU'
 utterance.rate=.88
 utterance.volume=channelVolume('voice')
 const voice=window.speechSynthesis.getVoices().find(voice=>voice.lang.startsWith('ru'))
 if(voice)utterance.voice=voice
 utterance.onstart=()=>emit('pixel-state','speaking')
 utterance.onend=()=>emit('pixel-state','idle')
 utterance.onerror=()=>emit('pixel-state','idle')
 window.speechSynthesis.speak(utterance)
}
function schedule(){
 clearTimeout(timer)
 if(!playing.value||!frame.value)return
 const ms=remaining||(recordedMovie.value?sceneMs.value[index.value]:Math.max(8000,frame.value[2].length*85))
 deadline=performance.now()+ms
 remaining=0
 timer=setTimeout(()=>{
   if(index.value<frames.value.length-1)index.value++
   else {pause();started.value=false}
 },ms)
}
const started=ref(false)
function play(){
 if(playing.value)return suspend()
 started.value=true
 playing.value=true
 if(remaining){
   if(audio)audio.play().catch(()=>{})
   else window.speechSynthesis?.resume()
 }else narrate()
 schedule()
}
function replay(){
 pause()
 started.value=false
 index.value=0
 play()
}
function go(i){pause();index.value=Math.max(0,Math.min(frames.value.length-1,i));narrate()}
function toggleSound(){sound.value=!sound.value;if(sound.value)narrate();else stopVoice()}
watch(index,()=>{if(playing.value){narrate();schedule()}},{flush:"sync"})
watch(()=>props.id,()=>{pause();index.value=0;sound.value=audioSettings.voice})
watch(()=>audioSettings.voice,v=>{sound.value=v;if(!v)stopVoice()})
watch(()=>audioSettings.sound,v=>{if(!v)stopVoice()})
defineExpose({pause})
onUnmounted(pause)
</script>
<template>
<section v-if="frame" class="lesson-movie">
<div class="movie-top"><span>✦ УРОК АКАДЕМИИ</span><span>{{index+1}} / {{frames.length}}</span></div>
<div class="movie-stage" :key="id+'-'+index">
<div class="movie-stars"><i v-for="n in 16" :key="n" :style="{left:(n*37%100)+'%',top:(n*23%100)+'%',animationDelay:(n%5*.3)+'s'}">✦</i></div>
<div class="movie-orbit"></div><div class="movie-orbit second"></div>
<div v-if="arrayMovieActive" class="bridge-scene" aria-label="Пиксель у пяти погасших кристаллов"><span class="movie-symbol">🐉</span><b v-for="color in crystalColors" :key="color" class="movie-gem" :style="{color}">◆</b></div>
<div v-else-if="alchemyMovieActive" class="alchemy-scene" aria-label="Алхимическая лаборатория: котёл, книги и светящиеся кристаллы"><span>🐉</span><b class="movie-kettle">🧪</b><i v-for="n in 5" :key="n" :style="{animationDelay:(n-1)*.5+'s'}">{{n%2?'✦':'◆'}}</i><span>📚</span></div>
<div v-else-if="id===libraryId" class="library-film" :class="['shot-'+index,{paused:!playing}]" :key="index">
 <span class="reader">{{index<3?'🧙‍♀️':'🐉'}}</span>
 <div v-if="index===0" class="gate">🕯️ 🚪 🕯️</div>
 <div v-else-if="index<6" class="volumes">
  <i v-for="(v,i) in ['📕','📘','📗','📘']" :key="i" :style="{'--n':i}">{{v}}<small v-if="index===5">{{[2,5,1,3][i]}}</small></i>
  <span v-if="index===2||index===3" class="lens">🔎</span>
  <strong v-if="index===5">🪙 11</strong>
 </div>
 <div v-else class="gate">📖 <i v-for="i in 6" :key="i" :style="{'--n':i}">✦</i></div>
</div>
<div v-else-if="id===sanctuaryId" class="sanctuary-film" :key="index"><span>🧙‍♀️</span>{{['🌳 ⛩️ 🌳','🐲 🦄 🐦‍🔥','📖 💔','🐲 ⚡','📜 ✨','📜 📜 📜','📖 🌟'][index]}} 🐉</div>
<div v-else-if="id===towerId" class="machine-film" :class="{running:index===2||index>=4}" :key="index">
<span>{{index===0?'🧙‍♀️':'🐉'}}</span>
<b>⚙</b><i>{{['✧','—','3','7 ?','level','3 → 7','7','✦'][index]}}</i><b>⚙</b>
</div>
<div v-else-if="runicMovieActive" :key="index" class="runic-scene" :class="'spell-shot-'+index" aria-label="Зал древних заклинаний: парящий гримуар и пять рун"><span class="approach">🧙‍♀️</span><span class="movie-grimoire">{{ index < 2 ? "📖" : "📕" }}</span><span class="caster">🐉</span><b v-for="(color,i) in runicColors" :key="color" class="movie-rune" :style="{color,animationDelay:(i*.4)+'s'}">✦</b><span>🕯️</span></div>
<div v-else-if="id==='loops'||id==='while'" class="bridge-scene" aria-label="Волшебные плиты появляются одна за другой"><span>🐉</span><i v-for="n in 3" :key="n" :style="{animationDelay:(n-1)*1.2+'s'}">{{id==='while'?'✨':'✦'}}</i><span>{{id==='while'?'🌲':'🏰'}}</span></div><div v-else class="movie-symbol">{{frame[0]}}</div>
<div class="movie-meter"><div :style="{width:frame[4]+'%'}"></div></div>
<strong>{{frame[1]}}</strong>
</div>
<p class="movie-narration">{{frame[2]}}</p>
<pre v-if="frame[3]" class="movie-code">{{frame[3]}}</pre>
<div v-if="reading"><button @click="narrate">Послушать объяснение</button> <button @click="pause">Остановить</button></div>
<div v-else class="movie-nav"><button @click="replay">С начала</button><button @click="go(index-1)" :disabled="index===0">←</button><button @click="play">{{playing?'Пауза':started?'Продолжить':'Начать просмотр'}}</button><button @click="go(index+1)" :disabled="index===frames.length-1">→</button><button class="muted" @click="narrate">🔊 Прослушать</button><button class="muted" @click="toggleSound">{{sound?'🔇 Выключить озвучку':'🔊 Включить озвучку'}}</button><button v-if="playing" class="muted" @click="pause">⏹ Стоп</button></div>
<div v-if="!reading" class="movie-dots"><button v-for="(_,i) in frames" :key="i" :class="{selected:i===index}" :aria-label="'Сцена '+(i+1)" @click="go(i)"></button></div>
<details v-if="lessonGuide[id]" class="syntax-guide"><summary>Разобрать синтаксис с Пикселем</summary><article v-for="[title, analogy, sample, breakdown] in lessonGuide[id]" :key="title"><h3>{{ title }}</h3><p>{{ analogy }}</p><pre class="movie-code">{{ sample }}</pre><p>{{ breakdown }}</p></article></details>
<button v-if="!reading" class="movie-finish" @click="pause();emit('finish')">Пропустить вступление</button>
<small v-if="!recordedMovie" class="note">Озвучка включена по умолчанию и запускается после нажатия кнопки — так требуют браузеры. Голос и громкость можно изменить в настройках звука.</small>
</section>
</template>
<style scoped>
.syntax-guide{margin:12px 0}.syntax-guide summary{cursor:pointer}.syntax-guide article{margin:14px 0}.movie-gem{font-size:clamp(20px,5vw,41px);filter:saturate(.6);opacity:.55}
.bridge-scene{z-index:2;display:flex;gap:8px;align-items:end;font-size:30px}.bridge-scene i{display:grid;place-items:center;width:44px;height:38px;border:2px solid #e6ceff;border-radius:8px;background:#a370e2;box-shadow:0 0 18px #d39bff;animation:tile-appear 3.6s infinite backwards;font-style:normal}
.alchemy-scene{z-index:2;display:flex;gap:10px;align-items:end;font-size:30px}.alchemy-scene i{font-style:normal;color:#8cf5cb;text-shadow:0 0 10px #6be4f5;animation:alchemy-bubble 2.8s infinite}.alchemy-scene .movie-kettle{font-size:52px;filter:drop-shadow(0 0 16px #7b4ad8);animation:float 3s ease-in-out infinite}@keyframes alchemy-bubble{0%{opacity:.2;transform:translateY(10px)}45%{opacity:1}100%{opacity:0;transform:translateY(-26px)}}.runic-scene{z-index:2;display:flex;gap:9px;align-items:center;font-size:26px}.runic-scene .movie-grimoire{font-size:52px;filter:drop-shadow(0 0 18px #ffd76b);animation:float 3.4s ease-in-out infinite}.runic-scene .movie-rune{font-style:normal;text-shadow:0 0 14px currentColor;animation:rune-glow 3.2s infinite}@keyframes rune-glow{0%,100%{opacity:.35;transform:translateY(3px)}50%{opacity:1;transform:translateY(-5px)}}@keyframes tile-appear{0%,15%{opacity:.15;transform:translateY(12px)}30%,85%{opacity:1;transform:translateY(0)}100%{opacity:.2}}@media(prefers-reduced-motion:reduce){.bridge-scene i{animation:none}}.lesson-movie{margin:16px 0}.movie-top{display:flex;justify-content:space-between;font-size:12px;color:#d4b8ff;letter-spacing:1px}.movie-stage{height:220px;position:relative;overflow:hidden;border:1px solid #7357ae;border-radius:16px;margin:12px 0;background:radial-gradient(ellipse at 50% 45%,#6544a9,#211740 65%,#110f29);display:flex;flex-direction:column;align-items:center;justify-content:center;gap:12px}.movie-stage strong{z-index:2;color:#fff4d2;font-size:20px;text-shadow:0 2px 6px #000}.movie-symbol{font-size:76px;z-index:2;animation:float 3s ease-in-out infinite;filter:drop-shadow(0 0 16px #cf91ff)}.movie-stars i{position:absolute;color:#e3c9ff;animation:twinkle 2s infinite;opacity:.5}.movie-orbit{position:absolute;width:155px;height:155px;border:2px solid #cfa3ff88;border-radius:50%;box-shadow:0 0 30px #a95dff66;animation:pulse 3s infinite}.movie-orbit.second{width:195px;height:195px;border-style:dashed;animation:pulse 4s infinite reverse}.movie-meter{width:160px;height:8px;background:#1a102f;border-radius:8px;overflow:hidden;z-index:2}.movie-meter div{height:100%;background:linear-gradient(90deg,#6be4f5,#edb5ff);transition:width .6s}.movie-narration{min-height:70px;color:#e7dafa}.movie-code{white-space:pre-wrap;background:#100d1a;padding:15px;border-radius:10px;color:#a8ffdb;font:15px Consolas,monospace}.movie-nav{display:flex;gap:7px;flex-wrap:wrap}.movie-dots{display:flex;justify-content:center;gap:8px;margin:14px}.movie-dots button{padding:0;width:10px;height:10px;border-radius:50%;background:#64537c}.movie-dots .selected{background:#d7b3ff}.movie-finish{width:100%}@keyframes float{50%{transform:translateY(-9px)}}@keyframes pulse{50%{transform:scale(1.13);opacity:.5}}@keyframes twinkle{50%{opacity:1}}@media(prefers-reduced-motion:reduce){.movie-symbol,.movie-orbit,.movie-stars i{animation:none}}

.runic-scene .approach,.runic-scene .caster{display:inline-block;font-size:32px}
.spell-shot-0 .approach{animation:approachBook 6s ease-out both}
.spell-shot-1 b.movie-rune{animation:fadeRune 1.8s forwards}
.runic-scene:is(.spell-shot-2,.spell-shot-3,.spell-shot-4,.spell-shot-5) b.movie-rune{animation:none;opacity:.22}
.spell-shot-2 .caster,.spell-shot-4 .caster{animation:castStar 1.7s ease-in-out infinite}
@keyframes approachBook{from{transform:translateX(-90px) scale(.5)}}
@keyframes fadeRune{to{opacity:.22;filter:grayscale(1)}}
@keyframes castStar{50%{transform:translateY(-13px) rotate(15deg);filter:drop-shadow(0 0 9px cyan)}}

.machine-film{display:flex;align-items:center;gap:14px;z-index:3;font-size:38px;color:#908fac}
.machine-film span{animation:approachBook 4s ease-out both}
.machine-film i{padding:5px 16px;background:#1a213f;border-radius:20px;font:700 19px monospace}
.machine-film.running{color:#ffda77}.machine-film.running b{animation:gearSpin 3s linear infinite}
.machine-film.running i{animation:energy 2.4s ease-in-out infinite;color:#73ffea}
@keyframes gearSpin{to{transform:rotate(360deg)}}@keyframes energy{50%{transform:translateX(12px);box-shadow:0 0 25px #67f4dc}}
.sanctuary-film{z-index:2;font-size:clamp(23px,5vw,46px);animation:approachBook 2s, float 3s infinite}.sanctuary-film span{display:inline-block;animation:approachBook 4s}
.library-film{display:flex;align-items:center;justify-content:center;gap:14px;z-index:2;font-size:clamp(23px,5vw,41px);position:relative;min-height:110px}
.library-film .reader{animation:move-reader 4s both,float 3s 4s infinite}
.library-film .volumes{display:flex;position:relative;border-bottom:5px solid #b58546;box-shadow:0 12px 12px -11px #ffbd51}
.library-film i{display:inline-block;font-style:normal;animation:open-volume 1s calc(.5s + var(--n)*.55s) both}
.library-film .lens{position:absolute;left:0;top:-.7em;animation:browse 8s 2s both}
.shot-3 .lens{animation:locate 4s 1s both}
.shot-3 i:nth-child(2),.shot-4 i:nth-child(even){animation:lift-volume 2s calc(2s + var(--n)*.7s) both}
.shot-4 i:nth-child(odd){animation:fade-volume 2s 3s both}
.shot-5 i small{display:block;color:#ffdd88;text-align:center;font-size:.45em}
.shot-5 i{animation:fade-volume 1s calc(3s + var(--n)*1s) both}
.shot-5 strong{position:absolute;inset:30% 0;text-align:center;font-size:.7em;animation:open-volume 1s 7s both}
.shot-6 i{color:#ffdc82;text-shadow:0 0 15px gold;font-size:.7em;animation-delay:calc(1s + var(--n)*1s)}
.library-film.paused *{animation:none}
@keyframes move-reader{from{transform:translateX(-140px);opacity:0}to{transform:translateX(0);opacity:1}}
@keyframes open-volume{from{transform:translateY(-28px) scale(.5);opacity:0}to{transform:none;opacity:1}}
@keyframes lift-volume{to{transform:translateY(-25px);filter:drop-shadow(0 0 10px aqua)}}
@keyframes browse{50%{left:76%}100%{left:0}}
@keyframes locate{to{left:25%}}
@keyframes fade-volume{to{opacity:.17}}
</style>
