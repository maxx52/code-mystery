<script setup>
import {ref,defineAsyncComponent} from 'vue'
import FirstSteps from './FirstSteps.vue'
const App=defineAsyncComponent(()=>import('./App.vue'))
const reading=ref(true)
try{reading.value=localStorage.getItem('code-mystery-first-steps-v1')!=='done'}catch{}
const firstVisit=reading.value
</script>
<template>
 <main v-if="reading" class="welcome">
  <div class="book"><FirstSteps resume @finish="reading=false"/></div>
 </main>
 <Suspense v-else>
  <App :start-portal="firstVisit"/>
  <template #fallback><main class="welcome" role="status">✦ Открываем Академию…</main></template>
 </Suspense>
</template>
<style scoped>
.welcome{min-height:100dvh;background:radial-gradient(ellipse at top,#39316d,#100d1c 78%);padding:clamp(10px,4vw,50px)}
.book{max-width:810px;margin:auto;background:#211c37;border:1px solid #554b81;border-radius:24px;padding:clamp(14px,4vw,40px)}
</style>
