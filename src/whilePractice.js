// Recognise only the small teaching grammar; never evaluate learner input.
export const stages=[
 {title:'Разбуди светлячков',description:'Создай переменную i со значением 0. Пока i меньше 3, вызывай wakeFirefly() и увеличивай i на 1.',hint:'Создай счётчик перед while. Внутри цикла нужны команда и увеличение счётчика.',count:3,action:'wakeFirefly',success:'Три светлячка проснулись!'},
 {title:'Огни на тропинке',description:'Начни счётчик i с 0. Пока i меньше 4, вызывай lightLantern() и увеличивай i на 1.',hint:'Условие проверяется перед каждым повтором. Не забудь изменить счётчик внутри скобок.',count:4,action:'lightLantern',success:'Четыре фонаря осветили путь!'},
 {title:'Собери звёзды',description:'Начни счётчик i с 0. Пока i меньше 5, вызывай collectStar() и увеличивай i на 1.',hint:'Когда счётчик достигнет нужного числа, условие станет ложным и цикл остановится.',count:5,action:'collectStar',success:'Пять звёзд сияют в шкатулке!'}
]
export function validateWhile(stage,code){
 if(!stage||typeof code!=='string'||code.length>2000)return false
 const s=code.replace(/\/\/[^\n]*/g,'').trim()
 const p=String.raw`^let\s+i\s*=\s*0\s*;\s*while\s*\(\s*i\s*<\s*${stage.count}\s*\)\s*\{\s*${stage.action}\s*\(\s*\)\s*;\s*(?:i\s*\+\+|i\s*=\s*i\s*\+\s*1)\s*;?\s*\}\s*;?$`
 return new RegExp(p).test(s)
}
