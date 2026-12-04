import {validateQuest} from './quests.js'
export const challenges={
 portal:{description:'Новый кристалл требует 250 единиц энергии. Создай переменную crystal с этим числом.',starter:'',variable:'crystal',value:250,tip:'Подумай, как создать именованное хранилище для количества энергии.'},
 library:{description:'Для ночного заклинания создай переменную word со строкой луна.',starter:'',variable:'word',value:'луна',tip:'Текст нужно заключить в кавычки.'},
 robot:{description:'Робот должен пройти 12 шагов. Создай переменную distance с этим числом.',starter:'',variable:'distance',value:12,tip:'Числа записываются без кавычек.'},
 forest:{description:'Если фонарь включён (hasLight), вызови команду showPath().',starter:'',tip:'Сначала проверь состояние фонаря. Действие должно выполняться только при истинном условии.'}
}
export function validateChallenge(id,code){
 if(typeof code!=='string'||code.length>2000)return false
 if(id==='forest')return /^if\s*\(\s*hasLight\s*\)\s*\{\s*showPath\s*\(\s*\)\s*;?\s*\}\s*;?$/.test(code.replace(/\/\/[^\n]*/g,'').trim())
 return validateQuest(challenges[id],code)
}
