// KIRA-11.6.1 5-minute soak: real Edge, visible window, no video recording.
// Usage: node scripts/learning/kira1161-soak.cjs [--label=soak] [--minutes=5]
const {chromium} = require('playwright-core')
const fs = require('node:fs')
const path = require('node:path')
const os = require('node:os')
const arg = n => (process.argv.find(a => a.startsWith('--' + n + '=')) || '').split('=')[1]
const label = arg('label') || 'soak'
const minutes = Number(arg('minutes') || 5)
const solver = arg('solver') === '1'
const out = process.env.KIRA_OUT || path.resolve(__dirname, '../../docs/graphics/kira-quality-11.6.1')
const viewport = {width: 1280, height: 720}
const errors = []

function stats(times) {
  if (!times.length) return null
  const sorted = [...times].sort((a, b) => a - b)
  const q = p => sorted[Math.min(sorted.length - 1, Math.floor(p * sorted.length))]
  const fps = a => a.length ? 1000 * a.length / a.reduce((s, n) => s + n, 0) : 0
  return {
    frames: times.length, meanMs: times.reduce((s, n) => s + n, 0) / times.length,
    fpsMean: fps(times), fpsP1Low: fps(sorted.slice(-Math.ceil(sorted.length / 100))),
    fpsP01Low: fps(sorted.slice(-Math.ceil(sorted.length / 1000))),
    p50Ms: q(.5), p95Ms: q(.95), p99Ms: q(.99), maxMs: sorted.at(-1),
    over50: times.filter(t => t > 50).length,
    over100: times.filter(t => t > 100).length,
    over200: times.filter(t => t > 200).length
  }
}

