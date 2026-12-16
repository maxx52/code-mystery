import test from 'node:test'
import assert from 'node:assert/strict'
import { checkTower, stages, quiz, movie, towerId } from './tower.js'
import { quests } from './quests.js'

test('tower is always available as lesson ten',()=>{
  assert.equal(quests.length,10)
  assert.equal(quests.at(-1).id,towerId)
  assert.equal(quests.at(-1).xp,200)
  assert.equal(new Set(quests.map(q=>q.id)).size,10)
  assert.equal(quiz.length,5)
  assert.equal(movie.length,8)
  assert.ok(stages.every(stage=>stage.length===6))
})
const pair = 'function coil(x){return x+x} function lens(t){return 5+t} '
const valid=[
  'function заряд(ток){ /* старт */ const запас=3; return запас+ток }',
  'function difference(a,b){ return a+(-b) }',
  'function square(side){let area=side**2;return area}',
  'let мощность; const take=collect; мощность=take(energy)',
  'function go(v){if(v<10){return "ждём"}else return \'пуск\'}',
  pair+'function heart(a,b){const p=lens(b);return p+coil(a)}'
]
const invalid=[
  ['function x(n){return 3}', 'function x(n){if(false)return n+3;return 3}'],
  ['function x(a,b){return b-a}', 'function x(a){return a}', 'function x(a,b){return a}'],
  ['function x(n){console.log(n*n)}','function x(n){return String(n*n)}'],
  ['collect(energy)','const n=energy+8','if(false) collect(energy);const n=8'],
  ['function x(n){if(n>10)return "пуск";else return "ждём"}','function x(n){if(false){}else{}return n<10?"ждём":"пуск"}'],
  [pair+'function heart(a,b){coil(a);lens(b);return a*2+b+5}',pair+'function heart(a,b){return coil(b)+lens(a)}']
]
valid.forEach((code,i)=>test('tower mechanism '+(i+1)+' checks behaviour and alternatives',async()=>{
  assert.equal(await checkTower(i,code),'')
  for(const sample of invalid[i]) assert.ok(await checkTower(i,sample))
}))
test('tower rejects unbounded execution and browser capabilities',async()=>{
  for(const body of ['while(true){}','return f(x)','document.body','fetch("x")','globalThis','window','this'])
    assert.ok(await checkTower(0,'function f(x){'+body+';return x+3}'))
  assert.equal(await checkTower(0,valid[0]),'')
})

test('equivalent expressions work and fake helper inputs fail',async()=>{
  assert.equal(await checkTower(0,'const plus = input => input + 3'),'')
  assert.equal(await checkTower(5,'const coil = a=>2*a, lens=b=>b+5, heart=(x,y)=>lens(y)+coil(x)'),'')
  assert.ok(await checkTower(5,pair+'function heart(a,b){return coil(0)+lens(0)+2*a+b}'))
})
