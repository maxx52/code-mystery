// KIRA-11.6.1 visual acceptance: real in-game screenshots from Edge.
// Usage: node scripts/learning/kira1161-visual.cjs --mode=still|walk60|slow
const {chromium} = require('playwright-core')
const fs = require('node:fs')
const path = require('node:path')
const arg = n => (process.argv.find(a => a.startsWith('--' + n + '=')) || '').split('=')[1]
const mode = arg('mode') || 'still'
const out = process.env.KIRA_OUT || path.resolve(__dirname, '../../docs/graphics/kira-quality-11.6.1')
const shots = path.join(out, 'screens')
fs.mkdirSync(shots, {recursive: true})

async function main() {
  const profile = fs.mkdtempSync(path.join(require('node:os').tmpdir(), 'cm1161v-'))
  let ctx
  const video = mode === 'walk60' || mode === 'slow' ? {dir: path.join(out, 'video')} : undefined
  try {
    ctx = await chromium.launchPersistentContext(profile, {
      channel: 'msedge', headless: false, viewport: {width: 1280, height: 720},
      args: ['--enable-gpu', '--ignore-gpu-blocklist'], recordVideo: video
    })
    const page = ctx.pages()[0]
    page.setDefaultTimeout(120000)
    await page.goto('http://localhost:5173/', {waitUntil: 'domcontentloaded'})
    await page.waitForSelector('.reader [aria-label="Закрыть"]', {timeout: 120000})
    await page.evaluate(() => document.querySelector('.reader [aria-label="Закрыть"]')?.click())
    await page.waitForSelector('.open-solutions', {timeout: 120000})
    const frame = page.frames().find(f => f.url().includes('/godot/'))
    await frame.waitForSelector('canvas', {state: 'attached', timeout: 120000})
    await frame.evaluate(() => {
      window.focus()
      document.querySelector('canvas').focus()
      window.__profileKiraFeet = true
      window.__kira116 = {noFeet: false, noSolver: false, noShadow: false}
    })
    await page.waitForTimeout(6000)
    const shot = async name => {
      await page.waitForTimeout(400)
      await page.screenshot({path: path.join(shots, name + '.png')})
      console.log('shot', name)
    }
    const drag = async (dx, dy) => {
      await page.mouse.move(640, 340)
      await page.mouse.down()
      await page.mouse.move(640 + dx, 340 + dy, {steps: 12})
      await page.mouse.up()
    }
    if (mode === 'still') {
      await shot('01-idle-front')
      await drag(0, 0)
      await shot('02-idle-side')
      await drag(180, 0)
      await shot('03-idle-back')
      await drag(-180, 0)
      await shot('04-idle-45')
      await page.keyboard.down('w'); await page.waitForTimeout(1500); await page.keyboard.up('w')
      await shot('05-walk-front')
      await drag(0, 0)
      await page.keyboard.down('Shift'); await page.keyboard.down('w'); await page.waitForTimeout(1200); await page.keyboard.up('w'); await page.keyboard.up('Shift')
      await shot('06-run-front')
      await page.keyboard.down('w'); await page.waitForTimeout(1500); await page.keyboard.up('w')
      await page.keyboard.press('Space'); await page.waitForTimeout(400)
      await shot('07-jump-ascent')
      await page.waitForTimeout(1200)
      await shot('08-jump-descent')
      await page.waitForTimeout(1500)
      await shot('09-land-idle')
      await drag(-180, 0)
      await shot('10-idle-side-45')
    } else if (mode === 'walk60') {
      await page.keyboard.down('w')
      await page.waitForTimeout(60000)
      await page.keyboard.up('w')
    } else if (mode === 'slow') {
      await page.keyboard.press('t')
      await page.keyboard.down('w'); await page.waitForTimeout(10000); await page.keyboard.up('w')
      await page.keyboard.press('t')
      await page.keyboard.down('Shift'); await page.keyboard.down('w'); await page.waitForTimeout(8000); await page.keyboard.up('w'); await page.keyboard.up('Shift')
      await page.keyboard.down('w'); await page.waitForTimeout(1200); await page.keyboard.up('w')
      await page.keyboard.press('Space'); await page.waitForTimeout(12000)
      await page.keyboard.press('t')
    }
  } finally {
    if (ctx) await ctx.close()
    fs.rmSync(profile, {recursive: true, force: true})
  }
}
main().catch(e => { console.error(e); process.exitCode = 1 })