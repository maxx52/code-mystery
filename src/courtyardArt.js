import {MeshBuilder,StandardMaterial,DynamicTexture,Color3,Vector3,TransformNode} from '@babylonjs/core';
export function decorateCourtyard(scene,shadows,sites){
 const mat=(name,color)=>{const m=new StandardMaterial(name,scene);m.diffuseColor=Color3.FromHexString(color);m.specularColor=new Color3(.12,.12,.12);return m};
 const gold=mat('ornamental brass','#997039'),purple=mat('royal violet','#58318d'),cream=mat('limestone','#d8c0ab');
 const add=(kind,name,options,material,x,y,z)=>{const m=MeshBuilder[kind](name,options,scene);m.position.set(x,y,z);m.material=material;m.receiveShadows=true;return m};
 const box=(n,w,h,d,m,x,y,z)=>add('CreateBox',n,{width:w,height:h,depth:d},m,x,y,z);
 const disk=(n,d,h,m,x,y,z)=>add('CreateCylinder',n,{diameter:d,height:h,tessellation:64},m,x,y,z);
 // Painted cloth heraldry.
 const banner=mat('academy heraldry','#ffffff');
 const t=new DynamicTexture('heraldry',{width:256,height:512},scene,true);const c=t.getContext();
 c.fillStyle='#54248c';c.fillRect(0,0,256,512);c.strokeStyle='#e6bb67';c.lineWidth=9;c.strokeRect(12,12,232,488);
 c.fillStyle='#ffd58a';c.font='100px serif';c.textAlign='center';c.fillText('✦',128,180);
 c.lineWidth=5;c.beginPath();c.moveTo(128,235);c.quadraticCurveTo(83,209,46,230);c.lineTo(46,325);c.quadraticCurveTo(86,305,128,335);c.quadraticCurveTo(170,305,210,325);c.lineTo(210,230);c.quadraticCurveTo(170,209,128,235);c.closePath();c.stroke();c.beginPath();c.moveTo(128,235);c.lineTo(128,335);c.stroke();c.fillText('✧',128,440);t.update();banner.diffuseTexture=t;banner.backFaceCulling=false;
 for(const x of [-4.5,4.5]){const b=add('CreatePlane','academy banner',{width:1.35,height:2.7},banner,x,3.8,18.48);box('banner rail',1.65,.09,.13,gold,x,5.2,18.38)}
 for(const x of [-10,10]){add('CreatePlane','tower banner',{width:1.1,height:2.25},banner,x,4.8,10.96);box('banner rail',1.4,.09,.14,gold,x,5.98,10.86)}
 // Gold-edged bases retain the existing interaction centres.
 for(const s of sites){disk('foundation',3.65,.13,cream,s.x,.065,s.z);disk('brass rim',3.25,.075,gold,s.x,.22,s.z);disk('violet plinth',2.92,.17,purple,s.x,.30,s.z);disk('top brass edge',2.98,.055,gold,s.x,.39,s.z);disk('violet inset',2.72,.035,purple,s.x,.435,s.z)}
 const p=sites.find(s=>s.id==='portal');
 for(const x of [-1,1]){box('portal support',.25,1.3,.5,cream,p.x+x*1.35,.8,p.z);disk('portal foot',.65,.16,gold,p.x+x*1.35,.22,p.z)}
 const frame=add('CreateTorus','brass portal frame',{diameter:3.56,thickness:.15,tessellation:64},gold,p.x,2,p.z);frame.rotation.x=Math.PI/2;
 const vortex=mat('animated galaxy','#ffffff');vortex.disableLighting=true;vortex.backFaceCulling=false;
 const v=new DynamicTexture('vortex',{width:512,height:512},scene,false);v.hasAlpha=true;vortex.diffuseTexture=v;vortex.emissiveTexture=v;vortex.useAlphaFromDiffuseTexture=true;
 const surface=add('CreateDisc','vortex surface',{radius:1.32,tessellation:64},vortex,p.x,2,p.z-.04);
 surface.setEnabled(false);const ctx=v.getContext();let last=-1;
 function tick(time,done){surface.setEnabled(done);if(!done||Math.floor(time*24)===last)return;last=Math.floor(time*24);ctx.clearRect(0,0,512,512);const g=ctx.createRadialGradient(256,256,0,256,256,252);g.addColorStop(0,'#fff6ff');g.addColorStop(.15,'#ed94ff');g.addColorStop(.55,'#7029cd');g.addColorStop(.92,'#34136e');g.addColorStop(1,'#34136e00');ctx.fillStyle=g;ctx.fillRect(0,0,512,512);for(let a=0;a<5;a++){ctx.beginPath();for(let i=0;i<130;i++){const r=8+i*1.78,angle=i*.065+a*Math.PI*2/5-time*1.8;const x=256+Math.cos(angle)*r,y=256+Math.sin(angle)*r;if(i===0)ctx.moveTo(x,y);else ctx.lineTo(x,y)}ctx.strokeStyle='rgba(255,190,255,.62)';ctx.lineWidth=4;ctx.stroke()}v.update()}
 return {tick};
}
