import { stages as loops, validateLoop } from './loopPractice.js'
import { stages as whileTasks, validateWhile } from './whilePractice.js'
import { stages as arrays, validateArrayStage } from './arrayPractice.js'
import { alchemyStages, validateAlchemyStage } from './alchemyPractice.js'
import { runicStages, validateRunicStage } from './runicHall.js'
import { stages as tower, checkTower } from './tower.js'
import { stages as sanctuary, checkSanctuary } from './sanctuary.js'
import { challenges, validateChallenge } from './challenges.js'
import { quests, validateQuest } from './quests.js'

import {stages as library,given,libraryId} from './magicLibrary.js'
import {validateLibrary} from './libraryCheck.js'
export const tasks = {}
function add(lesson, id, title, instruction, example, given='') {
  const key = lesson+'/'+id
  if(!id||tasks[key])throw Error("Некорректный идентификатор "+key)
  tasks[key] = { key, lesson, id, title, instruction, example, given }
}
for(const q of quests.filter(q=>challenges[q.id])){
  for(const [id,t] of [['mission',q],['trial',challenges[q.id]]]){
    const forest=q.id==='forest'
    const name=t.variable
    const value=t.value
    add(q.id,id,id==='mission'?'Миссия':'Испытание',t.description,forest
      ? 'Флажок и команда уже есть. Не меняй флажок и имена. Проверь его через if. true (да) → одно действие, false (нет) → ни одного.'
      : 'Начни с пустого листа. Объяви переменную с точным именем '+name+'. Сохрани '+(typeof value==='number'?'число без кавычек':'текст в кавычках')+'. Получится '+name+' → '+value)
  }
}
for(const [lesson,list] of Object.entries({loops,while:whileTasks})){
  for(const t of list){
    add(lesson,t.action,t.title,t.description,t.action==='energy'
    ? 'Имя energy обязательно. Следи за запасом после каждого круга. 0 → 3 → 6 → 9 → 12.'
    : 'Команда '+t.action+' уже есть. Вызывай её внутри цикла один раз за круг. '+(lesson==='while'?'Создай счётчик i для while. Меняй его на каждом круге. В конце i = '+t.count+'.':'Имя счётчика свободное.')+' Всего вызовов → '+t.count+'.')
    tasks[lesson+'/'+t.action].count=t.count
  }
}
const colors='crystals → [«розовый», «золотой», «зелёный»]'
arrays.forEach((t,i)=>add('arrays',t.id,t.color,t.task,[
  'Начни с пустого листа. Обязательное имя списка crystals. Собери три строки в квадратных скобках.',
  'Считай места с нуля. Список сохрани. first → розовый.',
  'Места идут от нуля. Список сохрани. third → зелёный.',
  'Прочитай длину списка (length). Список сохрани. count → 3.',
  'Добавь в конец без перестановки. После трёх прежних цветов появятся ещё два. Длина → 5.'
][i],i?colors:''))
alchemyStages.forEach((t,i)=>add('alchemy',t.id,t.title||t.color,t.task,[
  'Создай карточку potion. Внутри две пары «имя свойства и значение». Проверь кавычки у текста.',
  'Прочитай поле через точку. Получится число 4. Карточку сохрани без изменений.',
  'Прочитай силу, прибавь 2 и запиши в то же поле. power → 6. Имя сохрани.',
  'Запиши новое поле в прежнюю карточку. true означает «да», пишется без кавычек. Теперь полей три.',
  'Собери новую карточку cauldron. Проверь по порядку типы полей — текст, число, логическое значение.'
][i],t.starter))
runicStages.forEach((t,i)=>add('functions',t.id,t.title,t.task,[
  'Объявление → тишина. Когда проверка запустит функцию → одна вспышка.',
  'Вызов запускает готовую инструкцию. Ожидается одна вспышка.',
  'Функцию запустит проверка. Книга → свеча → звон.',
  'После твоих вызовов → три вспышки.',
  'Сначала опиши помощников, потом главную функцию. Запусти её один раз. Книга → свет → звук.'
][i]+' Сохрани имена функций и готовые команды.',t.given))
tower.forEach(([title,given,text],i)=>add('function-parameters',tower[i].id,title,text,[
  'Вход 4 → верни 7.', 'Запас 3 и расход 5 → верни −2.', 'Площадь квадрата — сторона, умноженная на себя. Сторона 4 → верни 16.',
  'Сохрани исходные данные. Если energy равна 2, новая переменная хранит 10.',
  '9 → ждём, 10 → пуск.', 'Проверь помощников и общий результат. Входы 2 и 3 → 4 и 8 → итог 12.'
][i]+' Пример для самопроверки. Числа могут меняться.',given))
sanctuary.forEach(([title,given,text],i)=>add('creature-sanctuary',sanctuary[i].id,title,text,[
  'Собери две карточки в один список. Сначала Пух, затем Мая.',
  'Выбери карточку, затем прочитай имя. Список сохрани. Имя своей переменной выбирай сама.',
  'Первое место имеет индекс 0. Прибавь 3 к запасу только этой карточки. Если в начале было 9 и 0, должно стать 12 и 0.',
  'Собери одну новую карточку. После добавления получится Пух → Мая → Искра.',
  'Имя счётчика свободное. Начни с нуля и отмечай только подходящих. 4 → да, 7 → нет.',
  'Имя функции свободное. Сохрани имена и порядок. Отметь каждое кормление и верни итог после цикла.'
][i],given))
library.forEach((s,i)=>add(libraryId,s.id,s.title,s.instruction,s.example,i===5?given.slice(14):given))
export const lessonTasks = lesson => Object.values(tasks).filter(t=>t.lesson===lesson)

// Rehearsal reuses lesson checks but cannot advance a stage or award XP.
export async function rehearse(t,code){
  const i=lessonTasks(t.lesson).indexOf(t)
  switch(t.lesson){
    case libraryId:return validateLibrary(i,code)
    case 'loops':return validateLoop(loops[i],code)
    case 'while':return validateWhile(whileTasks[i],code)
    case 'arrays':return validateArrayStage(i,code)
    case 'alchemy':return validateAlchemyStage(i,code)
    case 'functions':return validateRunicStage(i,code)
    case 'function-parameters':return !(await checkTower(i,code))
    case 'creature-sanctuary':return !(await checkSanctuary(i,code))
    default:return t.id==='trial'?validateChallenge(t.lesson,code):validateQuest(quests.find(q=>q.id===t.lesson),code)
  }
}
