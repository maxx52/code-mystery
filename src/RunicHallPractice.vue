<script setup>
import { ref, computed, watch, onBeforeUnmount } from 'vue'
import { runicStages, runicRecap, runicQuiz, runicColors, validateRunicStage } from './runicHall.js'

const props = defineProps({marks:Array, count: { type: Number, required: true } })
const emit = defineEmits(['advance', 'repeat', 'close', 'pixel-state', 'repeat-theory'])
const code = ref('')
const message = ref('')
const checking = ref(false)

let mounted = true

// Demo 1 — declaration does nothing until the separate call button is pressed.
const demoCode = 'function lightCrystal() {\n  shine()\n}'
const demoDeclared = ref(false)
const demoCalls = ref(0)
const demoMessage = ref('Сначала нажми «Объявить функцию».')
let demoTimer = null

// Demo 2 — one function, several calls, one decorative crystal each.
const reuseCount = ref(0)
const reuseMessage = ref('Вызови spell() и посмотри, что произойдёт.')

// Demo 3 — step-by-step execution order.
const orderStep = ref(-1)
const orderPlaying = ref(false)
let orderTimer = null
const orderLines = [
  'function openChest() {',
  '  liftLid();',
  '  glowGem();',
  '  chime();',
  '}',
  'openChest();', 'takeMap();'
]
const orderActions = ['Поднять крышку', 'Зажечь камень', 'Позвать эхом']
const orderLog = ref('')

const progress = computed(() => Math.min(100, props.marks.filter(Boolean).length * 20))
const stage = computed(() => runicStages[Math.min(props.count, runicStages.length - 1)])
const finished = computed(() => props.count >= runicStages.length)
const quizAnswers = ref(runicQuiz.map(() => -1))
const quizChecked = ref(false)
const quizScore = computed(() => quizAnswers.value.reduce((sum, answer, index) => sum + Number(answer === runicQuiz[index].answer), 0))

watch(() => props.count, () => {
})


onBeforeUnmount(() => {
  mounted = false
  clearTimeout(demoTimer)
  clearInterval(orderTimer)
  emit('pixel-state', 'idle')
})

function declareDemo() {
  demoDeclared.value = true
  demoCalls.value = 0
  demoMessage.value = 'Рецепт сохранён. Кристалл пока спит.'
  emit('pixel-state', 'thinking')
}

function callDemo() {
  if (!demoDeclared.value) {
    demoMessage.value = 'Пиксель: Сначала объяви функцию, потом вызывай её.'
    return
  }
  demoCalls.value += 1
  demoMessage.value = 'Вызов выполнил тело: shine() сработал. Это уже ' + demoCalls.value + '-й запуск.'
  emit('pixel-state', 'success')
  clearTimeout(demoTimer)
  demoTimer = setTimeout(() => emit('pixel-state', 'explain'), 900)
}

function callReuse() {
  if (reuseCount.value >= runicColors.length) {
    reuseMessage.value = 'Все пять кристаллов горят. Одна функция выполнила работу пять раз!'
    return
  }
  reuseCount.value += 1
  reuseMessage.value = 'Вызовов: ' + reuseCount.value + '. Тело функции выполнилось ещё раз, без новых копий кода.'
  emit('pixel-state', reuseCount.value === runicColors.length ? 'celebrate' : 'explain')
}

function runOrder() {
  clearInterval(orderTimer)
  orderStep.value = -2
  orderPlaying.value = true
  orderLog.value = 'Вызов передаёт управление внутрь функции.'
  orderTimer = setInterval(() => {
    if (orderStep.value === -2) orderStep.value = -1
    if (orderStep.value < orderActions.length - 1) {
      orderStep.value += 1
      orderLog.value = 'Шаг ' + (orderStep.value + 1) + ': ' + orderActions[orderStep.value] + '. Затем следующая строка тела.'
      return
    }
    clearInterval(orderTimer)
    orderStep.value = orderActions.length
    orderPlaying.value = false
    orderLog.value = 'Тело закончилось. Программа вернулась к строке после вызова openChest().'
  }, 900)
}

async function check() {
  if (checking.value || finished.value) return
  checking.value = true
  emit('pixel-state','thinking')
  const correct = await validateRunicStage(props.count, code.value).catch(() => false)
  if (!mounted) return
  session.value.checked(correct)
  checking.value = false
  if (!correct) {
    emit('pixel-state','error')
    return
  }
  message.value = stage.value.title + ': руна зажглась! Прогресс ' + Math.min(100, props.marks.filter(Boolean).length * 20) + '%.'

  emit('pixel-state', 'success')
  emit('advance')
}



