// KIRA-11.6 profiler: real Edge, temp profile, NO video recording (harness must not pollute frames).
// Usage: NODE_PATH=<playwright> FFMPEG=... node scripts/learning/kira116-profile.cjs [--label=name] [--seconds=60] [--flags=noFeet,noParticles]
// Env: KIRA_OUT dir, KIRA_WIDTH (default 1280)
const {chromium} = require('playwright-core')
const fs = require('node:fs')
const path = require('node:path')
const os = require('node:os')
const assert = require('node:assert/strict')
const arg = n => (process.argv.find(a => a.startsWith('--' + n + '=')) || '').split('=')[1]
const label = arg('label') || 'run'
const seconds = Number(arg('seconds') || 60)
const flags = (arg('flags') || '').split(',').filter(Boolean)
const out = process.env.KIRA_OUT || path.resolve(__dirname, '../../docs/graphics/kira-quality-11.6')
const width = Number(process.env.KIRA_WIDTH || 1280)
const viewport = {width, height: Math.round(width * 9 / 16)}
const errors = []

function stats(times) {
  if (!times.length) return null
  const sorted = [...times].sort((a, b) => a - b)
  const q = p => sorted[Math.min(sorted.length - 1, Math.floor(p * sorted.length))]
  const fps = a => a.length ? 1000 * a.length / a.reduce((s, n) => s + n, 0) : 0
  return {
    frames: times.length, meanMs: times.reduce((s, n) => s + n, 0) / times.length,
    fpsMean: fps(times), fpsP1Low: fps(sorted.slice(-Math.ceil(sorted.length / 100))),
    p50Ms: q(.5), p95Ms: q(.95), p99Ms: q(.99), maxMs: sorted.at(-1),
    over33: times.filter(t => t > 33.3).length, over50: times.filter(t => t > 50).length,
    over100: times.filter(t => t > 100).length
  }
}

async function run() {
  fs.mkdirSync(out, {recursive: true})
  const profile = fs.mkdtempSync(path.join(os.tmpdir(), 'cm116-'))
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
    await page.addInitScript(fl => {
      window.__kira116 = fl
      if (window !== window.top) window.__profileKiraFeet = true
      window.segTimes = []
      window.segName = 'boot'
      window.segments = {}
      window.perf = []
      window.feet = null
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
        if (p.type === 'foot_sample') window.foot = p
      })
    }, Object.fromEntries(flags.map(f => [f, true])))
    await page.goto('http://localhost:5173/', {waitUntil: 'domcontentloaded'})
    await page.waitForSelector('.reader, .open-solutions')
    await page.evaluate(() => document.querySelector('.reader [aria-label="Закрыть"]')?.click())
    await page.waitForSelector('.open-solutions')
    const frame = page.frames().find(f => f.url().includes('/godot/'))
    const renderer = await frame.evaluate(() => {
      const gl = document.querySelector('canvas').getContext('webgl2')
      return gl.getParameter(gl.getExtension('WEBGL_debug_renderer_info').UNMASKED_RENDERER_WEBGL)
    })
    const seg = async (name, ms, fn) => {
      await page.evaluate(n => { window.segName = n }, name)
      if (fn) await fn()
      await page.waitForTimeout(ms)
      console.log(name, await page.evaluate(n => {
        const t = window.segments[n] || []
        return {frames: t.length, foot: window.foot}
      }, name))
    }
    const keys = async (list, ms) => {
      for (const k of list) await page.keyboard.down(k)
      await page.waitForTimeout(ms)
      for (const k of [...list].reverse()) await page.keyboard.up(k)
    }
    await frame.evaluate(() => { window.focus(); document.querySelector('canvas').focus() })
    await seg('boot', 2500)
    // Per-second budget: scale scenario lengths to total `seconds` approx (walk/run dominate like real play).
    const u = seconds / 60
    await seg('idle', 8000 * u)
    await seg('walk', 12000 * u, () => page.keyboard.down('w'))
    await page.keyboard.up('w')
    await seg('run', 12000 * u, async () => { await page.keyboard.down('Shift'); await page.keyboard.down('w') })
    await page.keyboard.up('Shift'); await page.keyboard.up('w')
    await seg('camera', 6000 * u, async () => {
      await page.mouse.move(width / 2, viewport.height * 0.4); await page.mouse.down()
      await page.mouse.move(width / 2 + 260, viewport.height * 0.4 + 40, {steps: 24})
      await page.mouse.move(width / 2 - 180, viewport.height * 0.4 + 120, {steps: 24})
      await page.mouse.up()
    })
    await seg('backward-jump', 6000 * u, async () => {
      await page.keyboard.down('s'); await page.waitForTimeout(1500)
      await page.keyboard.press('Space'); await page.waitForTimeout(1800)
      await page.keyboard.up('s')
    })
    await seg('lesson-open', 5000 * u, async () => {
      await page.locator('.open-solutions').click()
      await page.waitForTimeout(1200)
      await page.locator('.modal .quest').first().click()
      await page.waitForTimeout(1200)
      await page.locator('dialog.reader [aria-label="Закрыть"]').click()
      await page.waitForSelector('dialog.reader', {state: 'detached'})
      await frame.evaluate(() => document.querySelector('canvas').focus())
    })
    await seg('walk-academy', 11000 * u, () => keys(['a'], 11000 * u))

    const data = await page.evaluate(() => ({segments: window.segments, perf: window.perf, foot: window.foot, slowFrames: window.slowFrames}))
    const all = Object.entries(data.segments).filter(([n]) => n !== 'boot').flatMap(([, t]) => t)
    const perf = data.perf
    const warmFrames = 90
    const warmed = Object.entries(data.segments).filter(([n]) => n !== 'boot').flatMap(([, t]) => t.slice(warmFrames))
    const result = {
      label, flags, seconds, viewport, renderer, errors,
      build: perf.length ? undefined : undefined,
      total: stats(all),
      totalWarm: stats(warmed),
      slowFrames: data.slowFrames || [],
      segments: Object.fromEntries(Object.entries(data.segments).map(([n, t]) => [n, stats(t)])),
      raw: data.segments,
      perfSamples: perf.length,
      perfMean: perf.length ? {
        fps: perf.reduce((s, p) => s + p.fps, 0) / perf.length,
        p99Ms: perf.reduce((s, p) => s + (p.p99_frame_ms || 0), 0) / perf.length,
        drawCalls: perf.reduce((s, p) => s + (p.draw_calls || 0), 0) / perf.length,
        primitives: perf.reduce((s, p) => s + (p.primitives || 0), 0) / perf.length,
        memoryMB: perf.reduce((s, p) => s + (p.memory_bytes || 0), 0) / perf.length / 1048576,
        memoryFirstMB: perf[0].memory_bytes / 1048576, memoryLastMB: perf.at(-1).memory_bytes / 1048576,
        profile: perf.at(-1).profile
      } : null,
      lastFoot: data.foot
    }
    console.log(JSON.stringify({...result, raw: undefined}, null, 2))
    assert.ok(!/swiftshader|basic render/i.test(renderer))
    assert.deepEqual(errors, [])
    fs.writeFileSync(path.join(out, `profile-${label}.json`), JSON.stringify(result, null, 2))
  } finally {
    if (ctx) await ctx.close()
    fs.rmSync(profile, {recursive: true, force: true})
  }
}
run().catch(e => { console.error(e); process.exitCode = 1 })
