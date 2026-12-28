import { feedRows } from './feedExamples.js'
import { parse } from 'acorn'
import { full } from 'acorn-walk'
import { validateProgram, publicPetEnergies } from './learningRuntime.js'

const tips={
 syntax:['Скобки работают парами, как две обложки книги.','Сверь парные знаки и строку выше. Например, в «(8 + 2)» есть обе скобки.'],
 name:['Имя похоже на адрес. Даже большая буква может отправить тебя в другое место.','Сравни объявление и место использования по буквам. Например, box и Box — разные имена.'],
 index:['Первая ступенька здесь помечена нулём.','Подпиши места с нуля. В списке [8, 3, 5] число 3 стоит на месте 1.'],
 field:['Свойство — подписанная графа анкеты. Запись в соседнюю графу не исправит нужную.','Сверь имя карточки слева и название поля справа от точки. У книги title и pages хранят разные данные.'],
 type:['Цифры на вывеске и монеты в кошельке выглядят похоже, но складываются по-разному.','Проверь кавычки. При сложении «2» и 1 получится текст «21», а числа дадут 3.'],
 call:['Написать рецепт и приготовить блюдо — два разных шага.','Найди место запуска. Для примера, имя clap обозначает команду, а clap() запускает хлопок.'],
 return:['Если повар оставит блюдо на кухне, гость ничего не получит.','Проследи путь от входа до выхода. Например, функция цены должна через return отдать стоимость покупки.'],
 save:['Подсчёт на листке сам по себе не меняет запись в журнале.','Проверь, куда попадает результат. Например, после одного гола запиши новый счёт в поле очков команды.'],
 condition:['Условие работает как дверь с пропуском.','Проверь обе стороны границы. При правиле «от 8 лет» семилетний ждёт, а восьмилетний проходит.'],
 loop:['Каждый круг похож на шаг по лестнице. Нужно приблизиться к остановке.','Выпиши счётчик перед каждым шагом. Например, при старте с 2 и остановке перед 5 будут шаги 2, 3, 4.'],
 check:['Проверяй программу как маршрут с остановками.','Запиши начальное значение и результат каждого действия. Например, из 8 яблок отдали 2 → осталось 6.']
}
export function guide(t){
  if(['loops','while'].includes(t.lesson)||t.id==='count'||t.id==='care')return 'loop'
  if(t.lesson==='forest'||t.id==='switch')return 'condition'
  if(t.lesson==='functions')return 'call'
  if(t.lesson==='function-parameters'&&t.id!=='collect')return 'return'
  if(['feed','boost','collect','ready'].includes(t.id))return 'save'
  if(t.lesson==='arrays')return 'index'
  if(['alchemy','creature-sanctuary'].includes(t.lesson))return 'field'
  return 'type'
}
export function explain(t,kind=guide(t),problem=t.example,rows=[]){
  return {levels:[problem,...tips[kind]],rows}
}
export async function diagnose(t,code){
  const say=(kind,msg,rows)=>explain(t,kind,msg,rows)
  const nodes=[]
  try { full(parse(code,{ecmaVersion:'latest'}),n=>nodes.push(n)) }
  catch(e){return say('syntax','Не удалось прочитать запись около строки '+(e.loc?.line||1)+', позиция '+((e.loc?.column||0)+1)+'. Проверь знаки рядом и перед этим местом.')}
  if(!code.trim())return say(guide(t),'Редактор пуст. '+t.instruction)
  if(t.lesson==='magic-library'&&code.trim())return (await import('./libraryCheck.js')).libraryFeedback(t,code)
  const of=type=>nodes.filter(n=>n.type===type)
  const vars=of('VariableDeclarator')
  const calls=of('CallExpression')
  const members=of('MemberExpression')
  const fn=nodes.filter(n=>/Function/.test(n.type))
  const loops=nodes.filter(n=>/^(For|While|DoWhile).*Statement$/.test(n.type))
  const fields=members.filter(n=>!n.computed)
  const pet=t.lesson==='creature-sanctuary'
  const feed=t.id==='feed'
  const alchemy=t.lesson==='alchemy'
  const array=t.lesson==='arrays'
  const indexed=members.find(n=>n.computed && n.object.name===(pet?'pets':'crystals') && n.property.type==='Literal')
  const setup=feed?t.given:alchemy&&t.given?t.given:''
  const test=values=>validateProgram(code,[{setup,values}])
  if(array||pet||alchemy){
    const target={first:0,third:2,name:1,feed:0}[t.id]
    if(indexed && target!==undefined && Number(indexed.property.value)!==target &&
       members.filter(n=>n.computed).length===1 && !feed)
      return say('index','Ты нашла список. Индекс '+indexed.property.value+' не соответствует нужному месту. Пересчитай места с нуля.')
    const limit=pet?2:3
    if(indexed && (array||['name','feed'].includes(t.id)) && Number(indexed.property.value)>=limit)
      return say('index','Ты обращаешься к списку. В начале примера мест всего '+limit+'. Проверь индекс '+indexed.property.value+'.')
    const typo=fields.find(n=>{
      const obj=n.object
      if(obj.name==='potion')return !['name','power','ready'].includes(n.property.name)
      if(obj.object?.name==='pets')return !['name','energy'].includes(n.property.name)
      return ['pets','crystals'].includes(obj.name)&&['lenght','lenth','leng','pushh'].includes(n.property.name)
    })
    if(typo)return say('field','Ты обращаешься к полю «'+typo.property.name+'». Такого имени нет в исходных данных. Проверь написание.')
  }
  if(feed){
    const energies=await publicPetEnergies(code)
    if(!energies)return say('field','Не удалось получить результат. Проверь, что pets уже дан и ты обращаешься к существующей карточке.')
    const first = feedRows(0,energies)
    const rows = first.map(r=>r.label+' · было '+r.before+', получилось '+(r.actual??'нет числа')+', нужно '+r.expected+(r.matches?' ✓':' ✗'))
    if(first.every(r=>r.matches)){
      const other = await publicPetEnergies(code,1)
      if(!other)return say('field','Первый пример совпал. На втором код не дал результата. Проверь его с энергией 9 и 0.')
      const second = feedRows(1,other)
      const missed = !second[0].matches
      const changed = !second[1].matches
      const threshold = of('BinaryExpression').some(n=>n.operator==='<' && n.left.property?.name==='energy' && n.right.value===7)
      const why = threshold && other[0]===9 && other[1]===3
        ? 'Условие «энергия меньше 7» выбирает голодных. Для первого 9 < 7 неверно, и он пропускает кормление. Для второго 0 < 7 верно, и он получает порцию. По заданию выбираем по месту в очереди.'
        : missed && changed
        ? 'Изменились не те числа. Выбирай по месту в очереди. Даже сытый первый питомец получает 3, а голодный второй ждёт.'
        : missed ? 'Первым может оказаться питомец с энергией 9. Ему тоже полагается порция. Прибавь её к тому запасу, который был у него в начале.'
        : changed ? 'Даже если у второго питомца 0 энергии, его карточку менять нельзя. Кого ты выбираешь для кормления?'
        : 'Числа в двух примерах совпали. Проверь список из пяти питомцев. Сохрани сами карточки, их имена и порядок. Меняется только энергия первого.'
      return {levels:[why,'У первого питомца индекс 0. Для выбора одной карточки цикл и условие не нужны.','Вспомни, как меняют поле на примере игры. Если команда забила гол, запись team.score += 1 увеличивает её прежний счёт.'],rows:[],comparison:second}
    }
    if(energies && energies[1]!==7)return say('field','У Маи должна остаться прежняя энергия. Проверь, какую карточку ты выбрала для записи. Кормим только первого питомца.',rows)
    if(energies && energies[0]===null)return say('type','У первой карточки нет числового значения energy. Проверь имя поля и тип записи.',rows)
    if(energies && energies[0]===4){
      const aliases=new Set(), reads=new Set()
      for(const {id,init} of vars){
        if(init?.object?.name==='pets'&&init.property.value===0)aliases.add(id.name)
        if(aliases.has(init?.object?.name)&&init.property.name==='energy')reads.add(id.name)
      }
      const sum=of('BinaryExpression').find(n=>n.operator==='+'&&reads.has(n.left.name)&&n.right.value===3)
      if(sum && vars.some(v=>v.init===sum))return say('save','Ты нашла Пуха, прочитала его энергию и вычислила сумму. Но результат не записан обратно в свойство energy Пуха. В карточке осталось 4. Проверь, куда записываешь сумму.',rows)
      return say('save','Код выполнился, но энергия Пуха осталась прежней. Проверь, записывается ли результат в свойство исходной карточки.',rows)
    }
    return say('save','Пух начинает с 4. После одной порции у него должно быть 7. Сколько ты прибавила?',rows)
  }
  if(t.id==='boost'&&await test({'potion.power':4}))return say('save','Код выполнился. Сила осталась равна 4. Запиши новое число в то же поле.', ['Сила 4 → ожидается 6'])
  const required={portal:['energy','crystal'],library:['spell','word'],robot:['steps','distance']}[t.lesson]?.[+(t.id==='trial')] ||
    (array?({palette:'crystals',first:'first',third:'third',size:'count'})[t.id]:t.lesson==='while'?'i':t.id==='energy'?'energy':null)
  if(required){
    const v=vars.find(n=>n.id.name===required)
    if(!v)return say('name','Запись читается. Проверь объявление переменной с обязательным именем '+required+'.')
    if(v.init?.type==='Literal'&&typeof v.init.value!==(t.lesson==='library'||['first','third'].includes(t.id)?'string':'number'))
      return say('type','Имя '+required+' верное. Проверь тип начального значения. '+t.example)
  }
  if(t.lesson==='forest'&&of('IfStatement').length){
    const flag=t.id==='mission'?'hasKey':'hasLight'
    const action=t.id==='mission'?'openGate':'showPath'
    for(const value of [false,true]){
      if(await validateProgram(code,[{setup:'const '+flag+'='+value,actions:[action],calls:{[action]:Number(!value)}}]))
        return say('condition','Условие есть. При '+flag+' = '+value+(value?' команда не сработала.':' команда сработала лишний раз.')+' Проверь, когда выполняется ветка if.')
    }
  }
  if(guide(t)==='loop'&&loops.length&&['while','loops'].includes(t.lesson)&&t.id!=='energy'){
    const goal=t.count
    for(const count of [goal-1,goal+1,0]){
      if(await validateProgram(code,[{actions:[t.id],calls:{[t.id]:count}}]))
        return say('loop','Цикл есть. Проверь начальное число, условие остановки и шаг.', ['Вызовов '+count+' → ожидается '+goal])
    }
  }
  if(t.lesson==='while' && loops.length && !of('WhileStatement').length)
    return say('loop','Повторение есть. В этом уроке потренируй именно while — проверку перед каждым шагом.')
  if(guide(t)==='loop'&&!loops.length)return say('loop','Код читается, но проверка ждёт цикл. '+t.example)
  if(guide(t)==='return'&&fn.length&&!of('ReturnStatement').length&&!fn.some(n=>n.expression))
    return say('return','Функция есть, но у неё нет return. Без него результат не попадёт к тому, кто её вызвал.')
  if(t.lesson==='forest'&&!of('IfStatement').length&&!of('ConditionalExpression').length&&!of('LogicalExpression').length)
    return say('condition','Запись читается. Проверь, зависит ли действие от флажка. '+t.example)
  if((['functions','forest','while','loops'].includes(t.lesson)&&t.id!=='energy'||t.id==='collect')&&!calls.length)
    return say('call','Запись читается, но вызова команды нет. '+t.example)
  if(t.id==='collect'&&!vars.length)return say('save','Есть вызов, но проверка ждёт результат в новой переменной вне функции.')
  const missing=of('Identifier').find(n=>!vars.some(v=>v.id.name===n.name)&&!fn.some(f=>f.id?.name===n.name||f.params.some(p=>p.name===n.name))&&
    ![t.given,t.instruction,t.example].some(s=>s.includes(n.name))&&!['Math','Number','String','Array','Object','console','undefined'].includes(n.name))
  if(missing&&!nodes.some(n=>/Pattern/.test(n.type)))return say('name','Проверь имя «'+missing.name+'». Я не нашёл его среди объявлений и данных задания. Проверь буквы и место объявления.')
  return say(guide(t),'Запись читается. Проверка не подтвердила все условия задания. '+t.instruction+' '+t.example)
}
