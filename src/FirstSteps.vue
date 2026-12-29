<script setup>
import {computed,ref,watch,onBeforeUnmount} from 'vue'
import {channelVolume} from './audioSettings.js'
const props=defineProps({page:Number})

import {primer as pages} from './pages.js'
const parts=[['let','Создай переменную. Её значение можно менять.'],['stars','Так мы назвали переменную. По этому имени игра найдёт число.'],['=','Запомни значение справа под именем слева.'],['2','Это начальное количество звёзд. Число пишем без кавычек.'],[';','Конец команды. Как точка в предложении.']]
const types=[['Число','3','Сколько звёзд? Три. В коде число пишут без кавычек.'],['Строка','"Луна"','Как зовут сову? Луна. Строка — это текст в кавычках.'],['Логическое значение','true / false','Горит ли фонарь? true («тру») означает «да», false («фолс») — «нет». Кавычки не нужны.']]
const questions=[
 ['Как записать имя Искорка?',['Искорка','"Искорка"'],1,'Имя — это текст. Кавычки показывают, где он начинается и заканчивается.'],
 ['Что выбрать, если число очков будет меняться?',['let','const'],0,'С let можно записать новое число под тем же именем.'],
 ['Дверь закрыта. Как ответить на вопрос «Дверь открыта?»',['true','false'],1,'Дверь закрыта, поэтому ответ на вопрос «открыта?» — нет. Это false.']
]
const i=computed(()=>props.page),page=computed(()=>pages[i.value])
const light=ref(false), stars=ref(2), part=ref(0), q=ref(0), choice=ref(-1)
watch(i,(page,previous)=>{
  if(page!==previous){
    q.value=0
    choice.value=-1
  }
})
const question=computed(()=>questions[q.value])
const right=computed(()=>choice.value===question.value[2])
const panel=ref(), title=ref()
const speech=window.speechSynthesis
function stop(){speech?.cancel()}
onBeforeUnmount(stop)
function speak(){
 if(!speech||!channelVolume("voice"))return
 speech.resume()
 stop()
 const voice=new SpeechSynthesisUtterance(panel.value.innerText.replaceAll('JavaScript','Джаваскрипт'))
 voice.lang='ru-RU'
 voice.rate=.9
 voice.volume=channelVolume('voice')
 speech.speak(voice)
}
defineExpose({speak,stop})
</script>
<template>
 <section class="primer" aria-label="Знакомство с программированием">
  <header><span>✦ {{i<3?'Знакомство':'Переменные'}} · {{i+1}} из {{pages.length}}</span>
   <button v-if="speech && channelVolume('voice')" @click="speak">🔊 Послушать</button>
   <button v-if="speech && channelVolume('voice')" @click="stop" aria-label="Остановить чтение">■</button>
  </header>
  <progress aria-label="Пройдено страниц" :value="i+1" :max="pages.length"/>
  <article ref="panel">
   <h2 tabindex="-1" ref="title">{{page[0]}}</h2>
   <p>{{page[1]}}</p>
   <div v-if="i===0" class="scene">🐉 <span>Пиксель</span> ✦ 🏮</div>
   <p>{{page[2]}}</p>
   <div v-if="i===1" class="scene" :class="{lit:light}">
    <span aria-live="polite">{{light?'💡 Горит':'⚫ Свет выключен'}}</span>
    <button @click="light=!light">{{light?'Погасить':'Зажечь'}}</button>
   </div>
   <div v-if="i===3 || i===5" class="scene" aria-live="polite">
    <span>🎒 stars · {{stars}} {{'⭐'.repeat(stars)}}</span>
    <button v-if="i===5" @click="stars=stars===2?3:2">{{stars===2?'⭐ Подобрать звезду':'Попробовать ещё раз'}}</button>
   </div>
   <p v-if="i===5 && stars===3"><code>stars = stars + 1;</code><br>Вместо stars справа подставили 2. Получили 2 + 1 = 3. Теперь в кармашке 3.</p>
   <template v-if="i===4">
    <div class="tokens"><button v-for="([token],n) in parts" :key="token" :aria-pressed="part===n" @click="part=n">{{token}}</button></div>
    <p aria-live="polite"><b>{{parts[part][0]}}</b> — {{parts[part][1]}}</p>
   </template>
   <div v-if="i===6" class="examples"><code>let stars = 2;</code><span>Звёзд может стать больше.</span><code>const island = "Луна";</code><span>Остров сохранит своё имя.</span></div>
   <div v-if="i===7" class="examples"><div v-for="[type,value,note] in types" :key="type"><b>{{type}}</b> · <code>{{value}}</code><br>{{note}}</div></div>
   <div v-if="i===8" class="examples"><code>2 + 1 → 3</code><span>Две звезды и ещё одна.</span><code>"2" + "1" → "21"</code><span>Две цифры рядом на одной табличке.</span></div>
   <div v-if="i===9" class="examples">
    <b>{{question[0]}}</b>
    <div class="tokens"><button v-for="(answer,n) in question[1]" :key="answer" :aria-pressed="choice===n" @click="choice=n">{{answer}}</button></div>
    <p v-if="choice>=0" role="status">{{right?'Верно!':'Давай разберёмся.'}} {{question[3]}}</p>
    <button v-if="right && q<2" @click="q++;choice=-1">Ещё вопрос</button>
   </div>
   <p v-if="i===10"><code>let stars = 2;</code><br>Это пример про звёзды. У портала своё имя переменной и своё число.</p>
  </article>
 </section>
</template>
<style scoped>
.primer{width:min(100%,720px);margin:auto;color:#f8f6ff;font:clamp(18px,2.4vw,21px)/1.55 system-ui;text-align:left;overflow-wrap:anywhere}
.primer header,.primer footer,.scene,.tokens{display:flex;align-items:center;flex-wrap:wrap;gap:8px}
.primer header{font-size:16px;color:#dacfff}.primer header span{margin-right:auto}
.primer progress{accent-color:#69e4cd;width:100%;height:10px}
.primer h2{font-size:1.48em;line-height:1.2;scroll-margin:20px;outline:none}
.primer article{display:grid;gap:16px;margin:18px 0 24px}
.primer p{font-size:inherit;color:inherit;margin:0}
.primer button{background:#393058;padding:10px 14px;min-height:46px;font-size:inherit}
.primer .next{margin-left:auto;background:#72edd3;color:#132739}
.primer code,.primer b{color:#ffdc95;font-size:1em}
.scene,.examples{border-radius:18px;background:#120f25;padding:16px;display:flex;gap:12px}
.scene{justify-content:center;font-size:1.15em}.scene.lit{background:#614219}
.examples{flex-direction:column}.tokens button{font-family:monospace}
.primer button[aria-pressed=true]{background:#ffdc95;color:#281a3f}
@media(max-width:440px){.primer button{padding:9px 10px}.primer footer button{font-size:16px}.primer header span{width:100%}.tokens{gap:4px}}
</style>
