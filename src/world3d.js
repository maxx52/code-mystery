import { Engine, Scene, ArcRotateCamera, Vector3, Color3, Color4, HemisphericLight, DirectionalLight, ShadowGenerator, MeshBuilder, StandardMaterial, TransformNode, GlowLayer } from '@babylonjs/core';
export function createWorld(canvas, {onNearby,onInteract,isPaused,isDone,onEffect}){
 const engine=new Engine(canvas,true,{stencil:true},true), scene=new Scene(engine);
 scene.clearColor=new Color4(.55,.69,.94,1);scene.fogMode=Scene.FOGMODE_EXP2;scene.fogDensity=.012;scene.fogColor=new Color3(.55,.69,.94);
 const camera=new ArcRotateCamera('camera',-Math.PI/2,1.05,12,new Vector3(0,1,0),scene);
 camera.lowerRadiusLimit=5;camera.upperRadiusLimit=19;camera.lowerBetaLimit=.35;camera.upperBetaLimit=1.48;camera.attachControl(canvas,true);camera.inputs.removeByType('ArcRotateCameraKeyboardMoveInput');camera.panningSensibility=0;
 const ambient=new HemisphericLight('sky',new Vector3(0,1,0),scene);ambient.intensity=.65;
 const sun=new DirectionalLight('sun',new Vector3(-.6,-1,.4),scene);sun.position=new Vector3(20,35,-20);sun.intensity=.85;
 const shadows=new ShadowGenerator(1024,sun);shadows.useBlurExponentialShadowMap=true;shadows.blurKernel=12;
 const glow=new GlowLayer('magic',scene,{blurKernelSize:32});glow.intensity=.28;
 function mat(n,hex,em=0){const m=new StandardMaterial(n,scene);m.diffuseColor=Color3.FromHexString(hex);m.specularColor=new Color3(.12,.12,.12);if(em)m.emissiveColor=m.diffuseColor.scale(em);return m}
 const grass=mat('grass','#63b89b'),stone=mat('stone','#e6c6a9'),roof=mat('roof','#7051b8'),gold=mat('gold','#ffc56b'),wood=mat('wood','#805b70'),leaf=mat('leaf','#429d86'),pink=mat('pink','#dc83cb'),magic=mat('magic','#a26cff',.9),cyan=mat('cyan','#53dfff',.8),path=mat('path','#e6d4bb'),cloth=mat('cloth','#6546b7'),skin=mat('skin','#ffcfac'),hair=mat('hair','#503052');
 const obstacles=[];
 function mesh(kind,n,opts,m,x,y,z,parent=null){const a=MeshBuilder[kind](n,opts,scene);a.material=m;a.position.set(x,y,z);if(parent)a.parent=parent;a.receiveShadows=true;return a}
 const box=(n,w,h,d,m,x,y,z,p)=>mesh('CreateBox',n,{width:w,height:h,depth:d},m,x,y,z,p);
 const ball=(n,d,m,x,y,z,p)=>mesh('CreateSphere',n,{diameter:d,segments:12},m,x,y,z,p);
 const cyl=(n,h,top,bottom,m,x,y,z,p)=>mesh('CreateCylinder',n,{height:h,diameterTop:top,diameterBottom:bottom,tessellation:12},m,x,y,z,p);
 function block(x,z,r){obstacles.push({x,z,r})}
 box('island',70,.8,70,grass,0,-.45,0);
 box('avenue',5,.06,58,path,0,.01,0);box('crossroad',58,.06,4,path,0,.02,0);
 for(let i=0;i<4;i++){const x=i%2?10:-10,z=i<2?13:-13;const tower=cyl('tower',7,3.8,4.2,stone,x,3.5,z);shadows.addShadowCaster(tower);cyl('spire',4,0,5,roof,x,9,z);ball('finial',.45,gold,x,11.1,z);block(x,z,2.4);for(let k=0;k<4;k++){const a=k*Math.PI/2;box('window',.7,1.5,.15,cyan,x+Math.sin(a)*1.95,4.6,z+Math.cos(a)*1.95).rotation.y=a}}
 box('academy',13,6,6,stone,0,3,22);block(0,22,7);const top=box('academy roof',14,1.2,7,roof,0,6.6,22);shadows.addShadowCaster(top);
 for(let i=-5;i<=5;i+=2)box('window',.9,1.7,.1,cyan,i,4,18.95);
 let seed=73;function rand(){seed=(seed*1664525+1013904223)>>>0;return seed/4294967296}
 for(let i=0;i<85;i++){const x=rand()*62-31,z=rand()*62-31;if(Math.abs(x)<4||Math.abs(z)<4||Math.hypot(x,z)<9||obstacles.some(o=>Math.hypot(x-o.x,z-o.z)<o.r+2))continue;const h=2+rand()*2;const trunk=cyl('trunk',h,.38,.55,wood,x,h/2,z);const crown=ball('crown',2.5+rand()*1.7,i%3?leaf:pink,x,h+.8,z);crown.scaling.y=1.25;shadows.addShadowCaster(trunk);shadows.addShadowCaster(crown);block(x,z,.65)}
 for(let i=0;i<100;i++){const x=rand()*60-30,z=rand()*60-30;if(Math.abs(x)<3||Math.abs(z)<3)continue;ball('flower',.18,i%2?pink:gold,x,.12,z)}
 const avatar=new TransformNode('hero',scene);avatar.position.set(0,0,-6);
 const body=cyl('robe',1.05,.48,.86,cloth,0,.9,0,avatar);const head=ball('head',.65,skin,0,1.7,0,avatar);ball('hair',.69,hair,0,1.83,-.06,avatar);cyl('hat brim',.12,1.05,1.05,roof,0,2.03,0,avatar);cyl('hat',.75,0,.76,roof,0,2.44,0,avatar);
 const legs=[box('boot',.25,.48,.34,wood,-.22,.28,0,avatar),box('boot',.25,.48,.34,wood,.22,.28,0,avatar)];const arms=[ball('arm',.28,cloth,-.39,1.05,0,avatar),ball('arm',.28,cloth,.39,1.05,0,avatar)];shadows.addShadowCaster(body);shadows.addShadowCaster(head);
 const dragon=new TransformNode('Pixel',scene);dragon.position.set(1.7,1.8,-7);
 const scales=mat('dragon scales','#45bca7'),belly=mat('dragon belly','#f4c778'),wingMat=mat('dragon wings','#9264c9'),eye=mat('dragon eyes','#201b39');
 const torso=ball('Pixel body',.8,scales,0,0,0,dragon);torso.scaling.z=1.4;
 ball('Pixel head',.68,scales,0,.32,.49,dragon);ball('snout',.39,belly,0,.18,.77,dragon);
 for(const side of [-1,1]){ball('eye',.13,eye,side*.23,.43,.72,dragon);const horn=cyl('horn',.25,0,.15,belly,side*.2,.75,.35,dragon);horn.rotation.z=-side*.25;}
 const wings=[-1,1].map(side=>{const pivot=new TransformNode('wing pivot',scene);pivot.parent=dragon;pivot.position.set(side*.28,.12,-.1);const w=ball('wing',.8,wingMat,side*.38,0,0,pivot);w.scaling.set(1.3,.12,.65);return pivot});
 for(let i=0;i<5;i++)ball('tail',.32-i*.045,scales,0,-.08+i*.045,-.48-i*.18,dragon);
 const sites=[{id:'portal',x:0,z:9},{id:'library',x:-8,z:0},{id:'robot',x:8,z:0},{id:'forest',x:0,z:-17}];
 for(const s of sites){cyl('pedestal',.35,2.8,3.2,stone,s.x,.18,s.z);const ring=mesh('CreateTorus','rune',{diameter:2.7,thickness:.12,tessellation:48},magic,s.x,.4,s.z);s.ring=ring;
 if(s.id==='portal'){s.art=mesh('CreateTorus','portal',{diameter:3.1,thickness:.32,tessellation:48},magic,s.x,2,s.z);s.art.rotation.x=Math.PI/2}
 else if(s.id==='robot'){s.art=box('robot',1,1.1,.8,cyan,s.x,1.4,s.z);ball('robot head',.75,stone,s.x,2.25,s.z)}
 else if(s.id==='library'){s.art=box('book',1.2,.22,.85,roof,s.x,1.5,s.z);box('pages',1.1,.15,.78,stone,s.x,1.65,s.z)}
 else{s.art=mesh('CreatePolyhedron','crystal',{type:1,size:.95},cyan,s.x,1.7,s.z)}
 }
 const dormant=mat('dormant','#514a70'), awakened=mat('awakened','#ffd76b',.65);
 for(const s of sites){
 s.progress=0;s.activated=false;
 s.sparks=Array.from({length:12},(_,i)=>{const p=ball('magic spark',.12,awakened,s.x,1,s.z);p.setEnabled(false);return p});
 if(s.id==='portal'){s.art.material=dormant;s.disc=cyl('portal surface',.06,2.7,2.7,magic,s.x,2,s.z);s.disc.rotation.x=Math.PI/2;s.disc.setEnabled(false)}
 if(s.id==='library'){s.light=ball('book light',.55,awakened,s.x,2.1,s.z);s.light.setEnabled(false)}
 if(s.id==='robot'){s.art.material=dormant;s.robotHead=scene.meshes.find(m=>m.name==='robot head');s.robotEyes=[-.16,.16].map(x=>ball('robot eye',.13,cyan,s.x+x,2.3,s.z+.33));s.robotEyes.forEach(e=>e.setEnabled(false))}
 if(s.id==='forest'){s.gates=[-1,1].map(side=>{const pivot=new TransformNode('gate hinge',scene);pivot.position.set(s.x+side*2,0,s.z-2);for(let i=0;i<5;i++)box('gate bar',.13,2.6,.15,wood,-side*(i*.38+.15),1.3,0,pivot);box('gate rail',2,.16,.18,gold,-side,1.9,0,pivot);return pivot});}
 }
 function updateMagic(s,dt,phase){
 const done=isDone(s.id);if(done&&!s.activated){s.activated=true;onEffect?.(s.id)}
 s.progress=Math.min(1,Math.max(0,s.progress+(done?dt:-dt)*.8));
 const p=s.progress;s.ring.material=done?cyan:magic;
 s.sparks.forEach((m,i)=>{m.setEnabled(done);const a=phase*1.6+i*Math.PI/6;m.position.set(s.x+Math.cos(a)*(1.3+.3*Math.sin(phase+i)),.8+(i%4)*.5+.25*Math.sin(phase*3+i),s.z+Math.sin(a)*1.3)});
 if(s.id==='portal'){s.art.material=done?magic:dormant;s.disc.setEnabled(done);s.disc.scaling.set(p,1,p);s.art.rotation.y=0}
 if(s.id==='library'){s.light.setEnabled(done);s.light.position.y=2.1+.2*Math.sin(phase*2);s.light.scaling.setAll(p)}
 if(s.id==='robot'){s.art.material=done?cyan:dormant;const bob=done ? .12*Math.sin(phase*4) : 0;s.art.position.y=1.4+bob;s.robotHead.position.y=2.25+bob;s.robotEyes.forEach(e=>{e.setEnabled(done);e.position.y=2.3+bob})}
 if(s.id==='forest'){s.gates.forEach((g,i)=>g.rotation.y=(i?1:-1)*p*Math.PI/2)}
 }
 const keys=new Set();let nearest=null,phase=0,jump=0,velocity=0;
 const movement=new Set(['KeyW','KeyA','KeyS','KeyD','ArrowUp','ArrowDown','ArrowLeft','ArrowRight','Space','ShiftLeft','ShiftRight']);
 function down(e){if(isPaused()||e.target?.closest?.('input,textarea,select,[contenteditable=true]')||e.ctrlKey||e.altKey||e.metaKey)return;if(movement.has(e.code)){e.preventDefault();keys.add(e.code)}if(e.code==='KeyE'&&!e.repeat){e.preventDefault();if(nearest)onInteract(nearest.id)}}
 function up(e){keys.delete(e.code)}function clear(){keys.clear()}function resize(){engine.resize()}
 window.addEventListener('keydown',down);window.addEventListener('keyup',up);window.addEventListener('blur',clear);window.addEventListener('resize',resize);
 const observer=new ResizeObserver(resize);observer.observe(canvas.parentElement);
 function step(dx,dz){const x=avatar.position.x+dx,z=avatar.position.z+dz;if(Math.abs(x)>32||Math.abs(z)>32||obstacles.some(o=>Math.hypot(x-o.x,z-o.z)<o.r+.4))return;avatar.position.x=x;avatar.position.z=z}
 engine.runRenderLoop(()=>{const dt=Math.min(engine.getDeltaTime()/1000,.05);phase+=dt;let moving=false;if(isPaused())clear();else{let x=Number(keys.has('KeyD')||keys.has('ArrowRight'))-Number(keys.has('KeyA')||keys.has('ArrowLeft')),z=Number(keys.has('KeyW')||keys.has('ArrowUp'))-Number(keys.has('KeyS')||keys.has('ArrowDown'));if(x||z){const forward=camera.target.subtract(camera.position);forward.y=0;forward.normalize();const right=new Vector3(forward.z,0,-forward.x);const dir=forward.scale(z).add(right.scale(x)).normalize();const speed=keys.has('ShiftLeft')||keys.has('ShiftRight')?8:4.5;step(dir.x*dt*speed,0);step(0,dir.z*dt*speed);avatar.rotation.y=Math.atan2(dir.x,dir.z);moving=true}if(keys.has('Space')&&jump===0){velocity=5;jump=.001}}
 if(jump>0){jump=Math.max(0,jump+velocity*dt);velocity-=13*dt}avatar.position.y=jump;legs.forEach((l,i)=>l.rotation.x=moving?Math.sin(phase*12+i*Math.PI)*.65:0);arms.forEach((l,i)=>l.position.z=moving?Math.sin(phase*12+i*Math.PI)*.13:0);
 const offset=new Vector3(1.65,0,-1.25);const target=avatar.position.add(offset);target.y=1.7+Math.sin(phase*3)*.22;dragon.position.copyFrom(Vector3.Lerp(dragon.position,target,Math.min(1,dt*3)));dragon.rotation.y=avatar.rotation.y;wings.forEach((w,i)=>w.rotation.z=Math.sin(phase*13)*.65*(i?1:-1));
 camera.target.copyFrom(Vector3.Lerp(camera.target,avatar.position.add(new Vector3(0,1.2,0)),Math.min(1,dt*9)));
 const n=sites.find(s=>Math.hypot(s.x-avatar.position.x,s.z-avatar.position.z)<3);if(n!==nearest){nearest=n;onNearby(n?.id||null)}for(const s of sites){updateMagic(s,dt,phase);if(s.id==='forest')s.art.rotation.y+=dt*.5}scene.render()});
 return {move:(x,z)=>step(x*1.1,-z*1.1),dispose(){observer.disconnect();window.removeEventListener('keydown',down);window.removeEventListener('keyup',up);window.removeEventListener('blur',clear);window.removeEventListener('resize',resize);engine.stopRenderLoop();scene.dispose();engine.dispose()}};
}
