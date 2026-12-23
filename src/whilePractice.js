import { validateRepeats } from './learningRuntime.js'

export const stages=[
 {title:'Разбуди светлячков',description:'Создай переменную i со значением 0. Используй цикл while. Пока i меньше 3, вызывай wakeFirefly() и увеличивай i на 1.',hint:'В условии задания требуется счётчик с именем i. Объяви его до while; внутри цикла нужны команда и увеличение счётчика.',count:3,action:'wakeFirefly',success:'Три светлячка проснулись!'},
 {title:'Огни на тропинке',description:'Создай счётчик i и запиши в него 0. Используй цикл while. Пока i меньше 4, вызывай lightLantern() и увеличивай i на 1.',hint:'Продолжай использовать счётчик i, названный в задании. Условие проверяется перед каждым повтором; меняй счётчик внутри цикла.',count:4,action:'lightLantern',success:'Четыре фонаря осветили путь!'},
 {title:'Собери звёзды',description:'Создай счётчик i и запиши в него 0. Используй цикл while. Пока i меньше 5, вызывай collectStar() и увеличивай i на 1.',hint:'Сохрани имя счётчика i из задания. Когда он достигнет нужного числа, условие станет ложным и цикл остановится.',count:5,action:'collectStar',success:'Пять звёзд сияют в шкатулке!'}
]
export function validateWhile(stage, code) {
  return validateRepeats(code, stage, true)
}
