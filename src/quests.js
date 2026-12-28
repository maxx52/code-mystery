import { validateCondition, validateValue } from './learningRuntime.js'

export const quests=[
{id:"portal",name:"Пробуждение портала",topic:"Переменные",description:"Чтобы зажечь портал, нужно 100 единиц энергии. Создай переменную energy и положи в неё это число.",starter:"",hint:"В этом задании имя переменной — energy. Проверь, что именно это имя объявлено и что в ней хранится нужное число.",value:100,variable:"energy",xp:50},
{id:"library",name:"Тайна книги",topic:"Строки",description:"Книга откроется по слову «свет». Создай переменную spell и сохрани в ней это слово маленькими буквами.",starter:"",hint:"В этом задании переменная должна называться spell. Сохрани в ней текст, а не число; вспомни, как компьютер отличает текст от имени переменной.",value:"свет",variable:"spell",xp:75},
{id:"robot",name:"Оживший робот",topic:"Числа",description:"Роботу нужно пройти пять шагов. Создай переменную steps. Сохрани количество шагов числом.",starter:"",hint:"Имя переменной указано в задании: steps. Роботу нужно знать количество шагов; сохрани число, не превращая его в текст.",value:5,variable:"steps",xp:100},
{id:"forest",name:"Ворота леса",topic:"Условия",description:"Ворота можно открыть только ключом. В hasKey уже записано, есть ли он. Для проверки подойдёт if. Вызови готовую команду openGate только при наличии ключа.",starter:"",hint:"Используй имена из задания: условие hasKey и действие openGate. Вызов открытия должен находиться внутри условия, а не выполняться всегда.",value:true,variable:"condition",xp:125},
{id:"loops",name:"Звёздный мост",topic:"Циклы",description:"Пробуди звёздный мост с помощью повторений.",hint:"Цикл повторяет команды внутри фигурных скобок.",xp:150},
{id:"while",name:"Тайна светлячков",topic:"Цикл while",description:"Разбуди светлячков и освети тропинку.",hint:"Цикл while повторяется, пока условие истинно.",xp:150},
{id:"arrays",name:"Тайна зачарованных кристаллов",topic:"Массивы JavaScript",description:"Верни свет пяти кристаллам в магическом саду.",duration:"30–40 минут",xp:150},
{id:"alchemy",name:"Тайна алхимической лаборатории",topic:"Объекты JavaScript",description:"Собери свойства котла и верни лаборатории свет.",duration:"35–45 минут",xp:150},
{id:"functions",name:"Тайна древних заклинаний",topic:"Функции JavaScript",description:"Объяви функции, разожги пять рун и раскрой древний гримуар.",duration:"35–45 минут",xp:175},
{id:"function-parameters",name:"Башня магических механизмов",topic:"Параметры, аргументы и return",description:"Запусти шесть механизмов и сердце башни.",duration:"40–50 минут",xp:200},
{id:"creature-sanctuary",name:"Хранилище волшебных существ",topic:"Массивы объектов",description:"Верни шесть страниц волшебного бестиария.",duration:"40–50 минут",xp:225},
{id:"magic-library",name:"Магическая книга знаний",topic:"Методы массивов · find, filter, map, reduce",description:"Зажги шесть печатей древней библиотеки Академии.",duration:"45–60 минут",xp:250}
];
export function validateQuest(quest, code) {
  if (!quest) return Promise.resolve(false)
  if (quest.variable === 'condition') return validateCondition(code, 'hasKey', 'openGate')
  if (quest.variable) return validateValue(code, quest.variable, quest.value)
  return Promise.resolve(false)
}
