import { validateRepeats } from './learningRuntime.js'

export const stages=[
 {title:'Разбуди светлячков',description:'Вызови готовую команду wakeFirefly() ровно 3 раза. Можно использовать while.',hint:'Отметь каждый вызов. Сколько ещё осталось?',count:3,action:'wakeFirefly',success:'Три светлячка проснулись!'},
 {title:'Огни на тропинке',description:'Вызови готовую команду lightLantern() ровно 4 раза. Можно использовать while.',hint:'Отметь каждый вызов. Сколько ещё осталось?',count:4,action:'lightLantern',success:'Четыре фонаря осветили путь!'},
 {title:'Собери звёзды',description:'Вызови готовую команду collectStar() ровно 5 раз. Можно использовать while.',hint:'Отметь каждый вызов. Сколько ещё осталось?',count:5,action:'collectStar',success:'Пять звёзд сияют в шкатулке!'}
]
export function validateWhile(stage, code) {
  return validateRepeats(code, stage, true)
}
