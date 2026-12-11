<script setup>
import { ref, computed, watch, onBeforeUnmount } from 'vue'
import { alchemyStages, alchemyRecap, validateAlchemyStage } from './alchemyPractice.js'

const props = defineProps({ count: { type: Number, required: true } })
const emit = defineEmits(['advance', 'repeat', 'close'])
const code = ref('')
const message = ref('')
const checking = ref(false)
const hintIndex = ref(0)
const demoName = ref('Искра')
const demoPower = ref(5)
const demoReady = ref(false)
let mounted = true
onBeforeUnmount(() => { mounted = false })

const progress = computed(() => Math.min(100, props.count * 20))
const stage = computed(() => alchemyStages[Math.min(props.count, alchemyStages.length - 1)])
const liveObject = computed(() => JSON.stringify({
  name: demoName.value || '',
  power: Number(demoPower.value),
  ready: demoReady.value
}, null, 2))

watch(() => props.count, () => {
  hintIndex.value = 0
  message.value = ''
  code.value = ''
})

async function check() {
  if (checking.value || props.count >= alchemyStages.length) return
  checking.value = true
  const correct = await validateAlchemyStage(props.count, code.value)
  if (!mounted) return
  checking.value = false
  if (!correct) {
    if (!code.value.trim()) {
      message.value = 'Пиксель: Сначала напиши код в редакторе.'
      return
    }
    const hints = stage.value.hints
    message.value = 'Пиксель: ' + hints[Math.min(hintIndex.value, hints.length - 1)]
    hintIndex.value = Math.min(hintIndex.value + 1, hints.length - 1)
    return
  }
  message.value = stage.value.title + ': готово! Котёл нагрелся до ' + Math.min(100, (props.count + 1) * 20) + '%.'
  code.value = ''
  emit('advance')
}
</script>

<template>
  <section class="alchemy">
    <button class="muted" @click="emit('repeat')">Повторить объяснение</button>

    <div class="lab-card">
      <div class="lab-visual" aria-hidden="true">
        <div class="kettle" :class="{ lit: count >= 5 }" :style="{ '--fill': progress + '%' }">
          <span class="kettle-glow"></span>
          <span class="kettle-body"><i class="liquid"></i></span>
          <span class="kettle-handle"></span>
          <span class="bubble b1">✦</span><span class="bubble b2">✦</span><span class="bubble b3">✦</span>
          <span class="flame">{{ count >= 5 ? '🔥' : '🕯️' }}</span>
        </div>
      </div>
      <div class="lab-progress">
        <div class="progress-label"><strong>Котёл</strong><span>{{ progress }}%</span></div>
        <div class="progress-track" role="progressbar" aria-label="Сила котла" aria-valuemin="0" aria-valuemax="100" :aria-valuenow="progress">
          <span :style="{ width: progress + '%' }"></span>
        </div>
        <ol class="task-dots" aria-label="Пять свойств котла">
          <li v-for="(item, i) in alchemyStages" :key="item.title" :class="{ done: i < count, current: i === count }">{{ i < count ? '✓' : i + 1 }}</li>
        </ol>
      </div>
    </div>

    <div class="demo-card">
      <h3>Живой объект</h3>
      <p class="note">Меняй поля и смотри, как изменяется объект. Это пример, а не ответ.</p>
      <div class="demo-controls">
        <label>Имя <input v-model="demoName" maxlength="16" aria-label="Имя питомца в демонстрационном объекте"></label>
        <label>Сила <input type="range" min="1" max="10" step="1" v-model.number="demoPower" aria-label="Сила в демонстрационном объекте"> <b>{{ demoPower }}</b></label>
        <label class="check"><input type="checkbox" v-model="demoReady"> Готово</label>
      </div>
      <pre class="live-object" aria-live="polite">{{ liveObject }}</pre>
    </div>

    <p v-if="message" class="result" role="status">{{ message }}</p>

    <template v-if="count < alchemyStages.length">
      <h3>Задание {{ count + 1 }} из {{ alchemyStages.length }} · {{ stage.title }}</h3>
      <p>{{ stage.task }}</p>
      <template v-if="stage.starter">
        <p class="given-label">Дано (используй это в своём решении):</p>
        <pre class="given-code">{{ stage.starter }}</pre>
      </template>
      <label for="alchemy-code">Твой JavaScript</label>
      <textarea :disabled="checking" id="alchemy-code" v-model="code" maxlength="2000" spellcheck="false" placeholder="Напиши свой код самостоятельно…"></textarea>
      <details :key="count" open>
        <summary>Подсказка Пикселя</summary>
        <p>{{ stage.hints[hintIndex] }}</p>
        <p class="note" v-if="hintIndex > 0">Нажми «Проверить свойства», чтобы получить следующую подсказку. Готовый ответ Пиксель не пишет.</p>
      </details>
      <button :disabled="checking" @click="check">Проверить свойства</button>
      <details class="recap">
        <summary>Короткое повторение</summary>
        <ul>
          <li v-for="line in alchemyRecap" :key="line">{{ line }}</li>
        </ul>
      </details>
    </template>

    <template v-else>
      <h3>Достижение «Юный алхимик»</h3>
      <p>Котёл сияет, зелье готово. За приключение начислено 150 XP.</p>
      <ul>
        <li v-for="line in alchemyRecap" :key="line">{{ line }}</li>
      </ul>
      <button @click="emit('close')">Вернуться в лабораторию</button>
    </template>
  </section>
