import {simple} from 'acorn-walk'
import {parse} from 'acorn'
import {validateProgram} from './learningRuntime.js'

export const sanctuaryId='creature-sanctuary'
export const movie=[
 ['🌿','Ворота заповедника','Кира, шагни за светящуюся арку! Здесь, за старой башней Академии, начинается заповедник. Иди за мной по дорожке к пруду.',''],
 ['🦄','У воды','Видишь маленького дракона? Он греет крылья. У воды пьёт единорог, а над крышей кружит феникс. Как узнать, кто уже завтракал?',''],
 ['📖','Исчезнувшие страницы','Ой, древний бестиарий совсем пуст! Из него пропали имена, виды, здоровье и запас энергии всех обитателей. Попробуем вернуть записи.',''],
 ['🐲','Первая находка','Под крылом остался клочок бумаги. Это Луч, маленький дракон. Здоровье у него отличное, а энергии осталось всего четыре единицы.','Луч · дракон · ❤️ 10 · ⚡ 4'],
 ['✨','Карточка Луча','Соберём сведения в объект. Между фигурными скобками запишем свойства. У каждого есть имя, а сразу после двоеточия стоит его значение.','const ray = {name:"Луч", kind:"дракон", health:10, energy:4}'],
 ['🦄','Целая коллекция','Для сотни жителей неудобно помнить сотню переменных. Положим карточки в один массив. Квадратные скобки держат коллекцию, запятая отделяет соседей.','const park = [ray, {name:"Ива", kind:"единорог", health:9, energy:7}]'],
 ['📚','Пора помочь','Смотри, Кира, на обложке зажглись шесть звёзд! Каждая спасённая страница вернёт частицу магии. Открой книгу и начни восстановление.','✧ ✧ ✧ ✧ ✧ ✧']
]
export const theory=[
 ['Что мы помним','Представь шкаф с пронумерованными полками. Массив хранит значения по порядку. Индекс — номер места, начиная с нуля. Объект похож на этикетку с несколькими полями. Каждое поле называется свойством.','const colors = ["синий","алый"]\nconst pen = {ink: colors[0]}\nfunction shade(item){ return item.ink }\nshade(pen)','Функция — инструкция, которую можно вызвать снова. Здесь она принимает этикетку и возвращает цвет чернил. Проследи путь слова «синий» от полки до ответа.'],
 ['Коллекция','В фотоальбоме на каждом месте лежит целая фотография с подписью. Объект тоже значение JavaScript, поэтому его можно положить на любое место массива.','const album = [\n  {city:"Омск", year:2020},\n  {city:"Томск", year:2021}\n]','Внешние [] охватывают весь альбом. Каждая пара {} собирает одну запись. Внутри неё запятая разделяет свойства, между закрывающей и открывающей фигурными скобками она разделяет записи.'],
 ['Как читать','В расписании сначала выбери строку, потом столбец. Индекс внутри [] даёт весь объект. Точка выбирает поле по имени. Если имя хранится в переменной, поставь её в квадратные скобки.','const day = [{hour:8},{hour:12}]\nconst key = "hour"\nday[0].hour\nday[0][key]\nday[0]["hour"]\nday.length','Все три чтения дают 8. Длина равна двум, поэтому последний индекс равен единице. У пустого списка длина ноль, первой записи ещё нет.'],
 ['Правка','На обложке тетради написано твоё имя. Даже если нельзя заменить саму тетрадь, внутри можно писать. const закрепляет связь с массивом, содержимое остаётся доступным для правки.','const bags = [{kg:6},{kg:8}]\nconst bag = bags[0]\nbag.kg -= 1\nbag.open = true','Оба имени ведут к той же сумке. Вычитаем один из старого веса и записываем пять. Отсутствовавшее поле open создаётся при записи. Вес второй сумки остался прежним.'],
 ['Пополнение','В очереди за билетами новичок встаёт в хвост. Метод push у самого массива принимает новую карточку и возвращает длину после добавления.','const line = [{ticket:17}]\nconst size = line.push({ticket:18})\nline.length','Был один билет, стало два. size хранит число 2. Очередь по-прежнему в line, и первый билет всё ещё на месте.'],
 ['Обход','Представь дежурство у классных растений. На каждой парте проверяем землю, поливаем сухую и ставим одну отметку за каждый политый горшок.','const pots = [{dry:true},{dry:false}]\nlet marks = 0\nfor(let i=0; i<pots.length; i++){\n  const pot = pots[i]\n  if(pot.dry){ pot.dry=false; marks++ }\n}','Начинаем с нуля. Перед шагом проверяем границу, после шага увеличиваем индекс. На первой парте условие верно, на второй ложно. Итого одна отметка. При пустом списке тело не запустится.'],
 ['Список на входе','Кассир получает корзину и сообщает сумму. Параметр — местное имя любой переданной корзины. Аргумент — конкретная покупка при вызове.','function cost(cart){\n  let sum = 0\n  for(const item of cart) sum += item.price\n  return sum\n}\ncost([{price:5},{price:7}])','Короткая форма for…of выдаёт сразу текущий объект. Сумма начинает с нуля при каждом вызове. return после обхода отдаёт 12. Если вернуть ответ раньше, касса пропустит товары.']
]
const data=`const pets = [
  { name: "Пух", energy: 4 },
  { name: "Мая", energy: 7 }
];`
export const stages=[
  Object.assign(['Восстановление бестиария','1. Пух · энергия 4\n2. Мая · энергия 7','Объяви переменную с массивом ровно из этих двух карточек по порядку. В каждой нужны строка name и число energy. Имя переменной выбираешь ты.','Сколько мест в коллекции?','Заключи каждую пару свойств в отдельный объект.','Проверь запятые между карточками и кавычки только у текста.'], {id:'create'}),
  Object.assign(['Знакомство с обитателями',data,'Массив pets уже дан, не переписывай его. Сохрани имя второго жителя в отдельной переменной. Здесь получится Мая, при смене карточек ответ тоже должен меняться.','Отсчёт начинается с нуля.','Выбери вторую карточку целиком.','Прочитай поле с именем у выбранной карточки.'], {id:'name'}),
  Object.assign(['Забота о существе',data,'В готовом массиве pets увеличь энергию первого питомца на 3. Корми его при любом запасе энергии. Остальных оставь как есть.','Первое место в массиве имеет индекс 0.','Нужна прежняя энергия.','Запиши сумму обратно в то же поле.'], {id:'feed'}),
  Object.assign(['Новый житель',data,'Список pets уже есть. Составь одну карточку с именем Искра (name) и энергией 9 (energy). Добавь её в конец командой push. Здесь станет три записи. Старые оставь на месте.','Вызови метод у коллекции.','Нужен один аргумент-объект.','Проверь типы имени и энергии.'], {id:'join'}),
  Object.assign(['Осмотр заповедника',data,'Найди тех, кому нужен корм. Пройди циклом по готовому списку pets. Считай жителей с energy строго меньше 5. Сохрани число в переменной. Здесь подходит один. Пустой список даёт ноль. Карточки не меняй.','Начни счёт заново перед обходом.','Проверь каждого, даже последнего.','При энергии ровно пять отметку не ставь.'], {id:'count'}),
  Object.assign(['Главный хранитель','Пример аргумента — '+data.split(' = ')[1],'Объяви функцию с одним параметром любого имени. Циклом проверь всех, каждому с energy ниже 6 добавь 2 энергии один раз. Верни число накормленных через return. Здесь энергии станут 6 и 7, ответ 1. Для пустого массива верни 0.','Работай со списком из параметра.','Правка и отметка нужны при одном и том же условии.','Возвращай итог после полного обхода.'], {id:'care'})
]
export const quiz=[
 ['Индекс первого места?','0','1',0],['Скобки объекта?','[]','{}',1],['Что измеряет length?','Число записей','Последний индекс',0],['Можно менять поле внутри const-объекта?','Нет','Да',1],['Куда добавляет push?','В конец','В начало',0],['Когда вернуть полный итог?','На первом шаге','После обхода',1]
]

