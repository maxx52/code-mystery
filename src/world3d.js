import {bearing} from './navigation.js'
import {SceneLoader} from '@babylonjs/core'
import {decorateCourtyard} from './courtyardArt.js';
import {loadModel} from './models.js';
import { Engine, Scene, ArcRotateCamera, Vector3, Color3, Color4, HemisphericLight, DirectionalLight, ShadowGenerator, MeshBuilder, StandardMaterial, TransformNode, GlowLayer, DynamicTexture, PointLight, Vector4, DefaultRenderingPipeline } from '@babylonjs/core';
import { crystalColors } from "./arrayPractice.js";
import { runicColors } from "./runicHall.js";
export function createWorld(canvas, {getGoal=()=>null,onBearing=()=>{},onNearby,onInteract,isPaused,isDone,onEffect,getCrystalCount=()=>0,getLibraryCount=()=>0,getTowerCount=()=>0,getRuneCount=()=>0}){
 const engine=new Engine(canvas,true,{stencil:true},true), scene=new Scene(engine);
 scene.clearColor=new Color4(.65,.79,.92,1);scene.fogMode=Scene.FOGMODE_EXP2;scene.fogDensity=.009;scene.fogColor=new Color3(.65,.79,.92);
 const camera=new ArcRotateCamera('camera',-Math.PI/2,1.32,12,new Vector3(0,2.1,0),scene);
 camera.lowerRadiusLimit=5;camera.upperRadiusLimit=19;camera.lowerBetaLimit=.35;camera.upperBetaLimit=1.48;camera.attachControl(canvas,true);camera.inputs.removeByType('ArcRotateCameraKeyboardMoveInput');camera.panningSensibility=0;
 const ambient=new HemisphericLight('sky',new Vector3(0,1,0),scene);ambient.intensity=.85;ambient.groundColor=new Color3(.22,.18,.35);
 const sun=new DirectionalLight('sun',new Vector3(-.6,-1,.4),scene);sun.position=new Vector3(20,35,-20);sun.intensity=1.2;sun.diffuse=new Color3(1,.83,.68);
 const shadows=new ShadowGenerator(2048,sun);shadows.useBlurExponentialShadowMap=true;shadows.blurKernel=12;
 const glow=new GlowLayer('magic',scene,{blurKernelSize:32});glow.intensity=.18;
 const pipeline=new DefaultRenderingPipeline('cinematic',true,scene,[camera]);pipeline.fxaaEnabled=true;pipeline.samples=2;scene.imageProcessingConfiguration.contrast=1.12;scene.imageProcessingConfiguration.exposure=1.05;
 function mat(n,hex,em=0){const m=new StandardMaterial(n,scene);m.diffuseColor=Color3.FromHexString(hex);m.specularColor=new Color3(.12,.12,.12);if(em)m.emissiveColor=m.diffuseColor.scale(em);return m}
 const grass=mat('grass','#467b59'),stone=mat('stone','#e6c6a9'),roof=mat('roof','#7051b8'),gold=mat('gold','#ffc56b'),wood=mat('wood','#805b70'),leaf=mat('leaf','#429d86'),pink=mat('pink','#dc83cb'),magic=mat('magic','#a26cff',.9),cyan=mat('cyan','#53dfff',.8),path=mat('path','#e6d4bb'),cloth=mat('cloth','#6546b7'),skin=mat('skin','#ffcfac'),hair=mat('hair','#503052');
 // Local, deterministic painted textures; no external asset requests.
 function texture(material,name,paint,repeat){const t=new DynamicTexture(name,{width:512,height:512},scene,true);paint(t.getContext());t.update();t.uScale=repeat;t.vScale=repeat;t.wrapU=1;t.wrapV=1;material.diffuseTexture=t;material.diffuseColor=Color3.White()}
 let ts=19;const tr=()=>{ts=(Math.imul(ts,1664525)+1013904223)>>>0;return ts/4294967296};
 texture(grass,'meadow',c=>{c.fillStyle='#456b48';c.fillRect(0,0,512,512);for(let i=0;i<11000;i++){c.fillStyle=['#527b4e','#365b40','#65834d','#82935b'][i%4];c.fillRect(tr()*512,tr()*512,1+tr()*4,2+tr()*7)}},12);
 texture(path,'cobblestones',c=>{c.fillStyle='#51465a';c.fillRect(0,0,512,512);for(let y=0;y<8;y++)for(let x=-1;x<9;x++){const a=x*64+(y%2)*32,b=y*64;c.fillStyle=['#9c8b91','#b5a19b','#847c91','#c1aa99'][Math.floor(tr()*4)];c.beginPath();c.roundRect(a+2,b+2,60,60,9);c.fill();c.strokeStyle='#ffffff22';c.stroke()}},5);
 texture(stone,'masonry',c=>{c.fillStyle='#625365';c.fillRect(0,0,512,512);for(let y=0;y<8;y++)for(let x=-1;x<5;x++){c.fillStyle=['#b6a5a4','#c9b5a7','#a597a8'][Math.floor(tr()*3)];c.fillRect(x*128+(y%2)*64+2,y*64+2,124,60)}},2);
 const obstacles=[];
 function mesh(kind,n,opts,m,x,y,z,parent=null){const a=MeshBuilder[kind](n,opts,scene);a.material=m;a.position.set(x,y,z);if(parent)a.parent=parent;a.receiveShadows=true;return a}
 const box=(n,w,h,d,m,x,y,z,p)=>mesh('CreateBox',n,{width:w,height:h,depth:d},m,x,y,z,p);
 const ball=(n,d,m,x,y,z,p)=>mesh('CreateSphere',n,{diameter:d,segments:12},m,x,y,z,p);
 const cyl=(n,h,top,bottom,m,x,y,z,p)=>mesh('CreateCylinder',n,{height:h,diameterTop:top,diameterBottom:bottom,tessellation:12},m,x,y,z,p);
 function block(x,z,r){obstacles.push({x,z,r})}
 mesh('CreateGround','island',{width:70,height:70},grass,0,-.05,0);
 const road=(n,w,h,x,z)=>{const m=mat(n+' material','#ffffff');texture(m,n+' paving',c=>{c.fillStyle='#64584d';c.fillRect(0,0,512,512);for(let y=0;y<8;y++)for(let x=-1;x<9;x++){c.fillStyle=['#b8a58d','#cbb79c','#a89783'][(x+y+9)%3];c.beginPath();c.roundRect(x*64+(y%2)*32+2,y*64+2,60,60,6);c.fill()}},1);m.diffuseTexture.uScale=w/4;m.diffuseTexture.vScale=h/4;const roadMesh=mesh('CreateGround',n,{width:w,height:h},m,x,.035,z);return roadMesh};
 road('avenue north',5,27,0,15.5);road('avenue south',5,27,0,-15.5);road('crossroad',58,4,0,0);
 for(let i=0;i<4;i++){const x=i%2?10:-10,z=i<2?13:-13;const tower=cyl('tower',7,3.8,4.2,stone,x,3.5,z);shadows.addShadowCaster(tower);cyl('spire',4,0,5,roof,x,9,z);ball('finial',.45,gold,x,11.1,z);block(x,z,2.4);for(let k=0;k<4;k++){const a=k*Math.PI/2;box('window',.7,1.5,.15,gold,x+Math.sin(a)*1.95,4.6,z+Math.cos(a)*1.95).rotation.y=a}}
 box('academy',13,6,6,stone,0,3,22);block(0,22,7);const top=mesh('CreateCylinder','academy roof',{diameterTop:0,diameterBottom:1,height:3,tessellation:4},roof,0,7.5,22);top.rotation.y=Math.PI/4;top.scaling.set(20,1,10);shadows.addShadowCaster(top);
 for(let i=-5;i<=5;i+=2)box('window',.9,1.7,.1,gold,i,4,18.95);
 const trim=mat('carved trim','#bda2a0'),dark=mat('dark oak','#44354e'),warm=mat('lantern glass','#ffbd65',.65),silver=mat('silver','#b8c5db');
 // Academy facade: columns, pointed entrance, stained glass and roof detailing.
 for(let x=-6;x<=6;x+=3){box('buttress',.65,5.8,.85,trim,x,2.9,18.55);box('capital',.95,.28,1.1,gold,x,5.8,18.45)}
 box('door',2.4,3.2,.22,dark,0,1.6,18.45);const arch=mesh('CreateTorus','entrance arch',{diameter:2.6,thickness:.24,tessellation:32},trim,0,3.1,18.35);arch.rotation.x=Math.PI/2;
 for(let i=0;i<4;i++)box('entrance step',3.6-i*.25,.16,1.4-i*.2,trim,0,.08+i*.15,17.8+i*.18);
 for(let x=-6;x<=6;x+=1.2)box('roof crenellation',.65,.7,.7,trim,x,7.45,18.8);
 for(const x of [-10,10])for(const z of [-13,13]){for(let k=0;k<12;k++){const a=k*Math.PI/6;box('tower corbel',.35,.45,.5,trim,x+Math.sin(a)*1.95,6.6,z+Math.cos(a)*1.95).rotation.y=a}cyl('tower belt',.22,4.35,4.35,trim,x,2.1,z);cyl('tower cornice',.28,4.45,4.45,trim,x,6.9,z)}
 for(const z of [-24,-12,0,12])for(const x of [-3.1,3.1]){cyl('lamp post',2.3,.13,.23,dark,x,1.15,z);box('lantern',.36,.48,.36,warm,x,2.48,z);cyl('lantern roof',.25,0,.62,dark,x,2.85,z);if(z===-12||z===12){const l=new PointLight('lantern light',new Vector3(x,2.5,z),scene);l.diffuse=new Color3(1,.63,.3);l.intensity=.45;l.range=5}}
 // Distant silhouettes frame the playable courtyard.
 for(let i=0;i<14;i++){const a=i*Math.PI/7;const hill=ball('distant hill',16,leaf,Math.cos(a)*43,-3,Math.sin(a)*43);hill.scaling.set(1,1.5,1)}
 let seed=73;function rand(){seed=(seed*1664525+1013904223)>>>0;return seed/4294967296}
 for(let i=0;i<85;i++){const x=rand()*62-31,z=rand()*62-31;if(Math.abs(x)<4||Math.abs(z)<4||(x>-13&&x<1&&Math.abs(z-9)<4)||Math.hypot(x,z)<9||obstacles.some(o=>Math.hypot(x-o.x,z-o.z)<o.r+2))continue;const h=2+rand()*2;const trunk=cyl('trunk',h,.38,.55,wood,x,h/2,z);const crown=ball('crown',2.5+rand()*1.7,i%3?leaf:pink,x,h+.8,z);crown.scaling.y=1.25;for(let j=0;j<3;j++){const a=j*2.094;const b=ball('foliage cluster',1.8,i%3?leaf:pink,x+Math.cos(a)*.95,h+.45,z+Math.sin(a)*.95);b.scaling.y=1.2}shadows.addShadowCaster(trunk);shadows.addShadowCaster(crown);block(x,z,.65)}
 for(let i=0;i<100;i++){const x=rand()*60-30,z=rand()*60-30;if(Math.abs(x)<3||Math.abs(z)<3)continue;ball('flower',.18,i%2?pink:gold,x,.12,z)}
 for(let i=0;i<45;i++){const x=rand()*58-29,z=rand()*58-29;if(Math.abs(x)<4||Math.abs(z)<4||obstacles.some(o=>Math.hypot(x-o.x,z-o.z)<o.r+1))continue;for(let j=0;j<3;j++){const a=j*2.1;const stem=cyl('flower stem',.35,.035,.045,leaf,x+Math.cos(a)*.25,.18,z+Math.sin(a)*.25);ball('blossom',.23,i%2?pink:gold,stem.position.x,.39,stem.position.z)}}
 const avatar=new TransformNode('hero',scene);avatar.position.set(0,0,-6);
 const body=cyl('robe',1.05,.48,.86,cloth,0,.9,0,avatar);const head=ball('head',.65,skin,0,1.7,0,avatar);ball('hair',.69,hair,0,1.83,-.06,avatar);cyl('hat brim',.12,1.05,1.05,roof,0,2.03,0,avatar);cyl('hat',.75,0,.76,roof,0,2.44,0,avatar);
 const cape=box('embroidered cape',.72,.92,.09,roof,0,.92,-.32,avatar);cape.rotation.x=-.14;box('belt',.65,.12,.48,gold,0,.85,0,avatar);ball('brooch',.15,gold,0,1.25,.28,avatar);for(const x of [-.13,.13])ball('hero eye',.075,dark,x,1.73,.29,avatar);ball('hat jewel',.17,cyan,0,2.1,.42,avatar);
 const legs=[box('boot',.25,.48,.34,wood,-.22,.28,0,avatar),box('boot',.25,.48,.34,wood,.22,.28,0,avatar)];const arms=[ball('arm',.28,cloth,-.39,1.05,0,avatar),ball('arm',.28,cloth,.39,1.05,0,avatar)];shadows.addShadowCaster(body);shadows.addShadowCaster(head);
 const dragon=new TransformNode('Pixel',scene);dragon.position.set(1.7,1.8,-7);
 const scales=mat('dragon scales','#45bca7'),belly=mat('dragon belly','#f4c778'),wingMat=mat('dragon wings','#9264c9'),eye=mat('dragon eyes','#201b39');
 const torso=ball('Pixel body',.8,scales,0,0,0,dragon);torso.scaling.z=1.4;
 ball('Pixel head',.68,scales,0,.32,.49,dragon);ball('snout',.39,belly,0,.18,.77,dragon);
 for(const side of [-1,1]){ball('eye',.13,eye,side*.23,.43,.72,dragon);const horn=cyl('horn',.25,0,.15,belly,side*.2,.75,.35,dragon);horn.rotation.z=-side*.25;}
 const wings=[-1,1].map(side=>{const pivot=new TransformNode('wing pivot',scene);pivot.parent=dragon;pivot.position.set(side*.28,.12,-.1);const w=ball('wing',.8,wingMat,side*.38,0,0,pivot);w.scaling.set(1.3,.12,.65);return pivot});
 for(let i=0;i<5;i++)ball('tail',.32-i*.045,scales,0,-.08+i*.045,-.48-i*.18,dragon);
 const prototypeDragon=dragon.getChildMeshes();
 let pixelModel=null;
 const pixelAnchor=new TransformNode('Pixel model anchor',scene);pixelAnchor.parent=dragon;pixelAnchor.position.y=-.45;
 loadModel(scene,'dragon',pixelAnchor,1.15,shadows).then(model=>{
 if(!model||scene.isDisposed)return;
 const flight=model.animations.find(a=>/fly|flight|flying|hover|flap/i.test(a.name)&&a.to>a.from);
 if(!flight){model.root.setEnabled(false);console.warn('Pixel: no flight animation');return}
 flight.start(true);pixelModel=model;prototypeDragon.forEach(m=>m.setEnabled(false));
 }).catch(console.warn);
 const sites=[{id:'portal',x:0,z:9},{id:'library',x:-8,z:0},{id:'robot',x:8,z:0},{id:'forest',x:0,z:-17},{id:'loops',x:15,z:8},{id:'while',x:-15,z:0},{id:'arrays',x:-9,z:9},{id:'alchemy',x:-3,z:-9},{id:'functions',x:12,z:-9},{id:'function-parameters',x:-12,z:-9},{id:'creature-sanctuary',x:8,z:8},{id:'magic-library',x:-9,z:19}];
 // The ancient hall stands in a cleared glade connected to the crossroad.
 for(let i=obstacles.length-1;i>=0;i--){if(Math.hypot(obstacles[i].x-12,obstacles[i].z+9)<3.6)obstacles.splice(i,1)}
 box('mechanism path',7,.04,2.4,path,-9,.03,-9);
 box('runic hall path',7.5,.04,2.4,path,8,.03,-9);
 for(const s of sites){cyl('pedestal',.35,2.8,3.2,stone,s.x,.18,s.z);const ring=mesh('CreateTorus','rune',{diameter:2.7,thickness:.12,tessellation:48},magic,s.x,.4,s.z);s.ring=ring;
 if(s.id==='portal'){s.art=mesh('CreateTorus','portal',{diameter:3.1,thickness:.32,tessellation:48},magic,s.x,2,s.z);s.art.rotation.x=Math.PI/2}
 else if(s.id==='robot'){s.art=box('robot',1,1.1,.8,cyan,s.x,1.4,s.z);ball('robot head',.75,stone,s.x,2.25,s.z)}
 else if(s.id==='while'){s.art=ball('firefly lantern',.95,gold,s.x,1.7,s.z);cyl('firefly lantern base',.16,1.25,1.25,wood,s.x,1.1,s.z);const halo=mesh('CreateTorus','firefly lantern halo',{diameter:1.55,thickness:.1,tessellation:32},magic,s.x,1.75,s.z);halo.rotation.x=Math.PI/2}
 else if(s.id==='arrays'){
  const trail=box('crystal garden path',7,.04,2.4,path,-4.5,.025,9);
  trail.receiveShadows=true;
  s.gems=crystalColors.map((color,i)=>{
   const angle=Math.PI+i*Math.PI/4;
   const off=mat('sleeping garden crystal',color);off.diffuseColor.scaleInPlace(.33);
   const on=mat('active garden crystal',color,.8);
   const gem=mesh('CreatePolyhedron','garden crystal '+(i+1),{type:1,size:.92},off,s.x+Math.cos(angle)*2.1,1,s.z+Math.sin(angle)*2.1);
   gem.scaling.y=1.45;
   return {gem,off,on};
  });
 }
 else if(s.id==='magic-library'){
   s.art=new TransformNode('Knowledge',scene)
   s.art.position.set(s.x,1.82,s.z)
   s.art.rotation.x=-.3
   const gallery=new TransformNode('Library',scene)
   gallery.position.set(s.x,0,s.z)
   s.volumes=Array.from({length:4},()=>new TransformNode('Flying book',scene))
   for(const anchor of [gallery,s.art,...s.volumes]){
     const file=anchor===gallery?'library-gallery':s.id
     SceneLoader.ImportMeshAsync('',import.meta.env.BASE_URL+'models/',file+'.glb',scene).then(({meshes})=>{
       meshes[0].parent=anchor
       if(anchor===s.art){
         s.leaf=meshes.find(m=>m.name==='LeftLeaf')
         if(s.leaf)s.leaf.rotationQuaternion=null
       }
     }).catch(console.warn)
   }
   s.seals=Array.from({length:6},(_,i)=>{
     const seal=mesh('CreateTorus','Seal',{diameter:.3,thickness:.055,tessellation:18},gold,s.x+(i-2.5)*.4,2.7+.2*Math.cos(i-2.5),s.z)
     seal.rotation.x=Math.PI/2
     return seal
   })
   block(s.x,s.z,.8)
   for(const side of [-1,1]){
     for(let z=-3;z<=3;z++)block(s.x+side*3.55,s.z+z,.54)
     for(const z of [-.5,.4,1])block(s.x+side*2.14,s.z+z,.65)
     for(const z of [-2.7,3.35])block(s.x+side*2.85,s.z+z,.34)
   }
 }
 else if(s.id==='creature-sanctuary'){
   box('garden path',8,.04,2,path,4,.03,8)
   s.art=new TransformNode('codex',scene)
   s.art.position.set(s.x,1.65,s.z)
   s.pets=[]
   for(const [key,x,y,z] of [['garden',0,0,0],['foal',-2,.1,-.35],['drake',2,.1,-.35],['firebird',0,1.4,2.3],['book',0,0,0]]){
    const anchor=key==='book'?s.art:new TransformNode(key,scene)
    if(key!=='book')anchor.position.set(s.x+x,y,s.z+z)
    if(y)s.pets.push(anchor)
    SceneLoader.ImportMeshAsync('',import.meta.env.BASE_URL+'models/',(key==='book'?s.id:'sanctuary-'+key)+'.glb',scene).then(({meshes})=>{meshes[0].parent=anchor}).catch(console.warn)
   }
   block(s.x,s.z,.7)
  }
 else if(s.id==='library'){s.art=box('book',1.2,.22,.85,roof,s.x,1.5,s.z);box('pages',1.1,.15,.78,stone,s.x,1.65,s.z)}
 else if(s.id==='alchemy'){s.art=cyl('alchemy cauldron',.8,1.15,.72,wood,s.x,1.42,s.z);cyl('cauldron rim',.16,1.3,1.15,gold,s.x,1.86,s.z);ball('cauldron brew',.78,magic,s.x,1.9,s.z).scaling.y=.32;s.flame=mesh('CreatePolyhedron','alchemy flame',{type:0,size:.34},pink,s.x,1.05,s.z)}
  else if(s.id==='function-parameters'){
   cyl('Clockwork tower',4,2.1,3.2,stone,s.x,2,s.z-1.6);
   cyl('Roof',2.4,.15,3.8,dark,s.x,5.2,s.z-1.6);
   s.heart=mesh('CreatePolyhedron','Energy core',{type:1,size:.54},cyan,s.x,1.55,s.z);
   s.cogs=Array.from({length:6},(_,i)=>{
    const cog=mesh('CreateTorus','Clockwork',{diameter:.64,thickness:.12,tessellation:12},gold,s.x+(i%3-1)*.86,2.6+Math.floor(i/3)*.84,s.z-.05);
    cog.rotation.x=Math.PI/2;
    for(let j=0;j<8;j++){const a=j*Math.PI/4;box('Tooth',.16,.16,.16,gold,.34*Math.cos(a),0,.34*Math.sin(a),cog)}
    return cog
   });
  }
  else if(s.id==='functions'){
   // Stone altar with a floating grimoire, columns, candles and five rune seals.
   box('runic altar',3.3,.55,2.1,stone,s.x,.3,s.z);box('runic altar top',3.6,.14,2.4,trim,s.x,.62,s.z);
   for(const side of [-1,1]){cyl('runic column',2.5,.3,.38,trim,s.x+side*1.85,1.25,s.z-.25);box('runic capital',.65,.2,.65,gold,s.x+side*1.85,2.6,s.z-.25);cyl('runic candelabra',1.4,.06,.13,dark,s.x+side*2.35,.7,s.z+.95);ball('runic candle flame',.24,warm,s.x+side*2.35,1.5,s.z+.95)}
   s.grimoire=new TransformNode('runic grimoire',scene);s.grimoire.position.set(s.x,1.62,s.z-.05);
   box('grimoire cover',1.4,.1,1.0,dark,0,-.07,0,s.grimoire);box('grimoire spine',.1,.14,1.02,gold,0,-.02,0,s.grimoire);
   for(const side of [-1,1]){const page=box('grimoire page',.6,.05,.88,stone,side*.36,.015,0,s.grimoire);page.rotation.z=side*.05}
   ball('grimoire ornament',.2,gold,0,.06,.42,s.grimoire);
   s.runes=runicColors.map((color,i)=>{
    const angle=-Math.PI*.85+i*Math.PI*.425;
    const seal=mesh('CreatePolyhedron','runic seal '+(i+1),{type:1,size:.32},mat('sleeping rune '+(i+1),color,.12),s.x+Math.cos(angle)*2.0,1.08+(i%2)*.28,s.z+.35+Math.sin(angle)*.62);
    seal.scaling.y=1.3;
    return {seal,off:seal.material,on:mat('awakened rune '+(i+1),color,.95)};
   });
  }
 else{s.art=mesh('CreatePolyhedron','crystal',{type:1,size:.95},cyan,s.x,1.7,s.z)}
 }
 const courtyard=decorateCourtyard(scene,shadows,sites);
 const dormant=mat('dormant','#514a70'), awakened=mat('awakened','#ffd76b',.65);
 for(const s of sites){
 s.progress=0;s.activated=false;
 s.sparks=Array.from({length:12},(_,i)=>{const p=ball('magic spark',.12,awakened,s.x,1,s.z);p.setEnabled(false);return p});
 if(s.id==='portal'){s.art.material=dormant;s.disc=cyl('portal surface',.06,2.7,2.7,magic,s.x,2,s.z);s.disc.rotation.x=Math.PI/2;s.disc.setEnabled(false)}
 if(s.id==='library'){s.light=ball('book light',.55,awakened,s.x,2.1,s.z);s.light.setEnabled(false)}
 if(s.id==='robot'){s.art.material=dormant;s.robotHead=scene.meshes.find(m=>m.name==='robot head');s.robotEyes=[-.16,.16].map(x=>ball('robot eye',.13,cyan,s.x+x,2.3,s.z+.33));s.robotEyes.forEach(e=>e.setEnabled(false))}
 if(s.id==='while'){s.swarm=Array.from({length:8},(_,i)=>{const firefly=ball('quest firefly',.24,awakened,s.x,1.5,s.z);firefly.setEnabled(false);return firefly})}
 if(s.id==='loops'){s.tiles=Array.from({length:3},(_,i)=>{const tile=box('star bridge tile',1.2,.22,1.2,awakened,s.x-2+i*2,.55,s.z+3);tile.setEnabled(false);return tile})}
 if(s.id==='forest'){s.gates=[-1,1].map(side=>{const pivot=new TransformNode('gate hinge',scene);pivot.position.set(s.x+side*2,0,s.z-2);for(let i=0;i<5;i++)box('gate bar',.13,2.6,.15,wood,-side*(i*.38+.15),1.3,0,pivot);box('gate rail',2,.16,.18,gold,-side,1.9,0,pivot);return pivot});}
 }
 function updateMagic(s,dt,phase){
 const done=isDone(s.id);if(!done)s.activated=false;if(done&&!s.activated){s.activated=true;onEffect?.(s.id)}
 s.progress=Math.min(1,Math.max(0,s.progress+(done?dt:-dt)*.8));
 const p=s.progress;s.ring.material=done?cyan:magic;
 s.sparks.forEach((m,i)=>{m.setEnabled(done);const a=phase*1.6+i*Math.PI/6;m.position.set(s.x+Math.cos(a)*(1.3+.3*Math.sin(phase+i)),.8+(i%4)*.5+.25*Math.sin(phase*3+i),s.z+Math.sin(a)*1.3)});
 if(s.id==='portal'){s.art.material=done?magic:dormant;s.disc.setEnabled(false);s.disc.scaling.set(p,1,p);s.art.rotation.y=0}
 if(s.id==='library'){s.light.setEnabled(done);s.light.position.y=2.1+.2*Math.sin(phase*2);s.light.scaling.setAll(p)}
 if(s.id==='robot'){s.art.material=done?cyan:dormant;const bob=done ? .12*Math.sin(phase*4) : 0;s.art.position.y=1.4+bob;s.robotHead.position.y=2.25+bob;s.robotEyes.forEach(e=>{e.setEnabled(done);e.position.y=2.3+bob})}
 if(s.id==='while'){s.art.material=done?awakened:gold;s.swarm.forEach((f,i)=>{f.setEnabled(done);const a=phase*1.1+i*Math.PI/4;f.position.set(s.x+Math.cos(a)*(1.2+(i%2)*.35),1.6+.45*Math.sin(phase*2+i),s.z+Math.sin(a)*(1.2+(i%2)*.35))})}
 if(s.id==='magic-library'){
   if(s.leaf)s.leaf.rotation.z=-2.96+p*2.84
   s.seals.forEach((v,i)=>{v.material=i<getLibraryCount()?cyan:dormant})
   s.volumes.forEach((v,i)=>{
     const angle=i*Math.PI/2+phase*(done?.36:.08)
     v.scaling.setAll(.42)
     v.position.set(s.x+1.94*Math.cos(angle),2.3+p+(.12+p*.35)*Math.sin(phase*1.7+i),s.z+1.65*Math.sin(angle))
     v.rotation.y=angle
   })
 }
 if(s.id==='arrays')s.gems.forEach(({gem,off,on},i)=>{
  const lit=i<getCrystalCount();
  gem.material=lit?on:off;
  const height=lit?1.32+.14*Math.sin(phase*3+i):1;
  gem.position.y+=(height-gem.position.y)*Math.min(1,dt*6);
  gem.rotation.y+=dt*(lit?1:.2);
 });
 if(s.id==='loops'){s.tiles.forEach((tile,i)=>{tile.setEnabled(done);tile.position.y=.55+(done?.08*Math.sin(phase*2+i):0)})}
 if(s.id==='forest'){s.gates.forEach((g,i)=>g.rotation.y=(i?1:-1)*p*Math.PI/2)}
 if(s.id==='alchemy'){s.art.material=done?magic:wood;s.flame.setEnabled(done);s.flame.position.y=1.05+.12*Math.sin(phase*5);s.flame.rotation.y=phase*1.4;s.flame.scaling.setAll(.8+.2*Math.sin(phase*4))}
 if(s.id==='function-parameters'){
  const n=getTowerCount();
  s.cogs.forEach((g,i)=>{if(i<n)g.rotation.y+=dt*(i%2?1:-1)});
  s.heart.rotation.y+=dt*(n===6?2:.2);s.heart.material=n===6?cyan:dark;
 }
 if(s.id==='functions'){
  const lit=getRuneCount();
  s.runes.forEach(({seal,off,on},i)=>{seal.material=i<lit?on:off;seal.rotation.y=phase*(i<lit?.9:.2);seal.position.y=1.08+(i%2)*.28+.08*Math.sin(phase*2+i)});
  s.grimoire.position.y=1.62+.12*Math.sin(phase*1.6);
  s.grimoire.rotation.y=Math.sin(phase*.6)*.12;
  s.grimoire.rotation.x=lit>=5?-.32:0;
 }
 }
 // Swap only the visual hero; movement and quests remain on the existing parent.
 let heroModel=null,activeAnimation=null;
 const oldHero=avatar.getChildMeshes();
 loadModel(scene,'hero',avatar,2.4,shadows).then(model=>{if(!model||scene.isDisposed)return;if(!model.animations.some(a=>/idle/i.test(a.name)&&a.to>a.from)||!model.animations.some(a=>/walk|run/i.test(a.name)&&a.to>a.from)){model.root.setEnabled(false);return}heroModel=model;const idle=model.animations.find(a=>/idle/i.test(a.name));idle.start(true);activeAnimation=idle;oldHero.forEach(m=>m.setEnabled(false))}).catch(console.warn);
 // Replace selected trees without changing their collision footprints.
 const trunks=scene.meshes.filter(m=>m.name==='trunk');
 const crowns=scene.meshes.filter(m=>m.name==='crown'||m.name==='foliage cluster');
 for(const trunk of trunks){
 const p=new TransformNode('tree anchor',scene);p.position.set(trunk.position.x,0,trunk.position.z);
 loadModel(scene,rand()<.55?'oak':'tree',p,3.8+rand()*2.2,shadows).then(model=>{if(!model||scene.isDisposed)return;trunk.setEnabled(false);crowns.filter(m=>Math.hypot(m.position.x-p.position.x,m.position.z-p.position.z)<1.1).forEach(m=>m.setEnabled(false))}).catch(console.warn);
 }
 // Imported castle towers replace the original geometry only after successful loading.
 for(const x of [-10,10])for(const z of [-13,13]){
 const anchor=new TransformNode('castle tower anchor',scene);anchor.position.set(x,0,z);
 const old=scene.meshes.filter(m=>['tower','spire','finial','window','tower corbel','tower belt','tower cornice'].includes(m.name)&&Math.hypot(m.position.x-x,m.position.z-z)<2.6);
 // Keep the roofed original silhouette until a suitable complete tower asset is available.
 }
 // Decorative perimeter ruins and garden clusters, outside the quest routes.
 const scenery=[
 ...[-26,-22,-18,18,22,26].flatMap(x=>[{key:'wall',x,z:28,h:2.1},{key:'wall',x,z:-28,h:2.1}]),
 ...[-24,-16,16,24].flatMap(z=>[{key:'rock',x:-27,z,h:1.6},{key:'rock',x:27,z,h:2.1}]),
 ...[-1,1].flatMap(side=>Array.from({length:8},(_,i)=>({key:'flower',x:side*(3.7+(i%2)*.5),z:-13+i*3.6,h:.65})))
 ];
 for(const item of scenery){const anchor=new TransformNode(item.key+' scenery',scene);anchor.position.set(item.x,0,item.z);anchor.rotation.y=item.key==='rock'?rand()*Math.PI*2:0;loadModel(scene,item.key,anchor,item.h,shadows).then(model=>{if(model&&!scene.isDisposed&&item.key!=='flower')block(item.x,item.z,item.key==='wall'?1.5:.85)}).catch(console.warn)}
 const fireflyMat=mat('firefly','#ffe9a0',.85);
 const fireflies=Array.from({length:36},(_,i)=>{const x=(rand()-.5)*48,z=(rand()-.5)*48;return {mesh:ball('firefly',.065,fireflyMat,x,1,z),x,z,offset:rand()*6.28}});
 const keys=new Set();let nearest=null,phase=0,jump=0,velocity=0;
 const movement=new Set(['KeyW','KeyA','KeyS','KeyD','ArrowUp','ArrowDown','ArrowLeft','ArrowRight','Space','ShiftLeft','ShiftRight']);
 function down(e){if(isPaused()||e.target?.closest?.('input,textarea,select,[contenteditable=true]')||e.ctrlKey||e.altKey||e.metaKey)return;if(movement.has(e.code)){e.preventDefault();keys.add(e.code)}if(e.code==='KeyE'&&!e.repeat){e.preventDefault();if(nearest)onInteract(nearest.id)}}
 function up(e){keys.delete(e.code)}function clear(){keys.clear()}function resize(){engine.resize()}
 window.addEventListener('keydown',down);window.addEventListener('keyup',up);window.addEventListener('blur',clear);window.addEventListener('resize',resize);
 const observer=new ResizeObserver(resize);observer.observe(canvas.parentElement);
 function step(dx,dz){const x=avatar.position.x+dx,z=avatar.position.z+dz;if(Math.abs(x)>32||Math.abs(z)>32||obstacles.some(o=>Math.hypot(x-o.x,z-o.z)<o.r+.4))return;avatar.position.x=x;avatar.position.z=z}
 let lastBearing=0
 engine.runRenderLoop(()=>{const dt=Math.min(engine.getDeltaTime()/1000,.05);phase+=dt;let moving=false;if(isPaused())clear();else{let x=Number(keys.has('KeyD')||keys.has('ArrowRight'))-Number(keys.has('KeyA')||keys.has('ArrowLeft')),z=Number(keys.has('KeyW')||keys.has('ArrowUp'))-Number(keys.has('KeyS')||keys.has('ArrowDown'));if(x||z){const forward=camera.target.subtract(camera.position);forward.y=0;forward.normalize();const right=new Vector3(forward.z,0,-forward.x);const dir=forward.scale(z).add(right.scale(x)).normalize();const speed=keys.has('ShiftLeft')||keys.has('ShiftRight')?8:4.5;step(dir.x*dt*speed,0);step(0,dir.z*dt*speed);avatar.rotation.y=Math.atan2(dir.x,dir.z);moving=true}if(keys.has('Space')&&jump===0){velocity=5;jump=.001}}
 if(jump>0){jump=Math.max(0,jump+velocity*dt);velocity-=13*dt}avatar.position.y=jump;legs.forEach((l,i)=>l.rotation.x=moving?Math.sin(phase*12+i*Math.PI)*.65:0);arms.forEach((l,i)=>l.position.z=moving?Math.sin(phase*12+i*Math.PI)*.13:0);
 if(heroModel){const groups=heroModel.animations;const next=groups.find(a=>moving?/walk|run/i.test(a.name):/idle/i.test(a.name));if(next&&next!==activeAnimation){activeAnimation?.stop();next.start(true);activeAnimation=next}}
 const offset=new Vector3(1.65,0,-1.25);const target=avatar.position.add(offset);target.y=1.7+Math.sin(phase*3)*.22;dragon.position.copyFrom(Vector3.Lerp(dragon.position,target,Math.min(1,dt*3)));dragon.rotation.y=avatar.rotation.y;wings.forEach((w,i)=>w.rotation.z=Math.sin(phase*13)*.65*(i?1:-1));
 camera.target.copyFrom(Vector3.Lerp(camera.target,avatar.position.add(new Vector3(0,2.1,0)),Math.min(1,dt*9)));
 const n=sites.find(s=>Math.hypot(s.x-avatar.position.x,s.z-avatar.position.z)<3);if(n!==nearest){nearest=n;onNearby(n?.id||null)}
 if(performance.now()-lastBearing>=60){
   lastBearing=performance.now()
   const id=getGoal(), goal=sites.find(s=>s.id===id)
   if(goal){
     const x=goal.x-avatar.position.x,z=goal.z-avatar.position.z
     const f=camera.target.subtract(camera.position)
     f.y=0
     f.normalize()
     onBearing({id,...bearing(x*f.z-z*f.x,x*f.x+z*f.z,n===goal)})
   }
 }
 for(const s of sites){updateMagic(s,dt,phase);if(s.pets){s.art.position.y=1.65+.12*Math.sin(phase*2);s.pets.forEach((p,i)=>p.position.y=(i===2?1.4:.1)+Math.abs(Math.sin(phase*4+i))*(isDone(s.id)?.52:.06))}if(s.id==='forest')s.art.rotation.y+=dt*.5}courtyard.tick(phase,isDone('portal'));for(const f of fireflies){const a=phase*.6+f.offset;f.mesh.position.set(f.x+Math.sin(a)*.8,1.1+Math.sin(a*1.7)*.65,f.z+Math.cos(a)*.8);f.mesh.scaling.setAll(.65+.35*Math.sin(phase*2+f.offset))}scene.render()});
 return {pauseInput(v){clear();if(v)camera.detachControl();else camera.attachControl(canvas,true)},move:(x,z)=>step(x*1.1,-z*1.1),dispose(){observer.disconnect();window.removeEventListener('keydown',down);window.removeEventListener('keyup',up);window.removeEventListener('blur',clear);window.removeEventListener('resize',resize);engine.stopRenderLoop();scene.dispose();engine.dispose()}};
}

