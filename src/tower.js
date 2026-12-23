import { parse } from 'acorn'
import { simple as walk } from 'acorn-walk'
import { validateProgram } from './learningRuntime.js'

export const towerId = 'function-parameters'
export const movie = [
  ['🏰','Вход в башню','Кира, мы внутри башни! Слышишь тишину? Обычно здесь поют шесть механизмов. Поднимись со мной к сердцу башни.',''],
  ['⚙','Всё остановилось','Золотые шестерни застыли. В трубах нет света. Давай выясним, почему старое заклинание перестало помогать инженерам.',''],
  ['🔋','Первая попытка','Я посылаю три искры. Смотри, стрелка на приборе дошла до трёх. Пока всё работает!','function meter() { return 3 }'],
  ['💤','Всегда одно число','Теперь нужно семь искр. Но прибор опять показывает три. Значение записано внутри. Неужели придётся переписывать заклинание каждый раз?','meter()   // 3'],
  ['📥','Место для данных','Оставим место для числа и дадим ему имя. Такое имя в скобках при объявлении функции называется параметром.','function meter(level) {\n  return level\n}'],
  ['✨','Две посылки','При вызове передаём сначала три, потом семь. Это аргументы. Каждый раз параметр получает новое значение.','meter(3)\nmeter(7)'],
  ['📤','Ответ прибора','Команда ритёрн отдаёт показание туда, где мы вызвали функцию. Теперь его можно сохранить и передать следующему прибору.','const reading = meter(7)'],
  ['💗','Твой ход','Испытай приборы на стенде. За каждый исправленный механизм загорится одна труба. Запусти все шесть, чтобы сердце башни ожило!','']
].map((row,i)=>[...row,Math.round(i*100/7)])

export const theory = [
  ['1. Знакомая инструкция','В рецепте чая шаги записаны один раз. Чтобы приготовить вторую чашку, не нужно переписывать рецепт.',
    'function brew() {\n  pourWater()\n  addTea()\n}\nbrew()\nbrew()',
    'Слово function объявляет функцию. В фигурных скобках её тело. При объявлении вода ещё не льётся. Каждый вызов запускает оба шага заново.'],
  ['2. Параметр','У автомата напитков есть окошко для названия напитка. В инструкции на месте выбора стоит имя drink.',
    'function serve(drink) {\n  console.log(drink)\n}\nserve("какао")',
    'Параметр пишут между круглыми скобками при объявлении. Внутри он работает как местная переменная. При этом вызове drink хранит строку «какао», и автомат показывает её.'],
  ['3. Аргумент','Параметр похож на подпись пустой ячейки «Этаж», аргумент — на число, которое ты выбираешь в лифте.',
    'function floorLabel(floor) {\n  return "Этаж " + floor\n}\nfloorLabel(2)\nfloorLabel(7)',
    'Сначала в ячейку floor попадает число 2, потом в новом вызове 7. Аргумент — конкретное значение при вызове. Им может быть и результат выражения.'],
  ['4. Несколько параметров','В магазине важны и товар, и количество. В чеке это разные поля.',
    'function receipt(item, count) {\n  return item + " × " + count\n}\nreceipt("яблоко", 4)',
    'Имена разделяются запятыми. Первый аргумент, строка, достаётся item. Второй, число, попадает в count. Если поменять их местами, надпись тоже поменяется.'],
  ['5. Возвращаемое значение','Калькулятор выдаёт ответ после нажатия «равно». Дальше он ждёт нового примера.',
    'function minutes(hours) {\n  return hours * 60\n  console.log("ещё")\n}\nconst time = minutes(2)',
    'Сначала вычисляется 120. return сразу завершает этот вызов и отдаёт 120 в точку вызова. Строка ниже пропускается. Если выполнение дойдёт до конца без return, результатом будет специальное значение undefined.'],
  ['6. Что делать с ответом','Ценник в витрине можно прочитать, а сумму из кассы можно использовать в следующем расчёте.',
    'function half(price) { return price / 2 }\nconst sale = half(80)\nconst total = sale + 5\nconsole.log(half(total))',
    'Скидочная цена 40 сохраняется в sale. Добавляем доставку и получаем 45. Затем передаём 45 другой операции и печатаем 22,5. console.log показывает значение, но сам возвращает undefined. Для дальнейших расчётов используй возвращённое число.']
]

