import {parse} from 'acorn'
import {full} from 'acorn-walk'
import {validateProgram,publicLibraryResult} from './learningRuntime.js'
import {books,stages} from './magicLibrary.js'

const sets=[books,[],[['Луна',0]], [['А',8],['Б',7],['Б',9]],
 [['Луна',11],['Луна',8],['Луна',11],['В',1]],
 [['День',2],['Сон',3],['Ночь',5],['День',2],['Луч',7]],
 [['Сад',31],['Луна',7],['Тень',8]]].map((set,i)=>i?set.map(([title,points])=>({title,points})):set)
function expected(k,list){
 switch(k){
 case 0:return list.find(b=>b.title==='Луна')
 case 1:return list.filter(b=>b.points>=8)
 case 2:return list.map(b=>b.title)
 case 3:return list.map(b=>({title:b.title,points:b.points+2}))
 case 4:return list.reduce((v,b)=>v+b.points,0)
 case 5:return list.filter(b=>b.points<8).map(b=>b.title)
 }
}
export function inspectLibrary(code){
 const tree=parse(code,{ecmaVersion:'latest'})
 const calls=[], names=[], defs=new Map(), nodes=[]
 let blocked=false
 full(tree,n=>{
   nodes.push(n)
   if(n.type==='Identifier'&&/^(?:__(?:source|input|guard|seen|changed|filtered|out)|globalThis|eval|Function)$/.test(n.name))blocked=true
   if(n.type==='CallExpression'&&n.callee.type==='MemberExpression'){
     const p=n.callee.property
     calls.push({method:n.callee.computed?p.value:p.name,args:n.arguments})
   }
 })
 for(const n of tree.body){
   if(n.type==='FunctionDeclaration')defs.set(n.id.name,n)
   if(n.type==='VariableDeclaration')for(const d of n.declarations){
     if(d.id.type==='Identifier')defs.set(d.id.name,d.init)
   }
 }
 for(const [name,node] of defs)names.push({name,fn:node?.type.includes('Function')})
 return {calls,names,defs,blocked,nodes}
}

// Instruments native operations in a fresh QuickJS context. A second run
// substitutes an empty result for one method at a time to check dependence.
function scenario(k,list,name,replace='',preview=false){
 const result=expected(k,list)
 const methods=stages[k].method.split(' + ')
 const setup=`
 const __source=${JSON.stringify(list)}
 let __changed=false
 const __guard={set(){__changed=true;return false},deleteProperty(){__changed=true;return false},defineProperty(){__changed=true;return false}}
 const __input=new Proxy(__source.map(x=>new Proxy(x,__guard)),__guard)
 ${k===5?'':'const books=__input'}
 const __seen=new Set(), __filtered=new Set()
 for(const method of ${JSON.stringify(methods)}){
   const native=Array.prototype[method]
   Object.defineProperty(Array.prototype,method,{writable:false,configurable:false,value:function(...args){
     const input=this===__input || (Array.isArray(this)&&this.length===__input.length&&__input.every((v,i)=>this[i]===v))
     const relevant=${k===5?'method==="map"?[...__filtered].some(row=>this===row||this.length===row.length&&row.every((v,i)=>v===this[i])):input':'input'}
     const out=native.apply(this,args)
     if(!relevant)return out
     if(method==='reduce'&&args[1]!==0)return out
     __seen.add(method)
     if(method==='filter')__filtered.add(out)
     if(method===${JSON.stringify(replace)})return method==='find'?undefined:method==='reduce'?out+97:[]
     return out
   }})
 }
 `
 const invoke='const __out='+name+(k===5?'(__input)':'')
 if(preview)return {setup,invoke,observeLibrary:true}
 const values={'!__changed':true}
 if(!replace)for(const m of methods)values['__seen.has("'+m+'")']=true
 if(k===0)values['__out==='+(result?'__input['+list.indexOf(result)+']':'undefined')]=true
 else if(k===4)values.__out=result
 else {
   values['Array.isArray(__out)&&__out!==__input']=true
   values['__out.length']=result.length
   result.forEach((v,i)=>{
     const x='__out['+i+']'
     if(k===1)values[x+'===__input['+list.indexOf(v)+']']=true
     else if(k===3){
       values[x+'.title']=v.title
       values[x+'.points']=v.points
       values['Object.keys('+x+').length']=2
       values['__input.includes('+x+')']=false
       values['__out.indexOf('+x+')']=i
     }else values[x]=v
   })
 }
 return {setup,invoke,values}
}
export async function validateLibrary(k,code){
 if(typeof code!=='string'||!code.trim()||code.length>2000||!stages[k])return false
 try{
   const {names,blocked,calls}=inspectLibrary(code)
   const required=stages[k].method.split(' + ')
   if(blocked||!required.every(m=>calls.some(c=>c.method===m)))return false
   for(const {name,fn} of names){
     if(k!==5&&fn)continue
     if(!await validateProgram(code,sets.map(list=>scenario(k,list,name))))continue
     let dependent=true
     for(const m of required){
       if(await validateProgram(code,[scenario(k,books,name,m)]))dependent=false
     }
     if(dependent)return true
   }
 }catch{}
 return false
}

