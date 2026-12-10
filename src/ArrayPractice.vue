<script setup>
import { ref, watch, onBeforeUnmount } from 'vue'
import { crystalColors, stages, validateArrayStage } from './arrayPractice.js'

const props = defineProps({ count: { type: Number, required: true } })
const emit = defineEmits(['advance', 'repeat', 'close'])
const code = ref('')
const message = ref('')
const checking = ref(false)
const hintIndex = ref(0)
let mounted = true
onBeforeUnmount(() => { mounted = false })
watch(() => props.count, () => { hintIndex.value = 0 })
async function check() {
  if (checking.value) return
  checking.value = true
  const correct = await validateArrayStage(props.count, code.value)
  if (!mounted) return
  checking.value = false
  if (!correct) {
    const hints = stages[props.count].hints
    if (!code.value.trim()) {
      message.value = 'Пиксель: Сначала напиши код в редакторе.'
      return
    }
    message.value = 'Пиксель: ' + hints[Math.min(hintIndex.value, hints.length - 1)]
    hintIndex.value = Math.min(hintIndex.value + 1, hints.length - 1)
    return
  }
  message.value = stages[props.count].color + ' кристалл зажёгся!'
  code.value = ''
  emit('advance')
}
</script>

<template>
  <section>
    <button class="muted" @click="emit('repeat')">Повторить объяснение</button>
    <ol class="crystal-row" :class="{ complete: count === stages.length }" aria-label="Кристаллы сада">
      <li v-for="(stage, i) in stages" :key="stage.color" :class="{ lit: i < count }"
          :style="{ '--gem': crystalColors[i], '--delay': i * 0.12 + 's' }">
        <span>{{ stage.color }} · {{ i < count ? 'горит' : 'погас' }}</span>
      </li>
    </ol>
    <p v-if="message" class="result" role="status">{{ message }}</p>
    <template v-if="count < stages.length">
      <h3>Кристалл {{ count + 1 }} из {{ stages.length }}</h3>
      <p>{{ stages[count].task }}</p>
      <label for="array-code">Твой JavaScript</label>
      <textarea :disabled="checking" id="array-code" v-model="code" maxlength="2000" spellcheck="false"></textarea>
      <details :key="count" open><summary>Подсказка Пикселя</summary><p>{{ stages[count].hints[hintIndex] }}</p><p class="note" v-if="hintIndex > 0">Нажми «Применить заклинание», чтобы получить следующую подсказку. Готовый ответ Пиксель не пишет.</p></details>
      <button :disabled="checking" @click="check">Применить заклинание</button>
      <details class="recap">
        <summary>Короткое повторение</summary>
        <ul>
          <li><strong>Массив</strong> — список по порядку. Его удобно хранить в <code>const</code>, потому что имя не меняется, хотя содержимое можно дополнять.</li>
          <li><strong>Квадратные скобки</strong> <code>[]</code> собирают список, <strong>запятые</strong> разделяют элементы, а <strong>кавычки</strong> делают их текстом.</li>
          <li><strong>Индекс</strong> начинается с нуля: <code>list[0]</code> — первый элемент.</li>
          <li><code>length</code> — количество элементов, <code>push()</code> — добавление в конец.</li>
          <li><strong>Точка с запятой</strong> в конце строки необязательна, если следующая мысль начинается с новой строки. Главное — не смешивать два действия в одной строке без разделителя.</li>
        </ul>
      </details>
    </template>
    <template v-else>
      <h3>Достижение «Хранитель кристаллов»</h3>
      <p>Пять кристаллов сияют. За приключение начислено 150 XP.</p>
      <ul>
        <li>Массив — упорядоченный список. Квадратные скобки собирают элементы, а запятые их разделяют.</li>
        <li>Первый индекс — 0. Чтобы взять элемент, укажи его индекс в квадратных скобках после имени массива.</li>
        <li><code>length</code> сообщает количество элементов. <code>push()</code> добавляет элементы в конец списка.</li>
      </ul>
      <button @click="emit('close')">Вернуться в сад</button>
    </template>
  </section>
</template>

<style scoped>
.crystal-row{display:flex;justify-content:center;gap:12px;padding:18px 0;list-style:none}
.crystal-row li{position:relative;width:min(11vw,62px);height:64px;color:var(--gem);opacity:.28;filter:saturate(.55)}
.crystal-row li::before{content:'';position:absolute;inset:0;background:linear-gradient(115deg,#fff 5%,currentColor 45%,#21153c 90%);clip-path:polygon(50% 0,85% 22%,92% 72%,50% 100%,8% 72%,15% 22%)}
.crystal-row .lit{opacity:1;filter:drop-shadow(0 0 11px var(--gem));animation:ignite .65s ease-out}
.crystal-row span{position:absolute;width:1px;height:1px;overflow:hidden;clip-path:inset(50%)}
.crystal-row.complete li{animation:ignite 1s var(--delay) 2}
@keyframes ignite{50%{transform:translateY(-13px) scale(1.16);filter:drop-shadow(0 0 25px var(--gem)) brightness(1.6)}}
@media(prefers-reduced-motion:reduce){.crystal-row li{animation:none!important}}
</style>