import {feedExamples} from './feedExamples.js'
const sets=[...feedExamples,[5,4,0,6,9],[],[5],[6,6,6],[1,8,2],[9,9,9,9],[3,3,3,3]]
const residents=(values,n)=>values.map((energy,i)=>({name:n?'Лис'+n+i:['Пух','Мая'][i],energy}))
const mistakes=[
 'Проверь порядок, оба имени и числовой тип энергии.',
 'Сохрани именно имя второго жителя. Оно меняется от проверки к проверке.',
 'Прибавь три к прежнему запасу первой карточки и сохрани остальные.',
 'Вызови push у исходного списка и проверь оба поля новичка.',
 'Проверь счётчик на пустом списке и на границе 5.',
 'Проверь изменение энергии, границу 6 и число, которое возвращаешь после обхода.'
]
function scenarios(k,name){
 return sets.slice(0,[1,3,3,4,9,9][k]).map((list,n)=>{
   const records=residents(list,n)
   const source=k===5?'__input':k===0?name:'pets'
   const setup=k===0?'':`const ${source}=${JSON.stringify(records)}, __old=${source}.slice()
     const __keys=Object.keys, __array=Array.isArray
     let __added=0, __read=false
     ${k===1||k===2?`{
       const i=${k===1?1:0}, key="${k===1?'name':'energy'}"
       const watch=new Proxy(pets[i],{get(record,field){
         if(field===key)__read=true
         return record[field]
       }})
       pets[i]=__old[i]=watch
     }`:''}
     ${k===3?'Object.defineProperty(pets,"push",{value:function(...items){__added++;return Array.prototype.push.apply(this,items)}})':''}`
   const values={}
   if(k===1||k===2)values.__read=true
   let invoke=''
   if(k===1)values[name]=records[1].name
   if(k===2)records[0].energy+=3
   if(k===3){
     records.push({name:'Искра',energy:9})
     values.__added=1
   }
   if(k===4)values[name]=list.filter(x=>x<5).length
   if(k===5){
     invoke='const __result='+name+'(__input)'
     values.__result=list.filter(x=>x<6).length
     for(const r of records)if(r.energy<6)r.energy+=2
   }
   values[(k?'__array':'Array.isArray')+'('+source+')']=true
   values[source+'.length']=records.length
   records.forEach((r,i)=>{
     const obj=source+'['+i+']'
     values[obj+'.name']=r.name
     values[obj+'.energy']=r.energy
     values[(k?'__keys':'Object.keys')+'('+obj+').length']=2
     values['typeof '+obj]='object'
     if(k&&i<list.length)values[obj+'===__old['+i+']']=true
   })
   return {setup,invoke,values}
 })
}
export async function checkSanctuary(k,code){
 if(!code.trim()||code.length>2000)return 'Введи свой код до 2000 символов.'
 try{
   const tree=parse(code,{ecmaVersion:'latest'})
   const names=[],loops=[]
   let forbidden=false
   const loop=node=>loops.push(node)
   simple(tree,{Identifier(node){
     if(/^__(input|old|array|keys|result|added|read)$|^(globalThis|window|document|localStorage|navigator|location|self|XMLHttpRequest|WebSocket|Worker|fetch|eval|Function|constructor|prototype|__proto__)$/.test(node.name))forbidden=true
   },ThisExpression(){forbidden=true},ForStatement:loop,ForOfStatement:loop,ForInStatement:loop,WhileStatement:loop,DoWhileStatement:loop})
   if(forbidden)return 'Используй только данные задания и обычные переменные.'
   function collect(id){
     if(id?.type==='Identifier')names.push(id.name)
     if(id?.type==='ObjectPattern')id.properties.forEach(p=>collect(p.value))
     if(id?.type==='ArrayPattern')id.elements.forEach(collect)
   }
   for(const node of tree.body){
     if(node.type==='VariableDeclaration')node.declarations.forEach(d=>collect(d.id))
     if(k===5&&node.type==='FunctionDeclaration')collect(node.id)
   }
   if(k===5&&!tree.body.some(n=>n.type==='FunctionDeclaration'||n.type==='VariableDeclaration'))return 'Объяви функцию с параметром для списка.'
   if(k>=4&&!loops.length)return 'Для этой страницы нужен цикл по списку.'
   for(const name of k===2||k===3?['']:names){
     const tests=scenarios(k,name)
     if(!await validateProgram(code,tests))continue
     if(k>=4){
       let probe=code
       for(const l of loops.filter(x=>!loops.some(y=>y.start<x.start&&y.end>=x.end)).reverse())
         probe=probe.slice(0,l.start)+'{}'+probe.slice(l.end)
       if(await validateProgram(probe,tests))continue
     }
     return ''
   }
   return mistakes[k]
 }catch{return 'Проверь скобки, запятые, кавычки и объявления переменных.'}
}
