import { createApp } from 'vue'
import App from './Course.vue'
import './style.css'
import { freshStart } from './freshStart.js'

const url = new URL(location.href)
if(url.searchParams.get('start')==='kira-20261228'){
  try {
    freshStart(localStorage)
    url.searchParams.delete('start')
    history.replaceState(null,'',url)
  } catch {
    alert('Не удалось сохранить копию. Проверь свободное место и доступ к хранилищу браузера.')
  }
}
createApp(App).mount('#app')