async function run() {
  fs.mkdirSync(out, {recursive: true})
  const profile = fs.mkdtempSync(path.join(os.tmpdir(), 'cm1161-'))
  let ctx
  try {
    ctx = await chromium.launchPersistentContext(profile, {
      channel: 'msedge', headless: false, viewport,
      args: ['--enable-gpu', '--ignore-gpu-blocklist']
    })
    const page = ctx.pages()[0]
    page.setDefaultTimeout(120000)
    page.on('pageerror', e => errors.push(e.message))
    page.on('console', m => { if (/SCRIPT ERROR|SHADER ERROR|Invalid assignment|WebGL.*error/i.test(m.text())) errors.push(m.text()) })
    await page.addInitScript((solver) => {
      window.__profileKiraFeet = solver
      window.__kira116 = {noFeet: false, noSolver: false, noShadow: false}
      window.segTimes = []
      window.segName = 'boot'
      window.segments = {}
      window.perf = []
      window.feet = []
      window.jsHeap = []
      window.slowFrames = []
      let last = null
      const loop = t => {
        if (last !== null) {
          const dt = t - last
          if (dt > 100) window.slowFrames.push({seg: window.segName, ms: dt})
          ;(window.segments[window.segName] ||= []).push(dt)
        }
        last = t
        requestAnimationFrame(loop)
      }
      requestAnimationFrame(loop)
      addEventListener('message', e => {
        if (e.origin !== location.origin || e.data?.source !== 'code-mystery-godot') return
        const p = e.data.payload
        if (p.type === 'performance_state') window.perf.push({...p, at: performance.now()})
        if (p.type === 'foot_sample') window.feet.push(p)
      })
    }, solver)
    await page.goto('http://localhost:5173/', {waitUntil: 'domcontentloaded'})
    await page.waitForSelector('.reader, .open-solutions')
    await page.evaluate(() => document.querySelector('.reader [aria-label="Закрыть"]')?.click())
    await page.waitForSelector('.open-solutions')
const frame = page.frames().find(f => f.url().includes('/godot/'))
    const renderer = await frame.evaluate(() => {
      const gl = document.querySelector('canvas').getContext('webgl2')
      return gl.getParameter(gl.getExtension('WEBGL_debug_renderer_info').UNMASKED_RENDERER_WEBGL)
    })
    await page.waitForTimeout(4000)
    await frame.evaluate(() => document.querySelector('canvas').focus())
    const key = async (k, ms) => { await page.keyboard.down(k); await page.waitForTimeout(ms); await page.keyboard.up(k) }
    const hold = async (k, ms) => { await page.keyboard.down(k); await page.waitForTimeout(ms) }
    const release = async k => { await page.keyboard.up(k) }

    const states = [
      ['walk', () => key('w', 20000)],
      ['run', async () => { await page.keyboard.down('Shift'); await key('w', 12000); await page.keyboard.up('Shift') }],
      ['camera', async () => {
        await page.mouse.move(640, 288); await page.mouse.down()
        for (let i = 0; i < 12; i++) {
          await page.mouse.move(640 + Math.sin(i / 3) * 260, 288 + Math.cos(i / 2) * 60, {steps: 4})
          await page.waitForTimeout(1200)
        }
        await page.mouse.up()
      }],
      ['jump', async () => { await key('w', 1500); await page.keyboard.press('Space'); await page.waitForTimeout(1500); await key('s', 1500); await page.keyboard.press('Space'); await page.waitForTimeout(2500) }],
      ['bridge', () => key('w', 20000)],
      ['lesson', async () => {
        await page.locator('.open-solutions').click()
        await page.waitForTimeout(1500)
        const quest = page.locator('.modal .quest').first()
        if (await quest.count()) await quest.click()
        await page.waitForTimeout(1200)
        const close = page.locator('dialog.reader [aria-label="Закрыть"]').first()
        if (await close.count()) await close.click()
        await page.waitForTimeout(800)
        await frame.evaluate(() => document.querySelector('canvas').focus())
      }],
      ['idle', async () => { await page.waitForTimeout(12000) }]
    ]

    const duration = minutes * 60000
    const started = Date.now()
    let idx = 0
    let seg = 'boot'
    while (Date.now() - started < duration) {
      seg = states[idx % states.length][0]
      await page.evaluate(n => { window.segName = n }, seg)
      await states[idx % states.length][1]()
      await page.evaluate(() => { if (performance.memory) window.jsHeap.push(performance.memory.usedJSHeapSize) })
      idx++
    }

    const data = await page.evaluate(() => ({segments: window.segments, perf: window.perf, feet: window.feet, slowFrames: window.slowFrames, jsHeap: window.jsHeap || []}))
    const all = Object.entries(data.segments).filter(([n]) => n !== 'boot').flatMap(([, t]) => t)
    const perf = data.perf
    const feet = data.feet
    const solverAvg = feet.length ? feet.reduce((s, f) => s + (f.ik || 0), 0) / feet.length : 0
    const skeleton = feet.length ? feet.reduce((s, f) => s + (f.skeleton || 0), 0) / feet.length : 0
    const result = {
      label, minutes, viewport, renderer, errors, durationMs: Date.now() - started,
      total: stats(all),
      totalWarm: stats(Object.entries(data.segments).filter(([n]) => n !== 'boot').flatMap(([, t]) => t.slice(90))),
      raw: data.segments,
      segments: Object.fromEntries(Object.entries(data.segments).map(([n, t]) => [n, stats(t)])),
      slowFrames: data.slowFrames.slice(0, 500),
      perfSamples: perf.length,
      perfMean: perf.length ? {
        fps: perf.reduce((s, p) => s + p.fps, 0) / perf.length,
        p99Ms: perf.reduce((s, p) => s + (p.p99_frame_ms || 0), 0) / perf.length,
        drawCalls: perf.reduce((s, p) => s + (p.draw_calls || 0), 0) / perf.length,
        primitives: perf.reduce((s, p) => s + (p.primitives || 0), 0) / perf.length,
        profile: perf.at(-1).profile
      } : null,
      footSamples: feet.length,
      solverAvgUs: solver, skeletonAvgUs: skeleton,
      jsHeapMB: (await page.evaluate(() => performance.memory ? performance.memory.usedJSHeapSize / 1048576 : 0)),
      jsHeapSamples: data.jsHeap.length,
      jsHeapFirstMB: data.jsHeap.length ? data.jsHeap[0] / 1048576 : 0,
      jsHeapLastMB: data.jsHeap.length ? data.jsHeap.at(-1) / 1048576 : 0,
      memoryFirstMB: perf.length ? perf[0].memory_bytes / 1048576 : 0,
      memoryLastMB: perf.length ? perf.at(-1).memory_bytes / 1048576 : 0
    }
    console.log(JSON.stringify({...result, raw: undefined}, null, 2))
    assertOk(!errors.length)
    fs.writeFileSync(path.join(out, `soak-${label}.json`), JSON.stringify(result, null, 2))
  } finally {
    if (ctx) await ctx.close()
    fs.rmSync(profile, {recursive: true, force: true})
  }
}
function assertOk(ok) { if (!ok) { console.error('ERRORS', errors); process.exitCode = 1 } }
run().catch(e => { console.error(e); process.exitCode = 1 })