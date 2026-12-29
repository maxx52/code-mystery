import { parse } from 'acorn'
import { full } from 'acorn-walk'
import { validateProgram } from './learningRuntime.js'

export function challengeSyntax(code){
 if(typeof code!=='string'||code.length>2000)return {ok:false,reason:'Код должен быть текстом до 2000 символов.'}
 if(!code.trim())return {ok:false,reason:'Редактор пуст. Сначала напиши самостоятельную программу.'}
 try{parse(code,{ecmaVersion:'latest'})}catch(error){return {ok:false,reason:`Синтаксис не читается около строки ${error.loc?.line||1}. Проверь скобки, кавычки и запятые.`}}
 return {ok:true}
}

export async function checkChallenge(stage,code){
 const syntax=challengeSyntax(code)
 if(!syntax.ok)return syntax
 const count=(code.match(/8/g)||[]).length
 if(/(?:=|:)[ ]*["']?(?:Луна|Сад|Мая|Пух)["']?/.test(code)&&stage.id==='tower')return {ok:false,reason:'Проверка не подтвердила параметр. Точное число должно прийти на вход.'}
 try{
  let ok=false
  switch(stage.id){
   case 'awakening':ok=await validateProgram(code,[{values:{[Object.keys({}).length?'': 'energy']:12}}]);break
   // stage 1 explicitly accepts a chosen identifier via the variable declaration, not guest hardcoded hidden data.
  }
 }catch{}

 switch(stage.id){
  case 'awakening':{
   let declaration=false
   try{
    const tree=parse(code,{ecmaVersion:'latest'}),nodes=[]
    full(tree,n=>nodes.push(n))
    declaration=nodes.some(n=>n.type==='VariableDeclarator'&&n.init?.type==='Literal'&&n.init.value===12&&typeof n.init.value==='number')
   }catch{}
   return declaration&&!/(?:return|console|alert)/.test(code)?{ok:true}:{ok:false,reason:'Нужно объявить переменную с числом 12. Проверь const/let и отсутствующие кавычки.'}
  }
  case 'calculation':{
   const declaration=/\b(?:const|let|var)\s+([A-Za-z_$][\w$]*)\s*=\s*[^;]*(?:steps\s*\+\s*bonus|bonus\s*\+\s*steps)[^;]*;?/m.test(code)
   const oracle=await validateProgram(code,[{setup:'const steps=6; const bonus=3',values:{total:9}}])
   return declaration&&oracle?{ok:true}:{ok:false,reason:'Нужна сумма steps и bonus, сохранённая в total. Проверь знак + и имя результата.'}
  }
  case 'message':{
   const oracle=await validateProgram(code,[{values:{spell:'свет'}}])
   const declaration=/\b(?:const|let|var)\s+spell\s*=\s*["']свет["']/m.test(code)
   return declaration&&oracle?{ok:true}:{ok:false,reason:'spell должен хранить текст «свет» маленькими буквами.'}
  }
  case 'logic':{
   const oracle=await validateProgram(code,[{setup:'const doorOpen=false',values:{closed:true}}]).catch(()=>false)
   const expression=/!\s*doorOpen|doorOpen\s*={2,3}\s*false|(?:false\s*={2,3}\s*doorOpen)/m.test(code)
   const alt=/(?:const|let|var)\s+(closed|result|answer)\s*=\s*[^;]+/.test(code)
   return expression&&alt?{ok:true}:{ok:false,reason:'Проверь закрытую дверь логическим выражением. Нужно получить true для false.'}
  }
  case 'gate':{
   const oracleA=await validateProgram(code,[{setup:'const hasKey=true',actions:['openGate'],calls:{openGate:1}}])
   const oracleB=await validateProgram(code,[{setup:'const hasKey=false',actions:['openGate'],calls:{openGate:0}}])
   return oracleA&&oracleB&&/openGate\s*\(\s*\)/.test(code)?{ok:true}:{ok:false,reason:'Вызов openGate должен находиться внутри if и выполняться только при hasKey.'}
  }
  case 'bridge':{
   const oracleA=await validateProgram(code,[{actions:['lightLamp'],calls:{lightLamp:4}}])
   return oracleA?{ok:true}:{ok:false,reason:'Цикл должен вызвать lightLamp ровно четыре раза.'}
  }
  case 'crystals':{
   const setup='const crystals=["розовый","золотой","зелёный"]'
   const oracleA=await validateProgram(code,[{setup,values:{first:'розовый'}}])
   const declaration=/\b(?:const|let|var)\s+\w+\s*=/.test(code)
   return declaration&&oracleA?{ok:true}:{ok:false,reason:'first должен получить значение первого элемента списка, место с индексом 0.'}
  }
  case 'potion':{
   const oracleA=await validateProgram(code,[{setup:'const potion={name:"Луна",power:3}',values:{'potion.power':5}}])
   const oracleB=await validateProgram(code,[{setup:'const potion={name:"Луна",power:8}',values:{'potion.power':10}}])
   return oracleA&&oracleB?{ok:true}:{ok:false,reason:'Добавь 2 к прежнему potion.power и запиши в то же поле.'}
  }
  case 'spell':{
   try{
    const tree=parse(code,{ecmaVersion:'latest'}),nodes=[]
    full(tree,n=>nodes.push(n))
    const flash=nodes.find(n=>n.type==='FunctionDeclaration'&&n.id?.name==='flash')
    const inside=flash?nodes.filter(n=>n.type==='CallExpression'&&n.start>=flash.start&&n.end<=flash.end&&n.callee?.name==='spark'):[]
    const callSpark=nodes.filter(n=>n.type==='CallExpression'&&n.callee?.name==='spark').length
    return flash&&inside.length===1&&callSpark===1?{ok:true}:{ok:false,reason:'Функция flash должна вызывать готовую spark ровно один раз.'}
   }catch{return {ok:false,reason:'Функция flash должна вызывать готовую spark ровно один раз.'}}
  }
  case 'tower':{
   const oracleA=await validateProgram(code,[{invoke:'double(4)',values:{'double(4)':8}}])
   const oracleB=await validateProgram(code,[{invoke:'double(7)',values:{'double(7)':14}}])
   const hasParam=/function\s+double\s*\([^)]*\w[^)]*\)/.test(code)
   const hardcoded=/return\s*(?:8|14)/.test(code)
   return hasParam&&!hardcoded&&oracleA&&oracleB?{ok:true}:{ok:false,reason:'double должен принимать параметр и через return умножать входное число на 2.'}
  }
  case 'sanctuary':{
   const oracleA=await validateProgram(code,[{setup:'const pets=[{name:"Пух",energy:4},{name:"Мая",energy:7}]',values:{'pets[0].energy':7,'pets[1].energy':7}}])
   const oracleB=await validateProgram(code,[{setup:'const pets=[{name:"Пух",energy:9},{name:"Мая",energy:0}]',values:{'pets[0].energy':12,'pets[1].energy':0}}])
   return oracleA&&oracleB?{ok:true}:{ok:false,reason:'Изменяй только pets[0].energy и сохраняй результат в той же карточке.'}
  }
  case 'library':{
   const setup='const cards=[{name:"Луна",points:8},{name:"Мост",points:3},{name:"Сад",points:6}]'
   const oracleA=await validateProgram(code,[{setup,values:{names:['Луна','Сад']}}])
   const oracleB=await validateProgram(code,[{setup:'const cards=[{name:"Огонь",points:2},{name:"Река",points:9}]',values:{names:['Река']}}])
   return oracleA&&oracleB&&/filter/.test(code)&&/map/.test(code)?{ok:true}:{ok:false,reason:'Сначала отфильтруй cards по points > 5, затем map превратит подходящие карточки в имена.'}
  }
 }
 return {ok:false,reason:'Это испытание пока не распознано.'}
}
