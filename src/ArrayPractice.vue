<script setup>
import {ref} from 'vue'
import {stages,validateArray} from './arrayPractice.js'
const emit=defineEmits(['complete','repeat'])
const index=ref(0),code=ref(''),message=ref(''),passed=ref(false),finished=ref(false)
function check(){if(validateArray(index.value,code.value)){passed.value=true;message.value='✨ '+stages[index.value].success}else{passed.value=false;message.value=code.value.trim()?'Пиксель: '+stages[index.value].hint:'Пиксель: сначала напиши свою команду.'}}
function next(){if(!passed.value)return;if(index.value===stages.length-1){finished.value=true;emit('complete');return}index.value++;code.value='';message.value='';passed.value=false}
</script>
<template>
<section><button class="muted" @click="emit('repeat')">📖 Повторить объяснение</button>
<template v-if="!finished"><p class="note">ИСПЫТАНИЕ {{index+1}} / {{stages.length}}</p><h3>{{stages[index].title}}</h3><p>{{stages[index].description}}</p>
<label for="array-code">Твой магический код:</label><textarea id="array-code" v-model="code" maxlength="2000" placeholder="Напиши свою команду…" spellcheck="false"></textarea>
<details><summary>🐉 Подсказка Пикселя</summary><p>{{stages[index].hint}}</p></details><div class="modal-actions"><button @click="check">▶ Применить заклинание</button></div><p v-if="message" class="result" role="status">{{message}}</p>
<button v-if="passed" @click="next">{{index===stages.length-1?'Завершить урок ✨':'Следующее испытание →'}}</button><small class="note">Проверяем учебные команды по образцу, не запуская произвольный код.</small></template>
<p v-else class="result">🌟 Отличная работа! Ты научилась собирать, находить и менять огоньки в массиве. Урок сохранён!</p></section>
</template>
