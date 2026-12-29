import test from 'node:test'
import assert from 'node:assert/strict'
import {quests} from './quests.js'
import {unlockedLessons,academySites,landmarks,nextLesson,academyBearing,bearing} from './navigation.js'

test('all lessons have a destination, including retries and chapter end',()=>{
 const done=[]
 for(const quest of quests){
  assert.equal(nextLesson(quests,done,()=>false),quest.id)
  assert.ok(landmarks[quest.id] && academySites[quest.id])
  done.push(quest.id)
 }
 assert.equal(nextLesson(quests,done,()=>false),undefined)
 assert.equal(nextLesson(quests,done,id=>id==='robot'),'robot')
})
test('compass agrees with movement keys for all eight headings',()=>{
 const keys=['W','W + D','D','S + D','S','S + A','A','W + A']
 for(let n=0;n<8;n++)assert.equal(bearing(Math.sin(n*Math.PI/4),Math.cos(n*Math.PI/4),false).keys,keys[n])
})
test('Godot coordinates rotate with the camera and require landing near the portal',()=>{
 const pos={x:3,z:14,grounded:true}
 for(const [yaw,key] of [[0,'W'],[Math.PI/2,'D'],[-Math.PI/2,'A'],[Math.PI,'S']])
   assert.equal(academyBearing('portal',pos,yaw).keys,key)
 assert.equal(academyBearing('portal',pos,0).arrived,false)
 pos.z=2
 assert.equal(academyBearing('portal',pos,0).arrived,true)
 pos.grounded=false
 assert.equal(academyBearing('portal',pos,0).arrived,false)
})

test('only the next lesson and its predecessors are available, even after a gap',()=>{
 const ids=quests.map(q=>q.id)
 assert.deepEqual(unlockedLessons(quests,[]).map(q=>q.id),['portal'])
 for(let n=0;n<=ids.length;n++){
  const done=ids.slice(0,n)
  assert.deepEqual(unlockedLessons(quests,done),quests.slice(0,n+1))
  assert.deepEqual(unlockedLessons(quests,ids.filter(id=>id!==ids[n])),quests.slice(0,n+1))
 }
})
