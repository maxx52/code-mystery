const {chromium}=require('playwright-core')
const fs=require('node:fs'),os=require('node:os'),path=require('node:path')
const EDGE='C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe'
const OUT=path.resolve(__dirname,'../../docs/graphics/kira-quality-11.3')
fs.mkdirSync(OUT,{recursive:true})
;(async()=>{
 const profile=fs.mkdtempSync(path.join(os.tmpdir(),'cm-kira113-edge-'))
 const ctx=await chromium.launchPersistentContext(profile,{executablePath:EDGE,headless:false,viewport:{width:1280,height:720},recordVideo:{dir:OUT,size:{width:1280,height:720}},args:['--enable-gpu','--ignore-gpu-blocklist']})
 const page=ctx.pages()[0]||await ctx.newPage();const errors=[],consoleErrors=[],kiraDiagnostics=[],videoPage=page
 page.setDefaultTimeout(150000)
 page.on('pageerror',e=>errors.push(e.message))
 page.on('console',m=>{if(m.type()==='error')consoleErrors.push(m.text());if(m.text().includes('KIRA_DIAG'))kiraDiagnostics.push(m.text())})
 await page.addInitScript(()=>{
  window.__cmGodot=[]
  addEventListener('message',e=>{if(e.data?.source==='code-mystery-godot')window.__cmGodot.push({time:performance.now(),...e.data.payload})})
 })
 const started=Date.now()
 await page.goto('http://localhost:5173/',{waitUntil:'domcontentloaded'})
 await Promise.race([page.waitForSelector('.reader',{timeout:30000}).catch(()=>null),page.waitForSelector('.open-solutions',{timeout:30000}).catch(()=>null)])
 if(await page.locator('.reader').count())await page.evaluate(()=>document.querySelector('.reader [aria-label="Закрыть"]')?.click())
 await page.waitForSelector('.open-solutions',{timeout:150000})
 await page.waitForTimeout(1800)
 const renderer=await page.evaluate(()=>{
  const f=document.querySelector('iframe.godot-frame');let gl=null
  try{gl=f.contentDocument.querySelector('canvas')?.getContext('webgl2')||f.contentDocument.querySelector('canvas')?.getContext('webgl')}catch{}
  const ext=gl?.getExtension('WEBGL_debug_renderer_info')
  return {userAgent:navigator.userAgent,renderer:ext?gl.getParameter(ext.UNMASKED_RENDERER_WEBGL):'unavailable',canvas:!!gl}
 })
 await page.screenshot({path:path.join(OUT,'01-start-0-of-12-edge.png')})
 const iframe=page.locator('iframe.godot-frame')
 const startState=await page.evaluate(()=>window.__cmGodot.filter(m=>m.type==='player_state').at(-1)||null)

 // Turn Kira toward camera, then frame the face. Drag is physical Edge input.
 await page.mouse.move(640,390)
 await page.mouse.down()
 await page.mouse.move(1000,390,{steps:20})
 await page.mouse.up()
 await page.waitForTimeout(350)
 await page.mouse.move(450,390)
 await page.mouse.down()
 await page.mouse.move(820,390,{steps:20})
 await page.mouse.up()
 await page.waitForTimeout(160)
 await page.mouse.move(360,390)
 await page.mouse.down()
 await page.mouse.move(940,390,{steps:24})
 await page.mouse.up()
 await page.waitForTimeout(500)
 await page.screenshot({path:path.join(OUT,'02-kira-idle-face-edge.png')})

 // Day/night toggle
 await page.mouse.click(1134,54)
 await page.waitForTimeout(900)
 await page.screenshot({path:path.join(OUT,'03-kira-evening-edge.png')})
 await page.mouse.click(1134,54)
 await page.waitForTimeout(500)

 // Walk and run with live player/camera samples.
 await iframe.evaluate(el=>el.focus())
 await page.mouse.move(640,370)
 const walkStart=await page.evaluate(()=>({time:performance.now(),count:window.__cmGodot.filter(m=>m.type==='player_state').length}))
 await page.keyboard.down('w');await page.waitForTimeout(1400);await page.keyboard.up('w')
 const walkEnd=await page.evaluate(()=>({time:performance.now(),count:window.__cmGodot.filter(m=>m.type==='player_state').length}))
 await page.waitForTimeout(400)
 await page.screenshot({path:path.join(OUT,'04-kira-walk-edge.png')})
 await page.keyboard.down('w');await page.keyboard.down('Shift');await page.waitForTimeout(1300);await page.keyboard.up('Shift');await page.keyboard.up('w')
 await page.waitForTimeout(450)
 await page.screenshot({path:path.join(OUT,'05-kira-run-edge.png')})

 // Jump, airborne frame, and landing.
 await page.keyboard.press('Space')
 await page.waitForTimeout(180)
 await page.screenshot({path:path.join(OUT,'06-kira-jump-edge.png')})
 await page.waitForTimeout(1150)
 await page.screenshot({path:path.join(OUT,'07-kira-land-edge.png')})

 // Backward movement and camera turn test.
 await page.keyboard.down('s');await page.waitForTimeout(850);await page.keyboard.up('s')
 await page.waitForTimeout(350)
 const movedState=await page.evaluate(()=>window.__cmGodot.filter(m=>m.type==='player_state'))
 await page.screenshot({path:path.join(OUT,'08-kira-backward-edge.png')})

 // Show the character profile selector and capture both actual profiles.
 await page.mouse.click(1058,54)
 await page.waitForTimeout(350)
 await page.screenshot({path:path.join(OUT,'09-settings-character-profiles-edge.png')})
 // Open the character option, choose Beta, then restore Classic in a temporary profile.
 await page.mouse.click(1070,509)
 await page.waitForTimeout(250)
 await page.screenshot({path:path.join(OUT,'10-character-profile-menu-edge.png')})
 await page.mouse.click(1060,570)
 await page.waitForTimeout(1100)
 await page.screenshot({path:path.join(OUT,'11-kira-beta-edge.png')})
 await page.mouse.click(1070,509)
 await page.waitForTimeout(250)
 await page.mouse.click(1060,542)
 await page.waitForTimeout(700)
 await page.mouse.click(1037,54)
 await page.waitForTimeout(450)
 await page.screenshot({path:path.join(OUT,'12-kira-classic-restored-edge.png')})

 // Hold a visible, non-moving pose for thirty seconds and keep the real Edge recording.
 await page.waitForTimeout(30000)
 await page.screenshot({path:path.join(OUT,'13-kira-idle-after-30s-edge.png')})
 // Compass remains above the character, and reports live heading/distance.
 await page.screenshot({path:path.join(OUT,'14-navigation-edge.png')})
 await page.waitForTimeout(Math.max(0,32000-(Date.now()-started)))
 const records=await page.evaluate(()=>window.__cmGodot)
 const players=records.filter(m=>m.type==='player_state')
 const camera=records.filter(m=>m.type==='camera_state')
 const perf=records.filter(m=>m.type==='performance_state')
 const builds=records.filter(m=>m.type==='godot_ready').map(m=>m.build_id).filter(Boolean)
 const actions=[...new Set(players.map(m=>m.action_animation).filter(Boolean))]
 const positions=players.map(m=>m.position).filter(Boolean)
 const pixelDistances=players.filter(m=>m.position&&m.pixelPosition&&m.pixelPosition.x!==0).map(m=>Math.hypot(m.position.x-m.pixelPosition.x,m.position.y-m.pixelPosition.y,m.position.z-m.pixelPosition.z))
 const deltas=[]
 for(let i=1;i<players.length;i++)deltas.push(players[i].time-players[i-1].time)
 const walkSamples=players.filter(m=>m.time>=walkStart.time&&m.time<=walkEnd.time)
 const walkDeltas=[]
 for(let i=1;i<walkSamples.length;i++)walkDeltas.push(walkSamples[i].time-walkSamples[i-1].time)
 const fpsValues=perf.map(m=>Number(m.fps)).filter(Number.isFinite)
 const steadyFps=fpsValues.slice(5)
 const p99Values=perf.map(m=>Number(m.p99_frame_ms)).filter(Number.isFinite)
 const drawCalls=perf.map(m=>Number(m.draw_calls)).filter(Number.isFinite)
 const primitives=perf.map(m=>Number(m.primitives)).filter(Number.isFinite)
 const memoryBytes=perf.map(m=>Number(m.memory_bytes)).filter(Number.isFinite)
 const startup=await page.evaluate(()=>{
  const f=document.querySelector('iframe.godot-frame')
  const w=f?.contentWindow
  if(!w)return null
  return {marks:w.performance.getEntriesByType('mark').filter(x=>x.name.startsWith('academy-')).map(x=>({name:x.name,timeMs:x.startTime})),resources:w.performance.getEntriesByType('resource').filter(x=>/index\.(pck|wasm)/.test(x.name)).map(x=>({name:x.name.split('/').at(-1),durationMs:x.duration,transferBytes:x.transferSize,decodedBytes:x.decodedBodySize}))}
 })
 const sortedFps=[...fpsValues].sort((a,b)=>a-b)
 const sortedP99=[...p99Values].sort((a,b)=>a-b)
 const summary={profile,renderer,elapsedMs:Date.now()-started,buildIds:[...new Set(builds)],actionAnimations:actions,startup,startState,lastState:players.at(-1)||null,playerMessages:players.length,cameraMessages:camera.length,performanceMessages:perf.length,walkSampleCount:walkSamples.length,walkSampleMeanIntervalMs:walkDeltas.length?walkDeltas.reduce((a,b)=>a+b,0)/walkDeltas.length:null,maxPlayerSampleIntervalMs:deltas.length?Math.max(...deltas):null,meanPlayerSampleIntervalMs:deltas.length?deltas.reduce((a,b)=>a+b,0)/deltas.length:null,fps:{samples:fpsValues,average:fpsValues.length?fpsValues.reduce((a,b)=>a+b,0)/fpsValues.length:null,steadyAverage:steadyFps.length?steadyFps.reduce((a,b)=>a+b,0)/steadyFps.length:null,steadyMin:steadyFps.length?Math.min(...steadyFps):null,oneSecondP1:sortedFps.length?sortedFps[Math.floor((sortedFps.length-1)*0.01)]:null,oneSecondP99:sortedFps.length?sortedFps[Math.ceil((sortedFps.length-1)*0.99)]:null},frameP99Ms:{samples:p99Values,average:p99Values.length?p99Values.reduce((a,b)=>a+b,0)/p99Values.length:null,max:p99Values.length?Math.max(...p99Values):null,steadyAverage:p99Values.length>5?p99Values.slice(5).reduce((a,b)=>a+b,0)/p99Values.slice(5).length:null},render:{drawCallsAverage:drawCalls.length?drawCalls.reduce((a,b)=>a+b,0)/drawCalls.length:null,drawCallsMax:drawCalls.length?Math.max(...drawCalls):null,primitivesAverage:primitives.length?primitives.reduce((a,b)=>a+b,0)/primitives.length:null,memoryBytesAverage:memoryBytes.length?memoryBytes.reduce((a,b)=>a+b,0)/memoryBytes.length:null,memoryBytesMax:memoryBytes.length?Math.max(...memoryBytes):null},pixelFollowDistance:pixelDistances.length?{mean:pixelDistances.reduce((a,b)=>a+b,0)/pixelDistances.length,max:Math.max(...pixelDistances),samples:pixelDistances.length}:null,positionRange:positions.length?{x:[Math.min(...positions.map(p=>p.x)),Math.max(...positions.map(p=>p.x))],z:[Math.min(...positions.map(p=>p.z)),Math.max(...positions.map(p=>p.z))]}:null,kiraDiagnostics,errors,consoleErrors:consoleErrors.filter(x=>!/404|favicon/i.test(x)),webglShaderErrors:consoleErrors.filter(x=>/shader|webgl|compile/i.test(x)),video:await videoPage.video().path()}
 const videoTemp=summary.video
 fs.writeFileSync(path.join(OUT,'edge-run-summary.json'),JSON.stringify(summary,null,2))
 await ctx.close()
 const finalVideo=path.join(OUT,'kira-gameplay-edge.webm')
 if(fs.existsSync(finalVideo))fs.rmSync(finalVideo,{force:true})
 if(fs.existsSync(videoTemp))fs.renameSync(videoTemp,finalVideo)
 summary.video=finalVideo
 fs.writeFileSync(path.join(OUT,'edge-run-summary.json'),JSON.stringify(summary,null,2))
 console.log(JSON.stringify(summary,null,2))
})().catch(e=>{console.error(e);process.exit(1)})
