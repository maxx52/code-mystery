import {validateQuest} from './quests.js'
export const challenges={
 portal:{description:'Новый кристалл требует 250 единиц энергии. Создай переменную crystal с этим числом.',starter:'let crystal = 0;',variable:'crystal',value:250,tip:'Используй let, имя crystal и число без кавычек.'},
 library:{description:'Для ночного заклинания создай переменную word со строкой луна.',starter:'let word = "";',variable:'word',value:'луна',tip:'Текст нужно заключить в кавычки.'},
 robot:{description:'Робот должен пройти 12 шагов. Создай переменную distance с этим числом.',starter:'let distance = 0;',variable:'distance',value:12,tip:'Числа записываются без кавычек.'},
 forest:{description:'Если фонарь включён (hasLight), вызови команду showPath().',starter:'if (hasLight) {\n  // твой код\n}',tip:'Внутри фигурных скобок вызови showPath().'}
}
export function validateChallenge(id,code){
 if(typeof code!=='string'||code.length>2000)return false
 if(id==='forest')return /^if\s*\(\s*hasLight\s*\)\s*\{\s*showPath\s*\(\s*\)\s*;?\s*\}\s*;?$/.test(code.replace(/\/\/[^\n]*/g,'').trim())
 return validateQuest(challenges[id],code)
}