function checkQuiz() {
  quizChecked.value = true
  emit('pixel-state', quizScore.value === runicQuiz.length ? 'celebrate' : 'hint')
}
import StudyHelp from './StudyHelp.vue'
import DraftTools from './DraftTools.vue'
import {useDraft} from './drafts.js'
const session=useDraft(code,()=>'functions',()=>props.count)
import {watch as watchDraft} from 'vue'
watchDraft(code,()=>{message.value=''},{flush:'sync'})
</script>

<template>
  <section class="runic-hall">
    <button class="muted" @click="emit('repeat')">Повторить объяснение</button>

    <div class="hall-card">
      <div class="hall-visual" :class="{ complete: finished }" aria-hidden="true">
        <div class="altar">
          <span class="altar-top"></span>
          <span class="grimoire" :class="{ open: finished }">
            <i class="cover"></i><i class="page left"></i><i class="page right"></i><i class="spine"></i>
          </span>
          <span v-for="(color, i) in runicColors" :key="color" class="rune-rune" :class="{ lit: marks[i] }" :style="{ '--rune': color, left: (12 + i * 19) + '%' }">✦</span>
        </div>
      </div>
      <div class="hall-progress">
        <div class="progress-label"><strong>Сила зала</strong><span>{{ progress }}%</span></div>
        <div class="progress-track" role="progressbar" aria-label="Пробуждение пяти рун" aria-valuemin="0" aria-valuemax="100" :aria-valuenow="progress">
          <span :style="{ width: progress + '%' }"></span>
        </div>
        <ol class="rune-dots" aria-label="Пять печатей зала">
          <li v-for="(item, i) in runicStages" :key="item.title" :class="{ done: marks[i], current: i === count }" :style="{ '--rune': runicColors[i] }">
            {{ marks[i] ? '✦' : i + 1 }}
          </li>
        </ol>
      </div>
    </div>

    <div class="demo-grid">
      <article class="demo-card crystal-demo">
        <h3>Демонстрация 1 · Магический кристалл</h3>
        <p class="note">Объяви функцию, а затем вызови её отдельной кнопкой. Кристалл должен реагировать только на вызов.</p>
        <pre>{{ demoCode }}</pre>
        <div class="demo-actions">
          <button class="muted" @click="declareDemo">Объявить функцию</button>
          <button :disabled="!demoDeclared" @click="callDemo">Вызвать функцию</button>
          <span class="crystal" :class="{ lit: demoCalls > 0 }">◆</span>
          <small>Вызовов: {{ demoCalls }}</small>
        </div>
        <p class="demo-message" role="status">{{ demoMessage }}</p>
      </article>

      <article class="demo-card reuse-demo">
        <h3>Демонстрация 2 · Повторное использование</h3>
        <p class="note">Одна функция spell() активирует очередной декоративный кристалл. Смотри на счётчик вызовов.</p>
        <div class="reuse-crystals"><span v-for="(color, i) in runicColors" :key="color" :class="{ lit: i < reuseCount }" :style="{ '--rune': color }">◆</span></div>
        <div class="demo-actions"><button @click="callReuse">Вызвать spell()</button><small>Вызовов: {{ reuseCount }}</small></div>
        <p class="demo-message" role="status">{{ reuseMessage }}</p>
      </article>

      <article class="demo-card order-demo">
        <h3>Демонстрация 3 · Порядок выполнения</h3>
        <p class="note">Нажми «Выполнить по шагам»: подсветка покажет, как программа входит в тело функции и возвращается назад.</p>
        <div class="order-layout">
          <pre class="order-code"><code><span v-for="(line, i) in orderLines" :key="i" :class="{ active: i === (orderStep === -2 ? 5 : orderStep === 3 ? 6 : orderStep < 0 ? -1 : orderStep + 1) }">{{ line }}</span></code></pre>
          <ol class="order-scene">
            <li v-for="(action, i) in orderActions" :key="action" :class="{ active: orderStep === i, done: orderStep > i }">{{ action }}</li>
          </ol>
        </div>
        <div class="demo-actions"><button :disabled="orderPlaying" @click="runOrder">Выполнить по шагам</button></div>
        <p class="demo-message" role="status">{{ orderLog }}</p>
      </article>
    </div>

    <p v-if="message" class="result" role="status">{{ message }}</p>

    <template v-if="!finished">
      <h3>Задание {{ count + 1 }} из {{ runicStages.length }} · {{ stage.title }}</h3>
      <p class="goal">{{ stage.goal }}</p>
      <p>{{ stage.task }}</p>
      <template v-if="stage.given">
        <p class="given-label">Дано (используй это в своём решении):</p>
        <pre class="given-code">{{ stage.given }}</pre>
      </template>
      <p class="note" v-if="session">{{session.task.example}}</p><StudyHelp v-if="session" :task="session.task"/><label for="runic-code">Твоё заклинание на JavaScript</label>
      <textarea :disabled="checking" id="runic-code" v-model="code" maxlength="2000" spellcheck="false" placeholder="Напиши свой код самостоятельно…"></textarea><DraftTools :session="session" :busy="checking" :code="code" @repeat-theory="emit(&quot;repeat-theory&quot;)" @pixel-state="emit(&quot;pixel-state&quot;, $event)"/>

      <button :disabled="checking" @click="check">Проверить заклинание</button>

    </template>

    <template v-else>
      <div class="final-burst" aria-live="polite"><span>✦</span><span>✦</span><span>✦</span></div>
      <h3>Достижение «Мастер заклинаний»</h3>
      <p>Все пять рун горят, гримуар раскрыт. За приключение начислено 175 XP. Повторное прохождение не начисляет награду снова.</p>
      <ul class="recap">
        <li v-for="line in runicRecap" :key="line">{{ line }}</li>
      </ul>
      <div class="quiz">
        <h4>Проверь понимание</h4>
        <p class="note">Отвечай без кода: это вопросы о том, как работают функции.</p>
        <fieldset v-for="(item, index) in runicQuiz" :key="item.question">
          <legend>{{ index + 1 }}. {{ item.question }}</legend>
          <label v-for="(option, optionIndex) in item.options" :key="option" class="check">
            <input type="radio" :name="'quiz-' + index" :value="optionIndex" v-model.number="quizAnswers[index]">
            {{ option }}
          </label>
          <p v-if="quizChecked" class="note">{{ quizAnswers[index] === item.answer ? 'Верно. ' : 'Пока не так. ' }}{{ item.explanation }}</p>
        </fieldset>
        <div class="demo-actions">
          <button @click="checkQuiz">Проверить ответы</button>
          <small v-if="quizChecked">Верно {{ quizScore }} из {{ runicQuiz.length }}</small>
        </div>
      </div>
      <button @click="emit('close')">Вернуться в Зал древних заклинаний</button>
    </template>
  </section>
