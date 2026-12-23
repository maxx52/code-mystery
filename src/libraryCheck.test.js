import test from 'node:test'
import assert from 'node:assert/strict'
import {validateLibrary,libraryFeedback} from './libraryCheck.js'
import {stages} from './magicLibrary.js'
const valid=[
 'let answer = books.find(function(card){return "Луна" === card["title"]})',
 'function enough(x){return x.points>7} const shelf=books.filter(enough)',
 'let catalog=books["map"](({title})=>title)',
 'const a=books.map(x=>({...x,points:2+x.points}))',
 'const value = books.reduce(function(sum,{points}){return sum+points}, 0)',
 'function pick(items){const a=items.filter(x=>8>x.points);return a.map(item=>item.title)}'
]
const invalid=[
 ['const a=books[1]', 'books.find(b=>b.title==="Луна"); const y=books[1]; const z=4','let a=books.find(x=>x.points===8)','const a=books.filter(x=>true)'],
 ['let a=books.filter(x=>x.points>8)','let x=books.filter(x=>x.points>=8).reverse()','let x=books.filter(()=>false)'],
 ['let a=books.map(x=>{x.title})','const x=books.map(x=>x)','if(false)books.map(x=>x);const a=books.slice().mapx()'],
 ['let a=books.map(x=>{x.points+=2;return x})','let a=books.map(x=>({points:x.points+2}))'],
 ['let a=books.reduce((x,y)=>x+y.points)','let a=books.reduce((x,y)=>x+y.points,1)','books.reduce((s,x)=>s+x.points,0);let r=0;for(const b of books)r+=b.points'],
 ['function f(a){return a.filter(b=>b.points<=8).map(x=>x.title)}','function f(a){a.filter(x=>true);return a.map(x=>x.title)}','function f(a){return ["Ветер","Луна"]}']
]
for(const [k,code] of valid.entries())test('library seal '+stages[k].id,async()=>{
 assert.ok(await validateLibrary(k,code))
 for(const wrong of invalid[k])assert.equal(await validateLibrary(k,wrong),false,wrong)
})
test('library diagnostic observations stay public',async()=>{
 for(const [k,code,pattern] of [[0,'let x=books.filter(b=>true)',/find/],[2,invalid[2][0],/return/],[4,invalid[4][0],/начального/],[3,invalid[3][0],/исходные/]]){
   const info=await libraryFeedback(stages[k],code)
   assert.match(info.levels[0],pattern)
   assert.equal(info.levels.length,3)
   assert.ok(!JSON.stringify(info).includes('Тень'))
 }
})
