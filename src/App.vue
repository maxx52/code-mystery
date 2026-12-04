<script setup>
import { computed,ref,onMounted,onUnmounted,watch,nextTick } from 'vue'
import { quests,validateQuest } from './quests.js'
const TILE=48
const map=[
"################",
"#..............#",
"#..####........#",
"#..#..#........#",
"#..#..#...###..#",
"#..####...#.#..#",
"#.........###..#",
"#..............#",
"#....####......#",
"#....#..#......#",
"#....####......#",
"#..............#",
"################"]
const objects=[{x:8,y:3,icon:"🌀",id:"portal"},{x:4,y:7,icon:"📜",id:"library"},{x:12,y:8,icon:"🤖",id:"robot"},{x:8,y:10,icon:"🌲",id:"forest"}]
const canvas=ref(null),player=ref({x:2,y:7}),done=ref([]),active=ref(null),code=ref(""),result=ref(""),dialog=ref("Добро пожаловать! Исследуй Академию и раскрой тайны магического кода.")
const xp=computed(()=>quests.filter(q=>done.value.includes(q.id)).reduce((sum,q)=>sum+q.xp,0))
const level=computed(()=>Math.floor(xp.value/150)+1)
const quest=computed(()=>quests.find(q=>q.id===active.value))
const nearby=computed(()=>objects.find(o=>Math.abs(player.value.x-o.x)+Math.abs(player.value.y-o.y)<=1))
function draw(){
 const c=canvas.value;if(!c)return
 const ctx=c.getContext("2d");if(!ctx)return
 c.width=map[0].length*TILE;c.height=map.length*TILE
 ctx.textAlign="center";ctx.textBaseline="middle"
 for(let y=0;y<map.length;y++)for(let x=0;x<map[y].length;x++){
 const wall=map[y][x]==="#"
 ctx.fillStyle=wall?(x+y)%2?"#39314d":"#47395b":(x+y)%2?"#263445":"#2b3a4b"
 ctx.fillRect(x*TILE,y*TILE,TILE,TILE)
 ctx.strokeStyle="#ffffff08";ctx.strokeRect(x*TILE,y*TILE,TILE,TILE)
 if(wall){ctx.font="20px sans-serif";ctx.fillStyle="#a08abb";ctx.fillText("✦",x*TILE+24,y*TILE+24)}
 }
 for(const o of objects){ctx.fillStyle=done.value.includes(o.id)?"#21714e88":"#9b69eb77";ctx.beginPath();ctx.arc(o.x*TILE+24,o.y*TILE+24,22,0,Math.PI*2);ctx.fill();ctx.font="30px sans-serif";ctx.fillText(o.icon,o.x*TILE+24,o.y*TILE+24)}
 ctx.fillStyle="#a987fa";ctx.beginPath();ctx.arc(player.value.x*TILE+24,player.value.y*TILE+24,19,0,Math.PI*2);ctx.fill()
 ctx.font="29px sans-serif";ctx.fillText("🧙‍♀️",player.value.x*TILE+24,player.value.y*TILE+24)
}
function move(dx,dy){if(active.value)return;const x=player.value.x+dx,y=player.value.y+dy;if(map[y]?.[x]!==".")return;player.value={x,y};if(nearby.value)dialog.value="Рядом магический объект. Нажми E или «Исследовать»."}
function interact(){if(!nearby.value){dialog.value="Подойди к светящемуся предмету.";return}openQuest(nearby.value.id)}
function openQuest(id){active.value=id;code.value=quests.find(q=>q.id===id)?.starter||"";result.value=""}
function solve(){if(!quest.value)return;if(!validateQuest(quest.value,code.value)){result.value="Заклинание не сработало. Проверь код и воспользуйся подсказкой.";return}if(!done.value.includes(active.value))done.value=[...done.value,active.value];result.value="✨ Магия пробудилась! +"+quest.value.xp+" XP";dialog.value=quest.value.name+" — выполнено!"}
function close(){active.value=null}
function key(event){
 if(event.code==="Escape" && active.value){event.preventDefault();close();return}
 if(event.isComposing || event.ctrlKey || event.altKey || event.metaKey || event.target?.closest?.("input,textarea,select,[contenteditable=true]") || active.value)return
 const directions={ArrowUp:[0,-1],KeyW:[0,-1],ArrowDown:[0,1],KeyS:[0,1],ArrowLeft:[-1,0],KeyA:[-1,0],ArrowRight:[1,0],KeyD:[1,0]}
 const direction=directions[event.code]
 if(direction){event.preventDefault();move(...direction);return}
 if(event.code==="KeyE"&&!event.repeat){event.preventDefault();interact()}
}
watch([player,done],draw,{deep:true})
watch(done,v=>{try{localStorage.setItem("code-mystery-progress-v1",JSON.stringify(v))}catch{}})
onMounted(()=>{try{const saved=JSON.parse(localStorage.getItem("code-mystery-progress-v1")||"[]");if(Array.isArray(saved))done.value=saved.filter(id=>quests.some(q=>q.id===id))}catch{}nextTick(draw);window.addEventListener("keydown",key)})
onUnmounted(()=>window.removeEventListener("keydown",key))
</script>
<template>
<div class="shell">
<header class="topbar"><div class="brand"><span class="star">✦</span><div><h1>CODE MYSTERY</h1><p>Академия тайного кода · Глава I</p></div></div><div class="stats"><span>💎 {{xp}} XP</span><span>✦ Уровень {{level}}</span><span>🏆 {{done.length}}/4</span></div></header>
<main class="layout"><section class="card world"><div class="heading"><div><h2>Затерянная Академия</h2><p>Исследуй мир и возвращай ему магию!</p></div><span class="tag">МИР 01</span></div>
<div class="viewport"><canvas ref="canvas" aria-label="Карта Академии, управляемая с клавиатуры"></canvas></div>
<div class="dialog"><span>🔮</span><p>{{dialog}}</p></div>
<div class="controls"><small>WASD / стрелки — движение · E — взаимодействие</small><button :disabled="!nearby" @click="interact">{{nearby?'✧ Исследовать':'Подойди к артефакту'}}</button></div>
<div class="dpad"><button @click="move(0,-1)">↑</button><div><button @click="move(-1,0)">←</button><button @click="move(0,1)">↓</button><button @click="move(1,0)">→</button></div></div>
</section>
<aside><section class="card profile"><div class="avatar">🧙‍♀️</div><div><h2>Кира</h2><p>Ученица тайного кода</p><div class="bar"><span :style="{width:(xp%150)/150*100+'%'}"></span></div><small>Уровень {{level}} · {{xp}} опыта</small></div></section>
<section class="card"><div class="heading"><h2>Книга приключений</h2><span class="tag">{{done.length}}/4</span></div><button v-for="q in quests" :key="q.id" class="quest" @click="openQuest(q.id)"><span>{{done.includes(q.id)?'✅':'🔮'}}</span><span><strong>{{q.name}}</strong><small>{{q.topic}} · +{{q.xp}} XP</small></span><b>›</b></button><p class="note">Задания можно открыть здесь или найти на карте.</p></section>
<section class="card"><h2>📖 Как играть</h2><p class="note">Подойди к светящемуся предмету, нажми E, прочитай историю и напиши код. Ошибаться можно — подсказки помогут!</p></section></aside>
</main><footer>CODE MYSTERY · Твоя история начинается с одной строки кода ✦</footer>
<div v-if="quest" class="overlay" @click.self="close"><section class="card modal" role="dialog" aria-modal="true" aria-labelledby="quest-title"><button class="close" @click="close" aria-label="Закрыть">✕</button><small class="purple">МИССИЯ · {{quest.topic}} · +{{quest.xp}} XP</small><h2 id="quest-title">{{quest.name}}</h2><p>{{quest.description}}</p><label for="spell">Твой магический код:</label><textarea id="spell" v-model="code" maxlength="2000" spellcheck="false"></textarea><details><summary>💡 Подсказка</summary><pre>{{quest.hint}}</pre></details><div class="modal-actions"><button class="muted" @click="close">На карту</button><button @click="solve">▶ Применить заклинание</button></div><p v-if="result" class="result" role="status">{{result}}</p><small class="note">Проверка кода выполняется без запуска произвольного JavaScript.</small></section></div>
</div>
</template>