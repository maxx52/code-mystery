<script setup>
import { computed,ref,onMounted,onUnmounted,watch,nextTick } from 'vue'
import { quests,validateQuest } from './quests.js'
import LessonMovie from './LessonMovie.vue'
import { createWorld } from './world3d.js'
const canvas=ref(null),done=ref([]),active=ref(null),code=ref(""),result=ref(""),nearby=ref(null),error=ref(""),dialog=ref("Добро пожаловать! Исследуй Академию и раскрой тайны магического кода.")
const showLesson=ref(true)
let world=null
const xp=computed(()=>quests.filter(q=>done.value.includes(q.id)).reduce((sum,q)=>sum+q.xp,0))
const level=computed(()=>Math.floor(xp.value/150)+1)
const quest=computed(()=>quests.find(q=>q.id===active.value))
function move(x,z){if(!active.value)world?.move(x,z)}
function interact(){if(!nearby.value){dialog.value="Подойди к светящемуся предмету.";return}openQuest(nearby.value)}
function openQuest(id){showLesson.value=true;active.value=id;code.value=quests.find(q=>q.id===id)?.starter||"";result.value=""}
function solve(){if(!quest.value)return;if(!validateQuest(quest.value,code.value)){result.value="Заклинание не сработало. Проверь код и воспользуйся подсказкой.";return}if(!done.value.includes(active.value))done.value=[...done.value,active.value];result.value="✨ Магия пробудилась! +"+quest.value.xp+" XP";dialog.value=quest.value.name+" — выполнено!"}
function close(){active.value=null}
function key(event){if(event.code==="Escape"&&active.value){event.preventDefault();close()}}
watch(done,v=>{try{localStorage.setItem("code-mystery-progress-v1",JSON.stringify(v))}catch{}})
onMounted(()=>{try{const saved=JSON.parse(localStorage.getItem("code-mystery-progress-v1")||"[]");if(Array.isArray(saved))done.value=saved.filter(id=>quests.some(q=>q.id===id))}catch{}
nextTick(()=>{try{world=createWorld(canvas.value,{onNearby:id=>{nearby.value=id;if(id)dialog.value="Рядом: "+quests.find(q=>q.id===id)?.name+". Нажми E."},onInteract:openQuest,isPaused:()=>!!active.value,isDone:id=>done.value.includes(id)})}catch(e){error.value="Не удалось запустить 3D. Проверь поддержку WebGL и аппаратное ускорение браузера.";console.error(e)}});window.addEventListener("keydown",key)})
onUnmounted(()=>{world?.dispose();window.removeEventListener("keydown",key)})
</script>
<template>
<div class="shell">
<header class="topbar"><div class="brand"><span class="star">✦</span><div><h1>CODE MYSTERY</h1><p>Академия тайного кода · Глава I</p></div></div><div class="stats"><span>💎 {{xp}} XP</span><span>✦ Уровень {{level}}</span><span>🏆 {{done.length}}/4</span></div></header>
<main class="layout"><section class="card world"><div class="heading"><div><h2>Затерянная Академия</h2><p>Исследуй мир и возвращай ему магию!</p></div><span class="tag">МИР 01</span></div>
<div class="viewport"><canvas ref="canvas" tabindex="0" aria-label="Трёхмерный мир Академии"></canvas><p v-if="error" class="note">{{error}}</p></div>
<div class="dialog"><span>🔮</span><p>{{dialog}}</p></div>
<div class="controls"><small>WASD — движение · Shift — бег · Space — прыжок · E — взаимодействие · мышь — камера</small><button :disabled="!nearby" @click="interact">{{nearby?'✧ Исследовать':'Подойди к артефакту'}}</button></div>
<div class="dpad"><button @click="move(0,-1)">↑</button><div><button @click="move(-1,0)">←</button><button @click="move(0,1)">↓</button><button @click="move(1,0)">→</button></div></div>
</section>
<aside><section class="card profile"><div class="avatar">🧙‍♀️</div><div><h2>Искательница</h2><p>Ученица тайного кода</p><div class="bar"><span :style="{width:(xp%150)/150*100+'%'}"></span></div><small>Уровень {{level}} · {{xp}} опыта</small></div></section>
<section class="card"><div class="heading"><h2>Книга приключений</h2><span class="tag">{{done.length}}/4</span></div><button v-for="q in quests" :key="q.id" class="quest" @click="openQuest(q.id)"><span>{{done.includes(q.id)?'✅':'🔮'}}</span><span><strong>{{q.name}}</strong><small>{{q.topic}} · +{{q.xp}} XP</small></span><b>›</b></button><p class="note">Задания можно открыть здесь или найти на карте.</p></section>
<section class="card"><h2>📖 Как играть</h2><p class="note">Подойди к светящемуся предмету, нажми E, прочитай историю и напиши код. Ошибаться можно — подсказки помогут!</p></section></aside>
</main><footer>CODE MYSTERY · Твоя история начинается с одной строки кода ✦</footer>
<div v-if="quest" class="overlay" @click.self="close"><section class="card modal" role="dialog" aria-modal="true" aria-labelledby="quest-title"><button class="close" @click="close" aria-label="Закрыть">✕</button><small class="purple">МИССИЯ · {{quest.topic}} · +{{quest.xp}} XP</small><h2 id="quest-title">{{quest.name}}</h2><LessonMovie v-if="showLesson" :id="quest.id" @finish="showLesson=false"/><template v-else><button class="muted" @click="showLesson=true">📖 Повторить объяснение</button><p>{{quest.description}}</p><label for="spell">Твой магический код:</label><textarea id="spell" v-model="code" maxlength="2000" spellcheck="false"></textarea><details><summary>💡 Подсказка</summary><pre>{{quest.hint}}</pre></details><div class="modal-actions"><button class="muted" @click="close">На карту</button><button @click="solve">▶ Применить заклинание</button></div><p v-if="result" class="result" role="status">{{result}}</p><small class="note">Проверка кода выполняется без запуска произвольного JavaScript.</small></template></section></div>
</div>
</template>