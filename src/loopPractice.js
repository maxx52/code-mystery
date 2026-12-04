// A deliberately small, non-executing grammar for the lesson's JavaScript examples.
export const stages=[
 {title:'Три плиты',description:'Создай цикл, который три раза вызовет createTile().',hint:'Вспомни пример с двумя повторами: измени условие счётчика.',action:'createTile',count:3},
 {title:'Пять огней',description:'Создай цикл, который пять раз вызовет lightLamp().',hint:'Поставь нужное количество повторов в условии и помести команду для огня внутрь скобок.',action:'lightLamp',count:5},
 {title:'Четыре кристалла',description:'Создай цикл, который четыре раза вызовет collectCrystal().',hint:'Используй счётчик от нуля и новую команду внутри фигурных скобок.',action:'collectCrystal',count:4},
 {title:'Зарядка портала',description:'Создай переменную energy со значением 0. Затем в цикле четыре раза добавь к ней 3.',hint:'Создай переменную до цикла, а сложение помести внутрь него.',action:'energy',count:4}
]
export function validateLoop(stage,code){
 if(!stage||typeof code!=='string'||code.length>2000)return false
 const s=code.replace(/\/\/[^\n]*/g,'').trim()
 const header=String.raw`for\s*\(\s*let\s+([A-Za-z_$][\w$]*)\s*=\s*0\s*;\s*\1\s*<\s*${stage.count}\s*;\s*\1\s*\+\+\s*\)`
 const body=stage.action==='energy'?String.raw`energy\s*=\s*energy\s*\+\s*3\s*;?`:String.raw`${stage.action}\s*\(\s*\)\s*;?`
 const prefix=stage.action==='energy'?String.raw`let\s+energy\s*=\s*0\s*;\s*`:''
 return new RegExp(String.raw`^${prefix}${header}\s*\{\s*${body}\s*\}\s*;?$`).test(s)
}
