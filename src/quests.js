export const quests=[
{id:"portal",name:"Пробуждение портала",topic:"Переменные",description:"Установи энергию портала на 100.",starter:"let energy = 0;",hint:"let energy = 100;",value:100,variable:"energy",xp:50},
{id:"library",name:"Тайна книги",topic:"Строки",description:"Создай переменную spell со словом свет.",starter:'let spell = "";',hint:'let spell = "свет";',value:"свет",variable:"spell",xp:75},
{id:"robot",name:"Оживший робот",topic:"Числа",description:"Создай переменную steps со значением 5.",starter:"let steps = 0;",hint:"let steps = 5;",value:5,variable:"steps",xp:100},
{id:"forest",name:"Ворота леса",topic:"Условия",description:"Если найден ключ hasKey, вызови openGate().",starter:"if (hasKey) {\n  // твой код\n}",hint:"if (hasKey) { openGate(); }",value:true,variable:"condition",xp:125}
];
export function validateQuest(q,code){
if(!q||typeof code!=="string"||code.length>2000)return false;
const s=code.replace(/\/\/[^\n]*/g,"").trim();
if(q.variable==="condition")return /^if\s*\(\s*hasKey\s*\)\s*\{\s*openGate\s*\(\s*\)\s*;?\s*\}\s*;?$/.test(s);
const m=s.match(/^(?:let|const|var)\s+([A-Za-z_$][\w$]*)\s*=\s*(?:(\d+)|(["'])(.*?)\3)\s*;?$/s);
return !!m&&m[1]===q.variable&&(typeof q.value==="number"?Number(m[2])===q.value&&m[4]===undefined:m[4]===q.value);
}