</template>

<style scoped>
.hall-card{display:grid;grid-template-columns:190px 1fr;gap:18px;align-items:center;margin:16px 0;padding:16px;border:1px solid #6f4b8f;border-radius:16px;background:radial-gradient(ellipse at 20% 20%,#3b2358,#1a1229 70%)}
.hall-visual{display:grid;place-items:center;height:150px}
.altar{position:relative;width:170px;height:120px;display:grid;place-items:end center}
.altar-top{position:absolute;bottom:18px;width:150px;height:22px;border-radius:8px;background:linear-gradient(180deg,#c9a85a,#5d4260);box-shadow:0 8px 18px #0008}
.grimoire{position:absolute;bottom:36px;width:78px;height:52px;transition:transform .7s}
.grimoire .cover{position:absolute;inset:0;border-radius:7px 10px 10px 7px;background:linear-gradient(140deg,#6c3f9e,#2a1a45);border:2px solid #e3b96b;box-shadow:0 0 18px #cfa3ff66}
.grimoire .page{position:absolute;top:6px;width:31px;height:40px;background:#f1dfb5;transition:transform .7s}
.grimoire .page.left{left:9px;border-radius:3px 0 0 3px;transform-origin:right}
.grimoire .page.right{right:9px;border-radius:0 3px 3px 0;transform-origin:left}
.grimoire .spine{position:absolute;left:36px;top:4px;width:6px;height:44px;background:#e3b96b;border-radius:3px}
.grimoire.open{transform:translateY(-8px) scale(1.12)}
.grimoire.open .page.left{transform:rotate(-24deg)}
.grimoire.open .page.right{transform:rotate(24deg)}
.grimoire.open .cover{box-shadow:0 0 30px #ffd76bcc}
.rune-rune{position:absolute;bottom:78px;font-size:17px;color:#453a63;text-shadow:none;transition:color .5s,text-shadow .5s,transform .5s}
.rune-rune.lit{color:var(--rune);text-shadow:0 0 12px var(--rune);transform:translateY(-4px)}
.hall-card.complete .altar{filter:drop-shadow(0 0 14px #ffd76b88)}
.progress-label{display:flex;justify-content:space-between;align-items:baseline}
.progress-track{height:12px;border-radius:8px;background:#160f24;overflow:hidden;border:1px solid #5c4378}
.progress-track span{display:block;height:100%;background:linear-gradient(90deg,#6be4f5,#edb5ff);transition:width .6s}
.rune-dots{display:flex;gap:10px;list-style:none;padding:14px 0 0;margin:0;flex-wrap:wrap}
.rune-dots li{display:grid;place-items:center;width:32px;height:32px;border-radius:50%;border:1px solid #6b5488;color:#cdb8e8;font-size:13px;background:#201731}
.rune-dots li.done{background:#2f7d63;border-color:var(--rune);color:#eafff6;box-shadow:0 0 12px var(--rune)}
.rune-dots li.current{box-shadow:0 0 0 3px #b57bff55;border-color:#d7b3ff;color:#fff}
.demo-grid{display:grid;gap:14px;margin:16px 0}
.demo-card{padding:14px;border:1px solid #4f6b8f;border-radius:14px;background:#131c2b}
.demo-card h3{margin-top:0}
.demo-card textarea{min-height:70px;font:14px Consolas,monospace}
.demo-actions{display:flex;flex-wrap:wrap;gap:10px;align-items:center;margin:10px 0}
.demo-message{margin:6px 0 0;color:#ffe0a0;min-height:20px}
.crystal{font-size:26px;color:#3d3459;transition:.5s}
.crystal.lit{color:#7ef0ff;text-shadow:0 0 16px #7ef0ff}
.reuse-crystals{display:flex;gap:8px}
.reuse-crystals span{font-size:28px;color:#3d3459;transition:.4s}
.reuse-crystals span.lit{color:var(--rune);text-shadow:0 0 14px var(--rune);transform:translateY(-3px)}
.order-layout{display:grid;grid-template-columns:1fr 160px;gap:14px;align-items:start}
.order-code{background:#0b1018;border:1px solid #2f4a63;border-radius:10px;padding:10px;font:13px Consolas,monospace;color:#8cf5cb;white-space:pre;overflow:auto}
.order-code code span{display:block;padding:1px 4px;border-radius:4px}
.order-code code span.active{background:#3c2c67;color:#ffe9a0}
.order-scene{list-style:none;margin:0;padding:0;display:grid;gap:8px}
.order-scene li{border:1px dashed #5c4378;border-radius:8px;padding:7px;color:#cdb8e8;font-size:13px}
.order-scene li.active{border-color:#ffd76b;color:#fff;box-shadow:0 0 12px #ffd76b55}
.order-scene li.done{border-color:#6be4f5;color:#a8ffdb}
.goal{padding:10px 12px;border-left:3px solid #b57bff;background:#241a3a;border-radius:0 10px 10px 0}
.given-label{margin-bottom:4px;color:#d4b8ff}
.given-code{background:#140f22;border:1px dashed #6b5488;border-radius:10px;padding:12px;color:#ffe3a8;white-space:pre-wrap;font:14px Consolas,monospace}
.recap{display:grid;gap:6px}
.quiz{margin:16px 0;padding:14px;border:1px solid #4f6b8f;border-radius:14px;background:#131c2b}
.quiz fieldset{border:1px solid #4a3d66;border-radius:10px;margin:10px 0;padding:10px}
.quiz legend{color:#ffe1a0;padding:0 6px}
.quiz .check{display:flex;gap:8px;align-items:flex-start;margin:5px 0}
.final-burst{position:relative;height:0}
.final-burst span{position:absolute;font-size:28px;color:#ffd76b;text-shadow:0 0 18px #ffd76b;animation:burst 2.4s infinite}
.final-burst span:nth-child(2){left:45%;animation-delay:.5s}
.final-burst span:nth-child(3){left:80%;animation-delay:1s}
@keyframes burst{0%,100%{transform:translateY(0);opacity:.4}50%{transform:translateY(-24px);opacity:1}}
@media(prefers-reduced-motion:reduce){.final-burst span{animation:none}.grimoire,.rune-rune{transition:none}}
</style>
