export const quests=[
{id:"portal",name:"Пробуждение портала",topic:"Переменные",description:"Установи энергию портала на 100.",starter:"",hint:"Представь подписанный сосуд: сначала создай переменную с нужным именем, затем положи в неё требуемое число. Вспомни пример с кристаллами.",value:100,variable:"energy",xp:50},
{id:"library",name:"Тайна книги",topic:"Строки",description:"Создай переменную spell со словом свет.",starter:"",hint:"Нужно сохранить текст, а не число. Вспомни, как компьютер отличает текст от имени переменной.",value:"свет",variable:"spell",xp:75},
{id:"robot",name:"Оживший робот",topic:"Числа",description:"Создай переменную steps со значением 5.",starter:"",hint:"Роботу нужно знать количество шагов. Создай именованное хранилище для числа, не превращая его в текст.",value:5,variable:"steps",xp:100},
{id:"forest",name:"Ворота леса",topic:"Условия",description:"Если найден ключ hasKey, вызови openGate().",starter:"",hint:"Сначала проверь, найден ли ключ. Действие открытия должно находиться внутри условия, а не выполняться всегда.",value:true,variable:"condition",xp:125},
{id:"loops",name:"Звёздный мост",topic:"Циклы",description:"Пробуди звёздный мост с помощью повторений.",hint:"Цикл повторяет команды внутри фигурных скобок.",xp:150},
{id:"while",name:"Тайна светлячков",topic:"Цикл while",description:"Разбуди светлячков и освети тропинку.",hint:"Цикл while повторяется, пока условие истинно.",xp:150},
{id:"arrays",name:"Тайна зачарованных кристаллов",topic:"Массивы JavaScript",description:"Верни свет пяти кристаллам в магическом саду.",duration:"30–40 минут",xp:150}
];
export function validateQuest(q,code){
if(!q||typeof code!=="string"||code.length>2000)return false;
const s=code.replace(/\/\/[^\n]*/g,"").trim();
if(q.variable==="condition")return /^if\s*\(\s*hasKey\s*\)\s*\{\s*openGate\s*\(\s*\)\s*;?\s*\}\s*;?$/.test(s);
const m=s.match(/^(?:let|const|var)\s+([A-Za-z_$][\w$]*)\s*=\s*(?:(\d+)|(["'])(.*?)\3)\s*;?$/s);
return !!m&&m[1]===q.variable&&(typeof q.value==="number"?Number(m[2])===q.value&&m[4]===undefined:m[4]===q.value);
}