export const stages = [
  Object.assign(['Энергетический преобразователь','Одна функция с одним параметром. Названия выбираешь сама.','Прибор получает число зарядов и добавляет запас из трёх единиц. Верни новое число. При нуле запас тоже действует.','Что меняется при каждом запуске?','Назови входное число в скобках объявления и используй его внутри.','Убедись, что наружу передаётся сумма, а не только начальный заряд.'], {id:'reserve'}),
  Object.assign(['Двойной механизм','Одна функция с двумя параметрами. Первый — запас, второй — расход.','Верни, сколько осталось после расхода. Если расход больше запаса, ответ отрицательный. Имена свободные.','Представь кошелёк до и после покупки.','Проверь, какой параметр за что отвечает.','При одинаковых числах остаток равен нулю. Проверь также, что долг не превращается в положительное число.'], {id:'expense'}),
  Object.assign(['Возвращение магии','Одна функция с одним числовым параметром. Названия свободные.','Получив длину стороны квадратной пластины, вычисли её площадь и верни результат. Следующий механизм ждёт именно число.','Сколько клеток в каждом ряду и сколько рядов?','Можно умножить длины сторон или воспользоваться степенью.','Убедись, что результат покидает функцию. Сообщения в консоли недостаточно.'], {id:'area'}),
  Object.assign(['Магический накопитель','Даны число energy и готовая функция из инструкции ниже. Их не нужно объявлять снова.\nfunction collect(value) { return value + 8 }','Вызови collect с текущей энергией и сохрани полученное число в переменной вне функции. Название переменной свободное.','Чем отличается получение посылки от её хранения?','При каждом испытании энергия меняется. Передай данные со входа прибора.','Переменной должно достаться число из вызова, а не сама функция.'], {id:'collect'}),
  Object.assign(['Умный механизм','Одна функция с одним числом мощности. Выбери один из двух путей с помощью if и else. Имена свободные.','При мощности от 10 включительно верни строку «пуск», иначе строку «ждём». Проверь границу.','На какой стороне границы ровно десять?','Проверь оба пути. У каждого должен быть свой выход.','Сравни результаты для 9, 10 и 11. Проверь кавычки вокруг текста.'], {id:'switch'}),
  Object.assign(['Сердце башни','Объяви три функции. Имена нужны для подключения к приборам. Имена параметров свободные.','coil получает одно число и удваивает его. lens получает одно число и добавляет пять. heart получает два числа, передаёт первое в coil, второе в lens и возвращает сумму двух полученных чисел. Все три функции возвращают числа.','Сначала проверь каждый прибор отдельно.','Внутри главного механизма каждый помощник получает свой вход.','Если заменить один прибор, итог должен измениться вместе с ним. Используй оба возвращённых значения.'], {id:'heart'})
]

export const quiz = [
  ['Где записано имя параметра?', 'В объявлении', 'Только при вызове',0],
  ['Что передают при вызове?', 'Название инструкции', 'Аргумент',1],
  ['Как сопоставляются два аргумента с параметрами?', 'По позиции', 'По алфавиту',0],
  ['Что произойдёт со следующей строкой тела после return?', 'Выполнится позже', 'Она будет пропущена',1],
  ['Что получит переменная, если функция только печатает сообщение?', 'undefined', 'Текст сообщения',0]
]

const wrong = 'Проверь вычисление и тип ответа на разных входных данных.'
const missing = 'Функция не вернула значение. Проверь, по всем ли путям результат выходит наружу.'
const reversed = 'Похоже, аргументы перепутаны местами. Сверь первый и второй входы.'
const unused = 'Один из параметров не влияет на результат. Проверь, где он участвует в вычислении.'
const storage = 'Результат не сохранён. Проверь вызов и значение переменной после него.'
const blocked = 'Здесь доступны только учебные вычисления. Обращения к странице, сети и глобальной среде не нужны.'
const forbidden = new Set(['document','window','globalThis','self','fetch','XMLHttpRequest','navigator','location','localStorage','WebSocket','Function','eval','constructor','__proto__','Worker'])
const setup = 'var console = {log() {}}'
const unique = () => '__check'+crypto.randomUUID().replaceAll('-','')
const inputSets = [[[0],[2],[17],[-4],[2.5]], [[8,3],[3,8],[0,0],[8,1],[5,3],[13,2]], [[0],[1],[6],[11],[2.5]], [], [[0],[9],[10],[11],[9.9],[40]]]
const formulas = [x=>x+3,(x,y)=>x-y,x=>x*x,null,x=>x>=10?'пуск':'ждём']

async function accumulator(code, tree) {
  const names = tree.body.filter(n=>n.type==='VariableDeclaration').flatMap(n=>n.declarations.map(d=>d.id.name)).filter(Boolean)
  if (!names.length) return storage
  for (const name of names) {
    // Change the supplied implementation as well as the input to detect copied arithmetic.
    const probes = [[0,8],[12,8],[3,8],[12,19],[-5,2]].map(([energy,bonus])=>({
      setup: setup+';const energy='+energy+';function collect(value){return value+'+bonus+'}',
      values:{[name]:energy+bonus}
    }))
    if (await validateProgram(code,probes)) return ''
  }
  return storage
}

