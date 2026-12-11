import { validateRepeats } from './learningRuntime.js'

export const stages=[
 {title:'Три плиты',description:'Создай цикл, который три раза вызовет createTile().',hint:'Вспомни пример с двумя повторами: измени условие счётчика.',action:'createTile',count:3},
 {title:'Пять огней',description:'Создай цикл, который пять раз вызовет lightLamp().',hint:'Поставь нужное количество повторов в условии и помести команду для огня внутрь скобок.',action:'lightLamp',count:5},
 {title:'Четыре кристалла',description:'Создай цикл, который четыре раза вызовет collectCrystal().',hint:'Используй счётчик от нуля и новую команду внутри фигурных скобок.',action:'collectCrystal',count:4},
 {title:'Зарядка портала',description:'Создай переменную energy со значением 0. Затем в цикле четыре раза добавь к ней 3.',hint:'Для этого задания используй имя energy: объяви переменную до цикла, а прибавление текущего значения помести внутрь повторения.',action:'energy',count:4}
]
export function validateLoop(stage, code) {
  return validateRepeats(code, stage)
}
