import {CHALLENGE_KEY,CHALLENGE_XP,knowledgeTopics,challengeStages} from './academyChallenge.js'

export const challengeProgressKey=CHALLENGE_KEY

function safeParse(storage,key,fallback){try{const value=JSON.parse(storage.getItem(key));return value??fallback}catch{return fallback}}

export function blankChallenge(){
 return {version:1,page:'intro',index:0,drafts:Object.create(null),success:Object.create(null),completed:Object.create(null),attempts:Object.create(null),hint:Object.create(null),knowledge:Object.create(null),xpAwarded:false,awardedXp:0,updated:null}
}

export function loadChallenge(storage){
 const fallback=blankChallenge()
 const saved=safeParse(storage,CHALLENGE_KEY,fallback)
 if(!saved||saved.version!==1||typeof saved!== 'object')return fallback
 const result=blankChallenge()
 for(const key of ['drafts','success','completed','attempts','hint','knowledge']){
  if(saved[key]&&typeof saved[key]==='object'&&!Array.isArray(saved[key]))Object.assign(result[key],saved[key])
 }
 result.page=['intro','theory','practice','map','complete'].includes(saved.page)?saved.page:'intro'
 result.index=Number.isInteger(saved.index)&&saved.index>=0&&saved.index<challengeStages.length?saved.index:0
 result.xpAwarded=saved.xpAwarded===true
 result.awardedXp=result.xpAwarded?CHALLENGE_XP:0
 result.updated=typeof saved.updated==='string'?saved.updated:null
 return result
}

export function saveChallenge(storage,state){
 state.updated=new Date().toISOString()
 try{storage.setItem(CHALLENGE_KEY,JSON.stringify(state));return true}catch{return false}
}

export function setChallengeDraft(state,id,text){state.drafts[id]=typeof text==='string'?text:'';return state}
export function recordAttempt(state,id,ok,usedHint=false){
 state.attempts[id]=Number.isSafeInteger(state.attempts[id])?state.attempts[id]+1:1
 if(ok){
  state.success[id]=state.drafts[id]
  state.completed[id]=true
  state.knowledge[id]=usedHint?'with-pixel':'independent'
 }
 return state
}
export function setChallengeHint(state,id,level){state.hint[id]=Math.max(0,Math.min(3,Number(level)||0));if(state.completed[id])state.knowledge[id]='with-pixel'}

export function challengeTotals(state){
 const completed=challengeStages.filter(s=>state.completed[s.id]).length
 const withPixel=challengeStages.filter(s=>state.knowledge[s.id]==='with-pixel').length
 const independent=completed-withPixel
 return {completed,total:challengeStages.length,withPixel,independent,xp:state.xpAwarded?CHALLENGE_XP:0}
}

export function awardChallengeXp(state){
 if(state.xpAwarded)return state
 state.xpAwarded=true;state.awardedXp=CHALLENGE_XP
 return state
}

export function resetChallengeTask(state,id){
 state.drafts[id]='';delete state.success[id];state.completed[id]=false;state.attempts[id]=0;state.hint[id]=0;delete state.knowledge[id]
 state.xpAwarded=false;state.awardedXp=0
 return state
}

export function resetChallenge(state){
 const blank=blankChallenge();Object.assign(state,blank)
 return state
}