</template>

<style scoped>
.lab-card{display:grid;grid-template-columns:150px 1fr;gap:18px;align-items:center;margin:16px 0;padding:16px;border:1px solid #6f4b8f;border-radius:16px;background:radial-gradient(ellipse at 20% 20%,#3b2358,#1a1229 70%)}
.lab-visual{display:grid;place-items:center;height:140px}
.kettle{position:relative;width:110px;height:120px;display:grid;place-items:end center}
.kettle-body{position:relative;display:block;width:96px;height:74px;border-radius:22px 22px 38px 38px;background:linear-gradient(160deg,#7d8299,#2c2d3d 70%);border:3px solid #c9a85a;overflow:hidden;box-shadow:inset 0 8px 16px #0008,0 0 0 4px #3a2c46}
.liquid{position:absolute;left:-8px;right:-8px;bottom:-4px;height:var(--fill);min-height:6px;background:linear-gradient(180deg,#8cf5cb,#3b9ad6 65%,#7b4ad8);transition:height .7s ease;box-shadow:0 0 18px #6be4f5aa}
.kettle-handle{position:absolute;top:22px;right:-16px;width:34px;height:38px;border:7px solid #c9a85a;border-left:0;border-radius:0 22px 22px 0}
.kettle-glow{position:absolute;inset:-22px;border-radius:50%;background:radial-gradient(circle,#ffd86b33,transparent 65%);opacity:.5;transition:opacity .5s}
.kettle.lit .kettle-glow{opacity:1;animation:pulse 1.8s infinite}
.flame{position:absolute;bottom:-12px;font-size:24px;filter:drop-shadow(0 0 8px #ffb347)}
.bubble{position:absolute;color:#a8ffdb;font-size:12px;animation:rise 2.4s infinite;opacity:0}
.bubble.b1{left:24px;animation-delay:.2s}.bubble.b2{left:50px;animation-delay:1.1s}.bubble.b3{left:72px;animation-delay:1.7s}
.progress-label{display:flex;justify-content:space-between;align-items:baseline}
.progress-track{height:12px;border-radius:8px;background:#160f24;overflow:hidden;border:1px solid #5c4378}
.progress-track span{display:block;height:100%;background:linear-gradient(90deg,#6be4f5,#edb5ff);transition:width .6s}
.task-dots{display:flex;gap:10px;list-style:none;padding:14px 0 0;margin:0;flex-wrap:wrap}
.task-dots li{display:grid;place-items:center;width:30px;height:30px;border-radius:50%;border:1px solid #6b5488;color:#cdb8e8;font-size:13px;background:#201731}
.task-dots li.done{background:#2f7d63;border-color:#8cf5cb;color:#eafff6}
.task-dots li.current{box-shadow:0 0 0 3px #b57bff55;border-color:#d7b3ff;color:#fff}
.demo-card{margin:14px 0;padding:14px;border:1px solid #4f6b8f;border-radius:14px;background:#131c2b}
.demo-controls{display:flex;flex-wrap:wrap;gap:14px;align-items:center;margin:10px 0}
.demo-controls label{display:flex;gap:7px;align-items:center}
.demo-controls input[type=range]{accent-color:#6be4f5}
.live-object{background:#0b1018;border:1px solid #2f4a63;border-radius:10px;padding:12px;color:#8cf5cb;font:14px Consolas,monospace;white-space:pre-wrap}
.given-label{margin-bottom:4px;color:#d4b8ff}
.given-code{background:#140f22;border:1px dashed #6b5488;border-radius:10px;padding:12px;color:#ffe3a8;white-space:pre-wrap;font:14px Consolas,monospace}
@keyframes rise{0%{transform:translateY(0);opacity:0}20%{opacity:1}100%{transform:translateY(-58px);opacity:0}}
@keyframes pulse{50%{opacity:.55;transform:scale(1.08)}}
@media(prefers-reduced-motion:reduce){.bubble,.kettle.lit .kettle-glow{animation:none}.liquid{transition:none}}
</style>
