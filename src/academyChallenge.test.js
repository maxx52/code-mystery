import test from 'node:test'
import assert from 'node:assert/strict'
import {challengeStages,knowledgeTopics,CHALLENGE_XP} from './academyChallenge.js'
import {checkChallenge,challengeSyntax} from './academyChallengeCheck.js'
import {blankChallenge,loadChallenge,saveChallenge,setChallengeDraft,recordAttempt,setChallengeHint,challengeTotals,awardChallengeXp,resetChallengeTask,resetChallenge} from './academyChallengeState.js'

const stage=id=>challengeStages.find(s=>s.id===id)

test('challenge has 12 known topics and no chapter 2 lessons',()=>{
 assert.equal(challengeStages.length,12)
 assert.equal(knowledgeTopics.length,12)
 assert.equal(new Set(challengeStages.map(s=>s.topic)).size,12)
 assert.equal(CHALLENGE_XP,300)
 assert.ok(knowledgeTopics.every(t=>t.lesson))
})

test('syntax rejects empty and unbalanced code',()=>{
 assert.equal(challengeSyntax('').ok,false)
 assert.equal(challengeSyntax('const x =').ok,false)
 assert.equal(challengeSyntax('let x = 3').ok,true)
})

test('variable, arithmetic, string and loop alternatives pass',async()=>{
 assert.equal((await checkChallenge(stage('awakening'),'let energy = 12')).ok,true)
 assert.equal((await checkChallenge(stage('awakening'),'const energy = "12"')).ok,false)
 assert.equal((await checkChallenge(stage('calculation'),'const total = bonus + steps')).ok,true)
 assert.equal((await checkChallenge(stage('calculation'),'const total = 9')).ok,false)
 assert.equal((await checkChallenge(stage('message'),"let spell = 'свет';")).ok,true)
 assert.equal((await checkChallenge(stage('bridge'),'for(let i=0;i<4;i++){lightLamp()}')).ok,true)
 assert.equal((await checkChallenge(stage('bridge'),'for(let i=0;i<3;i++){lightLamp()}')).ok,false)
})

test('condition, object, function and array alternatives pass or fail realistically',async()=>{
 assert.equal((await checkChallenge(stage('gate'),'if(hasKey){openGate()}')).ok,true)
 assert.equal((await checkChallenge(stage('gate'),'openGate()')).ok,false)
 assert.equal((await checkChallenge(stage('potion'),'potion.power += 2')).ok,true)
 assert.equal((await checkChallenge(stage('potion'),'potion.power = 5')).ok,false)
 assert.equal((await checkChallenge(stage('spell'),'function flash(){spark()} flash()')).ok,true)
 assert.equal((await checkChallenge(stage('spell'),'spark()')).ok,false)
 assert.equal((await checkChallenge(stage('crystals'),'const first = crystals[0]')).ok,true)
 assert.equal((await checkChallenge(stage('crystals'),'const first = crystals[1]')).ok,false)
})

test('parameter and sanctuary reject hardcoded-only solutions',async()=>{
 assert.equal((await checkChallenge(stage('tower'),'function double(n){return n*2}')).ok,true)
 assert.equal((await checkChallenge(stage('tower'),'function double(n){return 8}')).ok,false)
 assert.equal((await checkChallenge(stage('sanctuary'),'pets[0].energy += 3')).ok,true)
 assert.equal((await checkChallenge(stage('sanctuary'),'pets[0].energy = 7; pets[1].energy = 7')).ok,false)
})

test('challenge drafts and success persist, reload and reset',()=>{
 const values=new Map()
 const storage={getItem:k=>values.get(k)??null,setItem:(k,v)=>values.set(k,v),removeItem:k=>values.delete(k)}
 const state=blankChallenge()
 setChallengeDraft(state,'awakening','let energy = 12')
 recordAttempt(state,'awakening',true,true)
 setChallengeHint(state,'awakening',2)
 assert.equal(state.completed.awakening,true)
 assert.equal(state.knowledge.awakening,'with-pixel')
 assert.equal(saveChallenge(storage,state),true)
 const restored=loadChallenge(storage)
 assert.equal(restored.drafts.awakening,'let energy = 12')
 assert.equal(restored.success.awakening,'let energy = 12')
 assert.equal(restored.hint.awakening,2)
 resetChallengeTask(restored,'awakening')
 assert.equal(restored.completed.awakening,false)
 assert.equal(restored.drafts.awakening,'')
 resetChallenge(restored)
 assert.equal(restored.index,0)
 assert.equal(restored.page,'intro')
})

test('XP is awarded once and lesson progress remains isolated',()=>{
 const state=blankChallenge()
 challengeStages.forEach(s=>{state.completed[s.id]=true})
 assert.equal(challengeTotals(state).completed,12)
 awardChallengeXp(state)
 assert.equal(state.awardedXp,300)
 awardChallengeXp(state)
 assert.equal(state.awardedXp,300)
 assert.equal(state.drafts.portal,undefined)
})

test('hints contain guidance, but no exact answer block',()=>{
 for(const stage of challengeStages){
  assert.equal(stage.hints.length,3)
  assert.ok(stage.hints[0].length>5)
  assert.ok(stage.hints.every(h=>!h.includes('готовый ответ')&&!/(?:const\s+\w+\s*=|for\s*\(|function\s+\w+\s*\{|\.power\s*=|\[0\]\.[a-z]+\s*=)/.test(h)))
 }
})
