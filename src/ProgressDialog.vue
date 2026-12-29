<script setup>
import {onMounted,ref} from 'vue'
import {validateBackup} from './courseState.js'
import {quests} from './quests.js'
const props=defineProps({course:Object,task:Object})
const emit=defineEmits(['close','applied'])
const box=ref(),scope=ref(props.task?'task':'chapter'),erase=ref(false),file=ref(null),error=ref('')
const lesson=quests.find(q=>q.id===props.task?.lesson)
onMounted(()=>box.value.showModal())
function download(){
 try{
  const data=validateBackup(props.course.snapshot())
  const url=URL.createObjectURL(new Blob([JSON.stringify(data,null,2)],{type:'application/json'}))
  const a=document.createElement('a')
  a.href=url
  a.download='Code-Mystery-I.json'
  a.click()
  setTimeout(()=>URL.revokeObjectURL(url),5000)
 }catch(e){error.value=e.message}
}
async function read(event){
 const source=event.target.files[0]
 if(!source)return
 file.value=null;error.value=''
 try{
  if(source.size>2000000)throw Error()
  file.value=validateBackup(JSON.parse(await source.text()))
 }catch{error.value='Не удалось прочитать копию. Проверь версию и структуру JSON.'}
 event.target.value=''
}
function confirm(){
 try{
  const data=file.value?props.course.restore(file.value):props.course.reset(scope.value,props.task,erase.value)
  emit('applied',data,file.value?'import':scope.value)
 }catch(e){error.value=e.message}
}
</script>
<template>
 <dialog ref="box" @cancel.prevent="emit('close')" @keydown.stop @wheel.stop aria-label="Учебный прогресс">
  <h2>{{file?'Загрузить копию?':'Учебный прогресс'}}</h2>
  <template v-if="!file">
   <button @click="download">Скачать копию JSON</button>
   <label>Импорт JSON <input type="file" accept=".json,application/json" @change="read"></label>
   <template v-if="task">
    <label><input type="radio" value="task" v-model="scope"> Задание «{{task.title}}»</label>
    <label><input type="radio" value="lesson" v-model="scope"> Весь урок «{{lesson.name}}»</label>
   </template>
   <h3 v-else>Сбросить всю первую главу?</h3>
   <p>Снимутся отметки, обнулятся попытки и подсказки {{scope==='task'?'выбранного задания':scope==='lesson'?'всех заданий урока':'всех уроков главы'}}. Опыт, уровень и награды пересчитаются. Успешные решения сохранятся.</p>
   <label><input type="checkbox" v-model="erase"> Удалить также черновики в выбранной области</label>
  </template>
  <p v-else>Прогресс всей главы, позиции, черновики и успешные решения будут заменены данными из файла. Код запускаться не будет.</p>
  <p role="alert">{{error}}</p>
  <div><button @click="emit('close')">Отмена</button>
   <button @click="confirm">{{file?'Заменить данные':'Подтвердить сброс'}}</button></div>
 </dialog>
</template>
<style scoped>
dialog{max-width:min(94vw,560px);max-height:95dvh;overflow:auto;color:white;background:#211e3e;border:1px solid #8271ac;border-radius:16px;line-height:1.55}
dialog::backdrop{background:#09081bd9}label{display:block;margin:10px 0}input{max-width:100%}
button{margin:4px}div{position:sticky;bottom:0;background:#211e3e}button:last-child{background:#923a58}
</style>
