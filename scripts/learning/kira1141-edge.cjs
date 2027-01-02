// Run with Vite serving a fresh Godot Web export. Never reuse a learner profile.
const {chromium} = require('playwright-core')
const fs = require('node:fs')
const os = require('node:os')
const path = require('node:path')
const assert = require('node:assert/strict')
const out = path.resolve(__dirname, '../../docs/graphics/kira-quality-11.4.1/edge-' + Date.now())
const marks = ['first_frame', 'essential_world_ready', 'first_playable_frame', 'full_visible_world_ready']
const errors = []

async function run() {
  fs.mkdirSync(out, {recursive:true})
  const profile = fs.mkdtempSync(path.join(os.tmpdir(), 'cm1141-'))
  let ctx
  try {
    ctx = await chromium.launchPersistentContext(profile, {
      ...(process.env.EDGE_EXE ? {executablePath:process.env.EDGE_EXE} : {channel:'msedge'}),
      headless:false, viewport:{width:1280,height:720},
      recordVideo:{dir:out,size:{width:1280,height:720}}
    })
    const page = ctx.pages()[0] || await ctx.newPage()
    page.on('pageerror', e => errors.push(e.message))
    page.on('console', m => {
      if (/SCRIPT ERROR|SHADER ERROR|Invalid assignment|WebGL.*error/i.test(m.text())) errors.push(m.text())
    })
    await page.addInitScript(() => {
      window.events1141 = []
      window.frames1141 = []
      addEventListener('message', e => {
        if (e.origin === location.origin && e.data?.source === 'code-mystery-godot')
          window.events1141.push({...e.data.payload, at:performance.now()})
      })
    })
    page.setDefaultTimeout(180000)
    await page.goto(process.env.CM_URL || 'http://localhost:5173/', {waitUntil:'domcontentloaded'})
    await page.waitForSelector('.reader, .open-solutions')
    await page.evaluate(() => document.querySelector('.reader [aria-label="Закрыть"]')?.click())
    await page.waitForFunction(names => {
      const w = document.querySelector('iframe.godot-frame')?.contentWindow
      return w && names.every(n => w.performance.getEntriesByName('academy-' + n).length)
    }, marks)
    await page.waitForSelector('.compass')
    const startup = await page.evaluate(() => {
      const w = document.querySelector('iframe.godot-frame').contentWindow
      return w.performance.getEntriesByType('mark').filter(e=>e.name.startsWith('academy-')).map(e=>[e.name,e.startTime])
    })
    const shot = name => page.screenshot({path:path.join(out,name+'.png')})
    await shot('start')
    await page.locator('iframe.godot-frame').evaluate(f=>f.contentWindow.focus())
    const before = await page.locator('.compass').innerText()
    await page.evaluate(() => {
      const tick = t => { window.frames1141.push(t); requestAnimationFrame(tick) }
      requestAnimationFrame(tick)
    })
    await page.keyboard.down('s')
    await page.waitForTimeout(1400)
    await page.keyboard.up('s')
    await page.waitForTimeout(450)
    const after = await page.locator('.compass').innerText()
    let last = 0
    for (const second of [0,3,10,20,30,60]) {
      await page.waitForTimeout((second-last)*1000)
      await shot('front-'+second)
      last = second
    }
    for (const [width,height] of [[1366,768],[1920,1080]]) {
      await page.setViewportSize({width,height})
      await page.waitForTimeout(800)
      await shot('idle-'+width)
    }
    const {events,frames} = await page.evaluate(()=>({events:window.events1141,frames:window.frames1141}))
    const players = events.filter(e=>e.type==='player_state')
    const gaps = players.slice(1).map((p,i)=>p.at-players[i].at)
    const times = frames.slice(1).map((t,i)=>t-frames[i]).sort((a,b)=>b-a)
    const slow = times.slice(0,Math.ceil(times.length/100))
    const result = {startup,before,after,errors,playerEvents:players.length,maxGapMs:Math.max(...gaps),
      builds:[...new Set(events.filter(e=>e.type==='godot_ready').map(e=>e.build_id))],
      browserRafLow1:1000*slow.length/slow.reduce((a,b)=>a+b,0),browserFramesOver50ms:times.filter(t=>t>50).length}
    fs.writeFileSync(path.join(out,'summary.json'),JSON.stringify(result,null,2))
    assert.ok(result.builds.includes('KIRA-11.4.1-decor'))
    assert.notEqual(before,after)
    assert.ok(players.length > 100 && gaps.length && result.maxGapMs < 1000)
    assert.deepEqual(errors,[])
    console.log(result)
  } finally {
    if (ctx) await ctx.close()
    fs.rmSync(profile,{recursive:true,force:true})
  }
}
run().catch(e=>{console.error(e);process.exitCode=1})
