// NODE_PATH must contain playwright-core. Set FFMPEG to an encoder with libx264.
// Use --before against the previous export, --smoke for the viewport/lesson check.
const {chromium} = require('playwright-core')
const fs = require('node:fs')
const path = require('node:path')
const os = require('node:os')
const assert = require('node:assert/strict')
const {execFileSync} = require('node:child_process')
const before = process.argv.includes('--before')
const smoke = process.argv.includes('--smoke')
const out = process.env.KIRA_OUT || path.resolve(__dirname, '../../docs/graphics/kira-quality-11.5', before ? 'before' : smoke ? 'smoke' : '.')
const errors = []

async function run() {
  fs.mkdirSync(out,{recursive:true})
  const profile = fs.mkdtempSync(path.join(os.tmpdir(),'cm115-'))
  const width = Number(process.env.KIRA_WIDTH||1280)
  const viewport = {width,height:width===1366?768:width*9/16}
  let slowStart, slowEnd, raw, start
  let context, video
  try {
    context = await chromium.launchPersistentContext(profile,{
      channel:'msedge',headless:false,viewport,recordVideo:{dir:profile,size:viewport},
      args:['--enable-gpu','--ignore-gpu-blocklist']
    })
    const page = context.pages()[0]
    video = page.video()
    raw = await video.path()
    start = Date.now()
    page.setDefaultTimeout(200000)
    page.on('pageerror',e=>errors.push(e.message))
    page.on('console',m=>{if (/SCRIPT ERROR|SHADER ERROR|Invalid assignment|WebGL.*error/i.test(m.text())) errors.push(m.text())})
    await page.addInitScript(()=>{
      if(window!==window.top) window.__profileKiraFeet = true
      window.samples = []
      window.times = []
      addEventListener('message',e=>{
        if(e.origin===location.origin && e.data?.source==='code-mystery-godot'){
          samples.push({...e.data.payload,at:performance.now()})
          if(e.data.payload.type==='foot_sample') window.foot = e.data.payload
        }
      })
    })
    await page.goto('http://localhost:5173/',{waitUntil:'domcontentloaded'})
    await page.waitForSelector('.reader, .open-solutions')
    await page.evaluate(()=>document.querySelector('.reader [aria-label="Закрыть"]')?.click())
    await page.waitForSelector('.open-solutions')
    const frame = page.frames().find(f=>f.url().includes('/godot/'))
    const renderer = await frame.evaluate(()=>{
      const gl = document.querySelector('canvas').getContext('webgl2')
      return gl.getParameter(gl.getExtension('WEBGL_debug_renderer_info').UNMASKED_RENDERER_WEBGL)
    })
    const shots = {}
    const shot = async name=>{
      shots[name] = await page.evaluate(()=>window.foot)
      await page.screenshot({path:path.join(out,name+'.png')})
    }
    const wait = ms=>page.waitForTimeout(ms)
    const move = async (keys,ms)=>{
      for(const k of keys) await page.keyboard.down(k)
      await wait(ms)
      for(const k of keys.reverse()) await page.keyboard.up(k)
    }
    await frame.evaluate(()=>{window.focus();document.querySelector('canvas').focus()})
    await wait(1800)
    if(smoke){
      await page.waitForFunction(()=>window.foot && samples.some(s=>s.build_id==='KIRA-11.5'))
      assert.ok(!/swiftshader|basic render/i.test(renderer))
      await move(['s'],900)
      await wait(650)
      for (const [width,height] of [[1280,720],[1366,768],[1920,1080]]){
        await page.setViewportSize({width,height})
        await wait(800)
        await shot('idle-'+width)
      }
      await page.locator('.open-solutions').click()
      await page.locator('.modal .quest').first().click()
      await page.locator('dialog.reader [aria-label="Закрыть"]').click()
      await page.waitForSelector('dialog.reader',{state:'detached'})
      await frame.evaluate(()=>document.querySelector('canvas').focus())
      await move(['d'],950)
      await wait(900)
      await shot('lesson-return')
      assert.ok(shots['lesson-return'].x-shots['idle-1920'].x>2)
      for(const sample of Object.values(shots)){
        assert.ok(Math.abs(sample.left)<0.02 && Math.abs(sample.right)<0.02)
      }
      assert.deepEqual(errors,[])
      fs.writeFileSync(path.join(out,'smoke.json'),JSON.stringify({renderer,errors,shots},null,2))
      console.log('PASS Edge viewports and lesson return',renderer)
      return
    }
    const gameplayStart = Date.now()
    await page.evaluate(()=>requestAnimationFrame(function tick(t){times.push(t);requestAnimationFrame(tick)}))
    await move(['s'],950)
    await wait(550)
    await shot('01-idle-front')
    await move(['d'],800)
    await wait(500)
    await shot('02-idle-side')
    for (const keys of [['a'],['d'],['Shift','a'],['Shift','d'],['w'],['s']]) {
      await move(keys,1400)
      await wait(500)
    }
    await page.keyboard.press('Space')
    await wait(1500)
    const benchmark = await page.evaluate(()=>times.slice())
    if(!before){
      await page.waitForFunction(()=>window.foot,null,{timeout:5000})
      await page.keyboard.press('f')
      await wait(600)
      await shot('03-feet-closeup')
      slowStart = (Date.now()-start)/1000
      await page.keyboard.press('t')
      await page.keyboard.down('d')
      const capture = async (test,name)=>{
        await page.waitForFunction(test,null,{timeout:12000})
        await shot(name)
        console.log(name,await page.evaluate(()=>foot))
      }
      await wait(2200)
      await capture(()=>foot.clip==='Walk'&&foot.phase>0.1&&foot.phase<0.16,'04-walk-contact-left')
      await capture(()=>foot.clip==='Walk'&&foot.phase>0.6&&foot.phase<0.66,'05-walk-contact-right')
      await page.keyboard.down('Shift')
      await wait(3600)
      await capture(()=>foot.clip==='Run'&&foot.phase<0.025,'06-run-side')
      await page.keyboard.up('Shift')
      await page.keyboard.up('d')
      slowEnd = (Date.now()-start)/1000
      await page.keyboard.press('t')
      await wait(650)
      await shot('13-shadow')
      await page.keyboard.press('g')
      await wait(500)
      await shot('14-debug-ground-contact')
      await page.keyboard.press('g')
      await page.keyboard.press('f')
      await wait(600)
      await page.keyboard.press('g')
      await wait(400)
      await page.screenshot({path:path.join(out,'debug-full.png')})
      await page.keyboard.press('g')
      await page.keyboard.press('t')
      await page.keyboard.down('s')
      await wait(1700)
      await capture(()=>foot.clip==='Walk','07-backward')
      await page.keyboard.up('s')
      await wait(1900)
      await page.keyboard.press('Space')
      await capture(()=>foot.clip==='JumpLoop','08-jump')
      await capture(()=>foot.clip==='Fall' && foot.vy < -1,'09-fall')
      await page.waitForFunction(()=>foot.clip==='Land',null,{timeout:6000})
      await wait(680)
      await capture(()=>foot.clip==='Land','10-land')
      await page.keyboard.press('t')
      await wait(800)
      // In-memory prerequisites in the disposable Edge session only.
      await page.evaluate(()=>document.querySelector('iframe[src*="godot"]').contentWindow.postMessage({
        source:'code-mystery-vue',payload:{type:'progress_sync',progress:{done:['portal','library','robot','forest']}}
      },location.origin))
      await wait(4800)
      // Align D with the bridge's X axis (spawn yaw 0.24 rad) and look over the rails.
      await page.mouse.move(width/2,viewport.height*0.4)
      await page.mouse.down()
      await page.mouse.move(width/2+100,viewport.height*0.4+280,{steps:10})
      await page.mouse.up()
      await wait(350)
      const camera = await page.evaluate(()=>samples.findLast(s=>s.type==='camera_state'))
      console.log('bridge camera',camera)
      assert.ok(Math.abs(camera.yaw)<0.02)
      const until = async (key,condition)=>{
        await page.keyboard.down(key)
        try { await page.waitForFunction(condition,null,{timeout:16000}) }
        finally {
          await page.keyboard.up(key)
          console.log(key,await page.evaluate(()=>[foot.x,foot.z,foot.clip]))
        }
        await wait(550)
      }
      if(await page.evaluate(()=>foot.z<21.8)) await until('s',()=>foot.z>=21.8)
      if(await page.evaluate(()=>foot.z>22.85)) await until('w',()=>foot.z<=22.5)
      await until('d',()=>foot.x>=24.6)
      await shot('11-slope')
      await until('d',()=>foot.x>=30.6)
      await shot('12-bridge')
      await until('d',()=>foot.x>=44)
      await until('a',()=>foot.x<=19)
      await page.keyboard.down('Shift')
      await until('d',()=>foot.x>=44)
      await until('a',()=>foot.x<=19)
      await page.keyboard.up('Shift')
      await wait(800)
      await page.keyboard.press('f')
      await move(['a'],2600)
      await move(['Shift','d'],1600)
      await page.keyboard.press('f')
      await wait(Math.max(1000,65000-(Date.now()-gameplayStart)))
    }
    const {samples} = await page.evaluate(()=>({samples}))
    const intervals = benchmark.slice(1).map((t,i)=>t-benchmark[i]).sort((a,b)=>b-a)
    const fps = a=>1000*a.length/a.reduce((s,n)=>s+n,0)
    const result = {renderer,errors,build:samples.find(p=>p.type==='godot_ready')?.build_id,
      fps:fps(intervals),low1:fps(intervals.slice(0,Math.ceil(intervals.length/100))),
      maxFrameMs:intervals[0],frames:intervals.length,over50:intervals.filter(t=>t>50).length}
    if(!before){
      const feet = samples.filter(p=>p.type==='foot_sample' && p.at>=benchmark[0] && p.at<=benchmark.at(-1))
      const mean = key=>feet.reduce((sum,p)=>sum+p[key],0)/feet.length
      Object.assign(result,{viewport,gameplaySeconds:(Date.now()-gameplayStart)/1000,
        physicsTicks:feet.length,meanIkUs:mean('ik'),meanSkeletonUs:mean('skeleton'),
        maxRays:Math.max(...feet.map(p=>p.rays)),shots})
      assert.equal(result.build,'KIRA-11.5')
      assert.equal(result.maxRays,3)
      assert.equal(Object.keys(shots).length,14)
      assert.ok(Math.abs(shots['04-walk-contact-left'].left)<0.03 && Math.abs(shots['05-walk-contact-right'].right)<0.03)
      assert.ok(Math.abs(shots['06-run-side'].left)<0.04)
      assert.ok(shots['08-jump'].vy>0 && shots['09-fall'].vy<0)
      for (const name of ['10-land','11-slope','12-bridge']){
        assert.ok(Math.max(Math.abs(shots[name].left),Math.abs(shots[name].right))<0.02,name)
      }
    }
    console.log(result)
    fs.writeFileSync(path.join(out,'edge.json'),JSON.stringify(result,null,2))
    assert.ok(!/swiftshader|basic render/i.test(renderer))
    assert.deepEqual(errors,[])
  } finally {
    try {
      if(context) await context.close()
      if(video && raw && !smoke){
        const ffmpeg = process.env.FFMPEG || 'ffmpeg'
        const encode = (name,options)=>execFileSync(ffmpeg,['-y','-loglevel','error',...options,
          '-an','-c:v','libx264','-preset','veryfast','-crf','22','-pix_fmt','yuv420p','-movflags','+faststart',path.join(out,name+'.mp4')])
        if(before) fs.copyFileSync(raw,path.join(out,'edge.webm'))
        else {
          encode('gameplay',['-i',raw])
          if(slowEnd) encode('slow-motion',['-ss',String(slowStart),'-t',String(slowEnd-slowStart),'-i',raw])
        }
      }
    } finally {
      fs.rmSync(profile,{recursive:true,force:true,maxRetries:10,retryDelay:200})
    }
  }
}
run().catch(e=>{console.error(e);process.exitCode=1})