export async function libraryFeedback(t,code){
 const k=stages.findIndex(s=>s.id===t.id)
 const stage=stages[k]
 const {names,defs,calls,nodes,blocked}=inspectLibrary(code)
 const methods=stage.method.split(' + ')
 const missing=methods.find(m=>!calls.some(c=>c.method===m))
 const last=names.filter(n=>k===5?n.fn:!n.fn).at(-1)
 const rows=['Ожидается · '+stage.example]
 let actual
 if(last&&!blocked){
   actual=await publicLibraryResult(code,scenario(k,books,last.name,'',true))
   if(actual)rows.unshift('Получилось у '+last.name+' · '+actual.value)
 }
 function hint(first,second,third){return {levels:[first,second,third],rows}}
 if(actual?.changed||nodes.some(n=>n.type==='AssignmentExpression'&&n.left.type==='MemberExpression'&&n.left.object.name==='books'))
   return hint('Ты работаешь с карточками, но программа пытается изменить исходные данные.','Если писать в оригинале, новая папка его не защитит.','Собери новую карточку внутри функции. Например, для новой анкеты перенеси имя и рассчитай возраст через год.')
 if(missing){
   const other=calls.find(c=>['map','filter','find','reduce'].includes(c.method))
   return hint((other?'Вижу вызов '+other.method+'. ':'Запись читается. ')+'Здесь нужен '+missing+'. '+stage.type+'.',
     'find берёт один предмет, filter собирает подходящие, map выдаёт по результату на каждый, reduce собирает итог.',
     'Представь корзину фруктов. Выбрать яблоки и получить вес каждого фрукта — разные действия. Сначала определи вид ответа.')
 }
 for(const {method,args} of calls.filter(c=>methods.includes(c.method))){
   const cb=defs.get(args[0]?.name)??args[0]
   if(cb?.body?.type==='BlockStatement'&&!nodes.some(n=>n.type==='ReturnStatement'&&n.argument&&n.start>cb.start&&n.end<cb.end))
     return hint('Метод '+method+' выбран. Внутри фигурных скобок функции нет возврата значения через return.','Как дать помощнику задание, но не попросить сообщить ответ.','В блоке явно верни результат. Например, судья должен передать «да» или «нет» после проверки возраста.')
   if(method==='reduce'&&args.length<2)return hint('Ты выбрала reduce. Не вижу начального значения после функции.','Копилке нужен начальный баланс даже в день без монет.','После функции поставь запятую и укажи старт. Если было 5 и внесли 3, первый итог равен 8.')
 }
 if(last&&actual&&!missing){
   const value=actual.value
   const array=value.startsWith('[')
   const object=value.startsWith('{')
   if(k===4&&array||k===0&&array||k!==4&&k!==0&&object){
     const received=array?'список':'одна карточка'
     return hint('Метод выбран. Сейчас у '+last.name+' получился результат другого типа — '+received+'. Ожидается '+stage.type+'.',
       'Коробка с одной игрушкой и сама игрушка — разные вещи.',
       'Проследи, что именно возвращает команда. Например, длина списка покупок — число, даже если покупка всего одна.')
   }
   if(k===2&&array&&/^\[\s*\{/.test(value))
     return hint('Получился список карточек, а нужны строки. Проверь, что функция отдаёт для одной книги.',
       'На ценнике достаточно одного числа, целая анкета товара там не нужна.',
       'Вспомни доступ к свойству через точку. Например, у игрушки можно прочитать только цвет.')
   if(k===1||k===0||k===5&&value!=='undefined'){
     if(value!==JSON.stringify(stage.expected))return hint('Вызов есть. Проверь условие по одной карточке за раз. '+stage.steps[k===5?1:0],
       'Представь вход по билету. Пропускаем только тех, кто проходит проверку.',
       'Сравни две соседние границы. Например, «до 5» исключает 5, а «не больше 5» включает. Для поиска по имени сравни каждую букву.')
   }
 }
 if(!last||k===5&&actual?.value==='undefined'||calls.some(c=>c.method===stage.method)&&nodes.some(n=>n.type==='ExpressionStatement'&&n.expression.type==='CallExpression'&&n.expression.callee.property?.name===stage.method))
   return hint('Вызов есть. Проверь, куда попал его результат. '+stage.start,'Как написать письмо и забыть его отправить.','Вспомни разницу между сохранением в переменной и возвратом из функции. Например, цена заказа нужна снаружи кассы.')
 return hint('Метод найден. Проверь, что ответ зависит от него при разных исходных данных. '+stage.steps[0]+' Ожидается '+stage.type+'.',
   k===4?'Накопитель переходит на следующий шаг как остаток на счёте.':k===2||k===3?'На каждое место в ряду нужен один новый билет.':'Условие работает как пропуск. Проверяй и тех, кто ровно на границе.',
   k===4?'Проверь пустую копилку и один взнос. Для 0 и 3 итог равен 3.':'Выпиши ответы по одному. Например, в ряду [2, 4, 4] правило «от четырёх» пропускает оба последних числа. Сверь тип и порядок.')
}