function cases(name, sets, formula, prefix='') {
  const result = unique()
  return sets.map(args=>({setup,invoke:prefix+';const '+result+' = '+name+'('+args.join(',')+')',values:{[result]:formula(...args)}}))
}

async function heart(code,tree) {
  const inputs = [[2,9],[0,0],[11,4],[5,4],[5,1]]
  const single = inputs.map(([x])=>[x])
  if (!await validateProgram(code,[...cases('coil',single,x=>2*x),...cases('lens',single,x=>x+5)])) return 'Проверь отдельно, что каждый маленький механизм возвращает нужное число.'
  // Perturb the actual return of each helper independently. Ignored calls cannot pass.
  if (!await validateProgram(code,cases('heart',inputs,(x,y)=>2*x+y+5))) return 'Проверь, какой аргумент получает каждый прибор и как складываются ответы.'
  // Temporarily allow re-binding helper constants only in the instrumented copies.
  let probeCode=code
  for(const node of [...tree.body].reverse()) {
    if(node.kind==='const' && node.declarations.some(d=>['coil','lens'].includes(d.id.name)))
      probeCode=probeCode.slice(0,node.start)+'let'+probeCode.slice(node.start+5)
  }
  for (const [a,b] of [[7,0],[0,-4]]) {
    const probes=inputs.map(([x,y])=>{
      const left=unique(), right=unique(), result=unique()
      const invoke='const '+left+'=coil,'+right+'=lens;'+
        'coil=v=>{if(v!=='+x+')throw 1;return '+left+'(v)+'+a+'};'+
        'lens=v=>{if(v!=='+y+')throw 1;return '+right+'(v)+('+b+')};'+
        'const '+result+'=heart('+x+','+y+')'
      return {setup,invoke,values:{[result]:2*x+y+5+a+b}}
    })
    if (!await validateProgram(probeCode,probes)) return 'Проверь порядок входов и связь приборов. Сердце должно использовать ответы обеих функций.'
  }
  return ''
}

export async function checkTower(index,code) {
  if (!Number.isInteger(index) || !stages[index] || !code?.trim() || code.length>2000) return 'Напиши программу в редакторе, затем запусти проверку.'
  try {
    const tree = parse(code,{ecmaVersion:'latest'})
    const stop = ()=>{throw Error('blocked')}
    walk(tree,{Identifier(n){if(forbidden.has(n.name))stop()},MemberExpression(n){if(forbidden.has(n.computed?n.property.value:n.property.name))stop()},ThisExpression:stop,WithStatement:stop,ImportExpression:stop})
    if (index===3) return await accumulator(code,tree)
    const functions = tree.body.flatMap(n=>{
      if(n.type==='FunctionDeclaration') return [n]
      if(n.type!=='VariableDeclaration') return []
      return n.declarations.filter(d=>d.id.name && ['ArrowFunctionExpression','FunctionExpression'].includes(d.init?.type))
        .map(d=>({...d.init,id:d.id}))
    }).filter(f=>!f.async&&!f.generator)
    const spec = index===5 ? [['coil',1],['lens',1],['heart',2]] : [[functions[0]?.id.name,index===1?2:1]]
    for (const [name,n] of spec) {
      const fn = functions.find(f=>f.id.name===name)
      if (!fn) return index===5?'Сверь три обязательных имени механизмов с заданием.':'Объяви обычную функцию со словом function.'
      if (fn.params.length!==n) return 'Функция не получила нужные данные. Проверь число параметров в объявлении.'
      let returns=fn.body.type!=='BlockStatement'
      const used = new Set()
      walk(fn.body,{ReturnStatement(node){if(node.argument)returns=true},Identifier(node){used.add(node.name)}})
      if (!returns) return missing
      if (fn.params.some(p=>p.name&&!used.has(p.name))) return unused
    }
    if (index===5) return await heart(code,tree)
    const name=spec[0][0], inputs=inputSets[index], formula=formulas[index]
    const probes=cases(name,inputs,formula)
    if (!await validateProgram(code,probes)) {
      if (index===1 && await validateProgram(code,cases(name,inputs,(x,y)=>y-x))) return reversed
      if (index===4) return 'Проверь текст ответа и отдельно случай ровно 10. У обеих ветвей должен быть результат.'
      return wrong
    }
    if (index===4) {
      const tests=[]
      walk(functions[0].body,{IfStatement(n){if(n.alternate)tests.push(n.test)}})
      for (const t of tests) {
        const flipped=code.slice(0,t.start)+'!('+code.slice(t.start,t.end)+')'+code.slice(t.end)
        if (!await validateProgram(flipped,probes)) return ''
      }
      return 'Используй if и else так, чтобы от выбора ветви зависел ответ.'
    }
    return ''
  } catch(e) { return e.message==='blocked'?blocked:'Проверь синтаксис, парные скобки и кавычки.' }
}
