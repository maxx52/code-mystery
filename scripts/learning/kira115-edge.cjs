// NODE_PATH must contain playwright-core. Use --before against the previous export.
const {chromium} = require('playwright-core')
const fs = require('node:fs')
const path = require('node:path')
const os = require('node:os')
const assert = require('node:assert/strict')
const before = process.argv.includes('--before')
const out = path.resolve(__dirname, '../../docs/graphics/kira-quality-11.5', before ? 'before' : '.')
const errors = []

async function run() {
  fs.mkdirSync(out,{recursive:true})
  const profile = fs.mkdtempSync(path.join(os.tmpdir(),'cm115-'))
  const viewport = {width:1280,height:720}
  let context, video
  try {
    context = await chromium.launchPersistentContext(profile,{
      channel:'msedge',headless:false,viewport,recordVideo:{dir:out,size:viewport},
      args:['--enable-gpu','--ignore-gpu-blocklist']
    })
    const page = context.pages()[0]
    video = page.video()
    page.setDefaultTimeout(200000)
    page.on('pageerror',e=>errors.push(e.message))
    page.on('console',m=>{if (/SCRIPT ERROR|SHADER ERROR|Invalid assignment|WebGL.*error/i.test(m.text())) errors.push(m.text())})
    await page.addInitScript(()=>{
      window.samples = []
      window.times = []
      addEventListener('message',e=>{
        if(e.origin===location.origin && e.data?.source==='code-mystery-godot')
          samples.push({...e.data.payload,at:performance.now()})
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
    const shot = name=>page.screenshot({path:path.join(out,name+'.png')})
    const wait = ms=>page.waitForTimeout(ms)
    const move = async (keys,ms)=>{
      for(const k of keys) await page.keyboard.down(k)
      await wait(ms)
      for(const k of keys.reverse()) await page.keyboard.up(k)
    }
    await frame.evaluate(()=>{window.focus();document.querySelector('canvas').focus()})
    await wait(1800)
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
    const {samples,times} = await page.evaluate(()=>({samples,times}))
    const intervals = times.slice(1).map((t,i)=>t-times[i]).sort((a,b)=>b-a)
    const fps = a=>1000*a.length/a.reduce((s,n)=>s+n,0)
    const result = {renderer,errors,build:samples.find(p=>p.type==='godot_ready')?.build_id,
      fps:fps(intervals),low1:fps(intervals.slice(0,Math.ceil(intervals.length/100))),
      maxFrameMs:intervals[0],frames:intervals.length,over50:intervals.filter(t=>t>50).length}
    console.log(result)
    fs.writeFileSync(path.join(out,'edge.json'),JSON.stringify(result,null,2))
    assert.ok(!/swiftshader|basic render/i.test(renderer))
    assert.deepEqual(errors,[])
  } finally {
    if(context) await context.close()
    if(video) fs.renameSync(await video.path(),path.join(out,'edge.webm'))
    fs.rmSync(profile,{recursive:true,force:true})
  }
}
run().catch(e=>{console.error(e);process.exitCode=1})
