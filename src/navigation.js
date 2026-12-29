// X/Z centres of the interaction areas in academy_redesign_world.gd.
// Use a conservative inner radius for the prompt, leaving room for jumps.
export const academySites = {
 portal:[3,1.5], library:[-30,-16], robot:[30,-16], forest:[-32,22],
 loops:[32,22], while:[0,52], arrays:[-13,25], alchemy:[16,-34],
 functions:[10,18], 'function-parameters':[0,30],
 'creature-sanctuary':[12,33], 'magic-library':[-12,36]
}
export const landmarks = {
 portal:'Портал',library:'Библиотека',robot:'Мастерская',forest:'Лесные ворота',
 loops:'Звёздный мост',while:'Поляна светлячков',arrays:'Сад кристаллов',
 alchemy:'Лаборатория',functions:'Зал заклинаний','function-parameters':'Башня механизмов',
 'creature-sanctuary':'Хранилище существ','magic-library':'Книга знаний'
}
// Keep the completed prefix and the first unfinished lesson, even after a partial reset.
export function unlockedLessons(quests,done){
 const next=quests.findIndex(q=>!done.includes(q.id))
 return next<0?quests:quests.slice(0,next+1)
}
export function nextLesson(quests,done,retry){
 return quests.find(q=>retry(q.id)||!done.includes(q.id))?.id
}
const keys=['W','W + D','D','S + D','S','S + A','A','W + A']
const words=['Вперёд','Вперёд и вправо','Вправо','Назад и вправо','Назад','Назад и влево','Влево','Вперёд и влево']
export function bearing(right,forward,arrived){
 const angle=Math.atan2(right,forward)
 const sector=(Math.round(angle*4/Math.PI)+8)%8
 return {angle,arrived,keys:keys[sector],direction:words[sector],distance:Math.ceil(Math.hypot(right,forward))}
}
export function academyBearing(id,position,yaw){
 if(!position || !academySites[id])return null
 const [x,z]=academySites[id], dx=x-position.x, dz=z-position.z
 const c=Math.cos(yaw), s=Math.sin(yaw)
 return bearing(dx*c-dz*s,-dx*s-dz*c,position.grounded && Math.hypot(dx,dz)<2.35)
}
