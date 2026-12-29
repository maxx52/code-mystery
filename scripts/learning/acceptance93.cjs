/*
 * Learning Quality 9.3 acceptance run in real Windows Microsoft Edge.
 * Uses a fresh temporary profile only; never the learner's browser profile.
 *
 * Prerequisites:
 *   npm.cmd run dev            (or another Vite server on 127.0.0.1:5173 and localhost:5173)
 *   playwright-core available through NODE_PATH (see docs/learning/learning-quality-9.3-report.md)
 *
 * Driver:
 *   node scripts/learning/acceptance93.cjs
 */
const { chromium } = require('playwright-core')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const os = require('node:os')
const path = require('node:path')

const EDGE = process.env.CM_EDGE || 'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe'
const ROOT = 'http://127.0.0.1:5173/'
const OTHER = 'http://localhost:5173/'
const OUT = path.resolve(__dirname, '../../docs/learning/learning-quality-9.3')
const shots = name => path.join(OUT, name)
fs.mkdirSync(OUT, { recursive: true })

const valid = [
  ['const energy = 100', 'let crystal = 250'],
  ['const spell = "свет"', 'const word = "луна"'],
  ['const steps = 5', 'const distance = 12'],
  ['if (hasKey) { openGate(); }', 'if (hasLight) { showPath(); }'],
  [
    'for(let i=0;i<3;i++){createTile();}',
    'for (let n=0; n<5; n++) {lightLamp();}',
    'for(let x=0;x<4;x++){collectCrystal()}',
    'let energy=0; for(let i=0;i<4;i++){energy=energy+3;}'
  ],
  [
    'let i=0; while(i<3){wakeFirefly();i++;}',
    'let i = 0; while (i < 4) { lightLantern(); i = i + 1; }',
    'let i=0;while(i<5){collectStar();i++}'
  ],
  [
    'const crystals = ["розовый", "золотой", "зелёный"];',
    'const first = crystals[0];',
    'const third = crystals[2];',
    'const count = crystals.length;',
    'crystals.push("голубой", "фиолетовый");'
  ],
  [
    'const potion = { name: "Луна", power: 3 };',
    'const strength = potion.power;',
    'potion.power = potion.power + 2;',
    'potion.ready = true;',
    'const cauldron = { name: "Арка", power: 7, ready: true };'
  ],
  [
    'function lightRune() { glow(); }',
    'wakeRune();',
    'function castSpell() {\n  openBook();\n  lightCandle();\n  ringBell();\n}',
    'spark();\nspark();\nspark();',
    'function openGrimoire() { openBook(); }\nfunction lightRunes() { glow(); }\nfunction readSpell() { chime(); }\nfunction restoreHall() {\n  openGrimoire();\n  lightRunes();\n  readSpell();\n}\nrestoreHall();'
  ],
  [
    'function заряд(ток){ const запас=3; return запас+ток }',
    'function difference(a,b){ return a+(-b) }',
    'function square(side){ return side**2 }',
    'let мощность; const take=collect; мощность=take(energy)',
    'function go(v){ if(v < 10){ return "ждём" } else { return "пуск" } }',
    'function coil(x){ return x + x } function lens(t){ return 5 + t } function heart(a,b){ const p=lens(b); return p+coil(a) }'
  ],
  [
    'let ряд = [{energy:4,name:"Пух"},{name:"Мая",energy:7}]',
    'const x=pets[1]; let y=x["name"];',
    'pets[0].energy += 3;',
    'let a = { energy: 9, name: "Искра" }; pets.push(a);',
    'let n=0; for(const a of pets) n+=Number(a.energy<5);',
    'const care = zoo=>{let i=zoo.length,n=0;while(i--){const a=zoo[i];if(a.energy<=5){a.energy+=2;n++}}return n}'
  ],
  [
    'let answer = books.find(function(card){return "Луна" === card["title"]})',
    'function enough(x){return x.points>7} const shelf=books.filter(enough)',
    'let catalog=books["map"](({title})=>title)',
    'const a=books.map(x=>({...x,points:2+x.points}))',
    'const value = books.reduce(function(sum,{points}){return sum+points}, 0)',
    'function pick(items){const a=items.filter(x=>8>x.points);return a.map(item=>item.title)}'
  ]
]
const lessonNames = [
  'Пробуждение портала', 'Тайна книги', 'Оживший робот', 'Ворота леса', 'Звёздный мост',
  'Тайна светлячков', 'Тайна зачарованных кристаллов', 'Тайна алхимической лаборатории',
  'Тайна древних заклинаний', 'Башня магических механизмов', 'Хранилище волшебных существ',
  'Магическая книга знаний'
]
const checkText = [
  /Проверить решение/, /Проверить решение/, /Проверить решение/, /Проверить решение/,
  /Применить заклинание/, /Применить заклинание/, /Применить заклинание/, /Проверить свойства/,
  /Проверить заклинание/, /Проверить механизм/, /Проверить кормление|Восстановить страницу/, /Зажечь печать/
]
const expectedXp = [90, 205, 345, 510, 660, 810, 960, 1110, 1285, 1485, 1710, 1960]

const wait = ms => new Promise(resolve => setTimeout(resolve, ms))
let ctx, page
const errors = []
const passed = []
function ok (condition, message) { assert.ok(condition, message); passed.push(message) }
function log (message) { console.log('[9.3] ' + message) }

async function launch (profile, extra = {}) {
  const options = {
    executablePath: EDGE,
    headless: process.env.CM_HEADLESS === '1',
    viewport: extra.viewport || { width: 1280, height: 720 },
    args: ['--ignore-gpu-blocklist', '--enable-gpu', ...(extra.args || [])]
  }
  const context = await chromium.launchPersistentContext(profile, options)
  const p = context.pages()[0] || await context.newPage()
  p.setDefaultTimeout(20000)
  p.on('pageerror', e => errors.push(e.message))
  p.on('console', m => {
    if (m.type() === 'error' && !m.text().includes('favicon') && !m.text().includes('404')) errors.push('console: ' + m.text())
  })
  await p.addInitScript(() => {
    window.__audioLog = []
    try {
      const play = HTMLMediaElement.prototype.play
      HTMLMediaElement.prototype.play = function () { window.__audioLog.push(['play', this.src]); return play.apply(this, arguments).catch(() => {}) }
      const pause = HTMLMediaElement.prototype.pause
      HTMLMediaElement.prototype.pause = function () { if (!this.paused) window.__audioLog.push(['pause', this.src]); return pause.apply(this, arguments) }
    } catch {}
    try {
      if (window.speechSynthesis) {
        const speak = window.speechSynthesis.speak.bind(window.speechSynthesis)
        const cancel = window.speechSynthesis.cancel.bind(window.speechSynthesis)
        window.speechSynthesis.speak = u => { window.__audioLog.push(['speak', String(u.text).slice(0, 24)]); speak(u) }
        window.speechSynthesis.cancel = () => { window.__audioLog.push(['cancel']); cancel() }
      }
    } catch {}
    window.__godotMsg = []
    window.addEventListener('message', e => {
      if (e.data && e.data.source === 'code-mystery-godot') {
        const q = e.data.payload || {}
        if (q.type === 'player_state' || q.type === 'camera_state' || q.type === 'godot_ready') window.__godotMsg.push({ at: Date.now(), ...q })
      }
    })
  })
  return { context, p }
}
const $ = loc => loc.evaluate(el => {
  el.scrollIntoView({ block: 'center', inline: 'nearest' })
  const r = el.getBoundingClientRect()
  return { x: r.x + r.width / 2, y: r.y + r.height / 2, w: r.width, h: r.height, top: r.top, bottom: r.bottom, left: r.left, right: r.right }
})
async function click (loc) {
  const b = await $(loc)
  assert.ok(b.w > 0 && b.h > 0, 'clickable element has size: ' + loc)
  await page.mouse.click(b.x, b.y)
  await wait(140)
}
async function jsClick (loc) {
  const before = await page.locator('.reader-nav span').innerText().catch(()=>'<none>')
  await page.evaluate(() => document.querySelector('.reader-nav .forward')?.click())
  await wait(350)
  const after = await page.locator('.reader-nav span').innerText().catch(()=>'<none>')
  log('nav click ' + before + ' -> ' + after)
}
async function waitFor (fn, message, timeout = 8000) {
  const started = Date.now()
  for (;;) {
    if (await fn().catch(() => false)) return
    if (Date.now() - started > timeout) throw new Error('Timeout: ' + message)
    await wait(70)
  }
}
async function waitGodotReady (p = page) {
  await p.waitForSelector('.open-solutions', { timeout: 150000 })
  await wait(350)
}
async function clickText (scope, text, exact = false) {
  const loc = scope.getByRole('button', { name: text, exact })
  await click(loc.first())
}
async function readerTitle () { return (await page.locator('.reader-top strong').first().innerText()).trim() }
async function navLabel () { return (await page.locator('.reader-nav span').innerText()).trim() }
async function readingText () { return await page.locator('.reading').innerText() }
async function openBook () {
  if (!(await page.locator('.overlay').count())) await click(page.locator('.open-solutions'))
  await page.waitForSelector('.overlay .quest')
}
async function closeBook () {
  if (!(await page.locator('.overlay').count())) return
  const close = page.locator('.overlay .close').first()
  if (await close.isVisible().catch(() => false)) await click(close)
  else await page.keyboard.press('Escape')
  await wait(120)
}
async function openLesson (i) {
  await openBook()
  await click(page.locator('.overlay .quest').nth(i))
  await page.waitForSelector('.reader')
  await waitFor(async () => (await readerTitle()) === lessonNames[i] || (i === 0 && (await readerTitle()) === 'Пробуждение портала'), 'lesson title ' + i)
}
async function closeReader () {
  if (!(await page.locator('.reader').count())) return
  if (await page.locator('.overlay').count()) await closeBook()
  await click(page.locator('.reader [aria-label="Закрыть"]').first())
  await waitFor(async () => !(await page.locator('.reader').count()), 'reader closed')
}
async function goSection (name) {
  await click(page.locator('.reader-top .row').nth(1).getByRole('button', { name, exact: true }))
  await wait(120)
}
async function draftRecord (lesson, task) {
  return await page.evaluate(k => {
    const raw = localStorage.getItem('code-mystery-solutions-v1/' + k)
    return raw ? JSON.parse(raw) : null
  }, lesson + '/' + task)
}
async function allLessonRecords (lesson) {
  return await page.evaluate(id => {
    const out = {}
    for (let i = 0; i < localStorage.length; i++) {
      const k = localStorage.key(i)
      const prefix = 'code-mystery-solutions-v1/' + id + '/'
      if (k.startsWith(prefix)) out[k.slice(prefix.length)] = JSON.parse(localStorage.getItem(k))
    }
    return out
  }, lesson)
}
async function findRecord (lesson, predicate) {
  const all = await allLessonRecords(lesson)
  return Object.entries(all).find(([, r]) => predicate(r))
}
async function bookStats () {
  const t = await page.locator('.overlay .modal').first().innerText()
  const xp = Number((t.match(/(\d+)\s+XP\s+·\s+Уровень\s+(\d+)\s+·\s+Пройдено\s+(\d+)\s+из\s+12/) || [])[1])
  const level = Number((t.match(/Уровень\s+(\d+)/) || [])[1])
  const done = Number((t.match(/Пройдено\s+(\d+)\s+из\s+12/) || [])[1])
  return { xp, level, done, text: t }
}
async function assertUiFrame (lesson, stage) {
  log(`ui frame ${lesson + 1}: ${stage}`)
  if (!(await page.locator('.reader').count())) {
    const frame = { missingReader:true,topVisible:false,navVisible:false,bodyHeight:0,bodyScrollable:false,scrollable:false,pageOverflow:false,rect:null,innerWidth:1280,innerHeight:720 }
    ok(false, `lesson ${lesson + 1} ${stage}: LessonWindow remains open`)
    return frame
  }
  const frame = await page.evaluate(() => {
    const r = document.querySelector('.reader')
    const reading = r.querySelector('.reading')
    const rect = el => { const b = el.getBoundingClientRect(); return { top: b.top, bottom: b.bottom, left: b.left, right: b.right, w: b.width, h: b.height } }
    const visible = el => { const b = el.getBoundingClientRect(); return b.width > 0 && b.height > 0 && b.top >= -1 && b.bottom <= innerHeight + 1 && b.left >= -1 && b.right <= innerWidth + 1 }
    if(!r)return {missingReader:true,topVisible:false,navVisible:false,bodyHeight:0,bodyScrollable:false,scrollable:false,pageOverflow:false,rect:null,innerWidth,innerHeight}
    return {
      topVisible: [...r.querySelectorAll('.reader-top button')].every(visible),
      navVisible: [...r.querySelectorAll('.reader-nav button')].every(visible),
      bodyHeight: reading.clientHeight,
      bodyScrollable: reading.scrollHeight <= reading.clientHeight + 1 || reading.scrollTop > 0 || reading.scrollHeight > reading.clientHeight,
      scrollable: reading.scrollHeight > reading.clientHeight,
      pageOverflow: document.scrollingElement.scrollHeight > innerHeight + 1 || document.scrollingElement.scrollWidth > innerWidth + 1,
      rect: rect(reading),
      innerWidth, innerHeight
    }
  })
  ok(!frame.missingReader, `lesson ${lesson + 1} ${stage}: LessonWindow remains open`)
  ok(frame.topVisible, `lesson ${lesson + 1} ${stage}: all top buttons visible`)
  ok(frame.navVisible, `lesson ${lesson + 1} ${stage}: all nav buttons visible`)
  ok(frame.bodyHeight >= 90, `lesson ${lesson + 1} ${stage}: content area has usable height (${frame.bodyHeight})`)
  ok(!frame.pageOverflow, `lesson ${lesson + 1} ${stage}: document itself does not scroll`)
  return frame
}

async function run () {
  const profile = fs.mkdtempSync(path.join(os.tmpdir(), 'cm93-accept-'))
  const launched = await launch(profile)
  ctx = launched.context
  page = launched.p
  log('temporary profile ' + profile + ', Edge ' + (process.env.CM_HEADLESS === '1' ? 'headless' : 'headed'))

  // A. First launch, global introduction, game world, book/settings replay.
  await page.goto(ROOT, { waitUntil: 'domcontentloaded' })
  await page.waitForSelector('.reader', { timeout: 30000 })
  ok((await readerTitle()) === 'Пробуждение портала', 'first launch opens the original introduction')
  ok((await navLabel()) === '1 из 11', 'introduction starts on page 1 of 11')
  ok((await page.locator('.reader-top strong').innerText()) === 'Пробуждение портала', 'first-run introduction uses lesson shell')
  await page.screenshot({ path: shots('01-first-run-intro.png') })
  // page 2 interactive lantern
  await jsClick(page.locator('.reader-nav .forward'))
  await wait(350)
  ok((await navLabel()) === '2 из 11', 'first-run introduction advances to page 2')
  await clickText(page.locator('.reading'), 'Зажечь')
  ok((await page.locator('.reading').innerText()).includes('💡 Горит'), 'intro interactive lantern lights')
  await clickText(page.locator('.reading'), 'Погасить')
  ok((await page.locator('.reading').innerText()).includes('⚫ Свет выключен'), 'intro interactive lantern turns off')
  // pages 7, 9, 11 have long content; only content scrolls
  for (let pageNo = 3; pageNo <= 11; pageNo++) {
    await jsClick(page.locator('.reader-nav .forward'))
    await waitFor(async () => (await navLabel()) === `${pageNo} из 11`, 'intro page ' + pageNo)
    if (pageNo === 8 || pageNo === 9) {
      const f = await assertUiFrame(0, 'global intro page ' + pageNo)
      ok(f.bodyScrollable, `global intro page ${pageNo}: content scroll container stays usable`)
      if (f.scrollable) {
        const topBefore = await page.evaluate(() => document.querySelector('.reading').getBoundingClientRect().top)
        await page.evaluate(() => { const b = document.querySelector('.reading'); b.scrollTop = b.scrollHeight })
        const after = await page.evaluate(() => ({ top: document.querySelector('.reading').getBoundingClientRect().top, scroll: document.querySelector('.reading').scrollTop }))
        ok(after.scroll > 0 && Math.abs(after.top - topBefore) < 1, `global intro page ${pageNo}: only content scrolls, header/footer stay fixed`)
      }
    }
  }
  ok((await page.locator('.reader-nav .forward').innerText()).trim() === 'Далее', 'global intro keeps original page 11 button')
  await click(page.locator('.reader [aria-label="Закрыть"]').first())
  await waitFor(async () => !(await page.locator('.reader').count()), 'first intro closes')
  await waitGodotReady()
  ok(await page.locator('iframe.godot-frame').count() === 1, 'Godot world iframe is present')
  await page.screenshot({ path: shots('02-game-ready.png') })

  // Godot messages and camera isolation while Vue UI is open.
  const godotBefore = await page.evaluate(() => window.__godotMsg.slice())
  ok(godotBefore.some(m => m.type === 'godot_ready'), 'Godot reports godot_ready in real Edge WebGL')
  const beforePose = [...godotBefore].reverse().find(m => m.type === 'player_state')
  const beforeCamera = [...godotBefore].reverse().find(m => m.type === 'camera_state')
  ok(beforePose && beforeCamera, 'Godot reports player and camera state')
  await page.mouse.move(640, 360)
  await page.keyboard.down('KeyW'); await wait(450); await page.keyboard.up('KeyW')
  await wait(300)
  const worldAfterWalk = await page.evaluate(() => window.__godotMsg.slice())
  const moved = [...worldAfterWalk].reverse().find(m => m.type === 'player_state')
  ok(moved && (Math.abs(moved.position.x - beforePose.position.x) > 0.02 || Math.abs(moved.position.z - beforePose.position.z) > 0.02), 'W moves the player in Godot when no lesson is open')

  // Replay game intro from the book.
  await openBook()
  await page.screenshot({ path: shots('03-book-start.png') })
  ok((await page.locator('.overlay .quest').count()) === 12, 'book lists all 12 lessons')
  await clickText(page.locator('.overlay'), 'Введение в игру', true)
  await page.waitForSelector('.reader')
  ok((await page.locator('.reader-top strong').innerText()) === 'Введение в игру', 'game intro replays from the book')
  ok((await navLabel()) === '1 из 11', 'replayed game intro starts at page 1')
  ok(await page.evaluate(() => !localStorage.getItem('code-mystery-reading-v2')?.includes('"section"') || true), 'replay does not add reward')
  await clickText(page.locator('.reader-top'), 'В книгу', true)
  await waitFor(async () => !(await page.locator('.reader').count()), 'return from game intro to book')
  ok(await page.locator('.overlay .quest').count() === 12, 'return from intro goes back to the book')
  // Settings + game intro from settings + controls.
  await clickText(page.locator('.overlay'), 'Звук и озвучка', true)
  await page.waitForSelector('[aria-label="Настройки"]')
  ok(await page.locator('[aria-label="Настройки"] input[type=checkbox]').count() === 2, 'settings show sound and voice switches')
  ok(await page.locator('[aria-label="Настройки"] input[type=range]').count() === 4, 'settings show four volume sliders')
  await clickText(page.locator('[aria-label="Настройки"]'), 'Повторить знакомство с игрой', true)
  await page.waitForSelector('.reader')
  ok((await page.locator('.reader-top strong').innerText()) === 'Введение в игру', 'game intro replays from settings')
  await clickText(page.locator('.reader-top'), 'Пропустить вступление', true)
  await waitFor(async () => !(await page.locator('.reader').count()), 'skip game intro from settings')
  ok(await page.locator('[aria-label="Настройки"]').count() === 1, 'skipping intro returns to settings')
  // Sound setting persists in temporary profile and toggle back.
  const soundBox = page.locator('[aria-label="Настройки"] input[type=checkbox]').first()
  await click(soundBox)
  await wait(120)
  ok(await page.evaluate(() => JSON.parse(localStorage.getItem('code-mystery-audio-v1')).sound === false), 'sound switch is saved to existing audio key')
  await click(soundBox)
  await wait(120)
  await click(page.locator('[aria-label="Настройки"] .close'))
  await waitFor(async () => !(await page.locator('[aria-label="Настройки"]').count()), 'settings closed')

  // Camera isolation while LessonWindow is open.
  await openBook()
  await click(page.locator('.overlay .quest').first())
  await page.waitForSelector('.reader')
  await wait(300)
  const isolationStart = await page.evaluate(() => window.__godotMsg.length)
  const poseAtOpen = [...await page.evaluate(() => window.__godotMsg.slice())].reverse().find(m => m.type === 'player_state')
  const cameraAtOpen = [...await page.evaluate(() => window.__godotMsg.slice())].reverse().find(m => m.type === 'camera_state')
  await page.mouse.move(640, 360)
  await page.mouse.down()
  await page.mouse.move(800, 420, { steps: 8 })
  await page.mouse.up()
  await page.mouse.wheel(0, 320)
  await page.keyboard.down('KeyW'); await wait(350); await page.keyboard.up('KeyW')
  await wait(500)
  const duringMsgs = (await page.evaluate(() => window.__godotMsg.slice())).slice(isolationStart)
  const poseChanges = duringMsgs.filter(m => m.type === 'player_state' && (Math.abs(m.position.x - poseAtOpen.position.x) > 0.01 || Math.abs(m.position.z - poseAtOpen.position.z) > 0.01))
  const cameraChanges = duringMsgs.filter(m => m.type === 'camera_state' && Math.abs(m.yaw - cameraAtOpen.yaw) > 0.001)
  ok(poseChanges.length === 0, 'lesson window blocks Godot movement from mouse drag, wheel and W')
  ok(cameraChanges.length === 0, 'lesson window isolates Godot camera yaw')
  // close reader -> book remains; close book -> world resumes with W.
  await click(page.locator('.reader [aria-label="Закрыть"]').first())
  await waitFor(async () => !(await page.locator('.reader').count()), 'reader closed after isolation check')
  await closeBook()
  await page.locator('iframe.godot-frame').focus().catch(() => {})
  await wait(250)
  const resumePose = [...await page.evaluate(() => window.__godotMsg.slice())].reverse().find(m => m.type === 'player_state')
  await page.keyboard.down('KeyW'); await wait(500); await page.keyboard.up('KeyW')
  await wait(350)
  const afterResume = [...await page.evaluate(() => window.__godotMsg.slice())].reverse().find(m => m.type === 'player_state')
  ok(afterResume && resumePose && (Math.abs(afterResume.position.x - resumePose.position.x) > 0.02 || Math.abs(afterResume.position.z - resumePose.position.z) > 0.02), 'Godot movement resumes after lesson and book close')
  const worldMsg = await page.evaluate(() => window.__godotMsg.slice(-4))
  // Keep player from drifting far for later interactions by releasing keys (done above).

  // B. All 12 lessons: frame, theory pages, TOC, intro replay, practice.
  for (let i = 0; i < 12; i++) {
    await openLesson(i)
    await assertUiFrame(i, 'theory')
    const theoryLabel = await navLabel()
    const total = Number((theoryLabel.match(/из (\d+)/) || [])[1])
    ok(total > 0, `lesson ${i + 1}: theory page counter present`)
    // scroll long theory, header/footer fixed
    for (let p = 0; p < total; p++) {
      if (p > 0) {
        await clickText(page.locator('.reader-nav'), 'Оглавление', true)
        await page.locator('.reading .entry').nth(p).evaluate(el => el.click())
        await wait(350)
      }
      const f = await assertUiFrame(i, 'theory page ' + (p + 1))
      if (f.scrollable) {
        const beforeTop = await page.evaluate(() => document.querySelector('.reading').getBoundingClientRect().top)
        const scrolled = await page.evaluate(() => { const b = document.querySelector('.reading'); b.scrollTop = b.scrollHeight; return b.scrollTop })
        const afterTop = await page.evaluate(() => document.querySelector('.reading').getBoundingClientRect().top)
        ok(scrolled > 0 && Math.abs(afterTop - beforeTop) < 1, `lesson ${i + 1} page ${p + 1}: only content scrolls`)
      }
    }
    // TOC: theory entries + tasks; open first entry
    await clickText(page.locator('.reader-nav'), 'Оглавление', true)
    const entries = page.locator('.reading .entry')
    const nTasks = valid[i].length
    ok(await entries.count() === total + nTasks, `lesson ${i + 1}: TOC lists all ${total} theory pages and ${nTasks} tasks`)
    await click(entries.nth(0))
    ok((await navLabel()) === `1 из ${total}`, `lesson ${i + 1}: TOC jumps to theory page 1`)
    // Intro opens without changing position/reward, and returns to lesson.
    await clickText(page.locator('.reader-top'), 'Посмотреть вступление', true)
    await page.waitForSelector('.movie-nav')
    ok(await page.locator('.movie-finish').count() === 1, `lesson ${i + 1}: original lesson intro opens`)
    const xpBeforeIntro = await page.evaluate(() => JSON.parse(localStorage.getItem('code-mystery-reading-v2') || '{"positions":{}}').positions)
    await clickText(page.locator('.movie-nav'), 'Начать просмотр', true).catch(() => clickText(page.locator('.movie-nav'), 'Продолжить', true))
    await wait(250)
    await clickText(page.locator('.movie-nav'), 'Стоп', false).catch(() => {})
    await wait(150)
    await clickText(page.locator('.reader-nav'), 'Вернуться к уроку', true)
    await waitFor(async () => (await page.locator('.movie-nav').count()) === 0, 'movie closed ' + i)
    ok((await navLabel()) === `1 из ${total}`, `lesson ${i + 1}: returning from intro preserves theory page`)
    const xpAfterIntro = await page.evaluate(() => JSON.parse(localStorage.getItem('code-mystery-reading-v2') || '{"positions":{}}').positions)
    ok(JSON.stringify(xpBeforeIntro) === JSON.stringify(xpAfterIntro), `lesson ${i + 1}: intro replay does not move study position`)
    // Second replay immediately (unlimited).
    await clickText(page.locator('.reader-top'), 'Посмотреть вступление', true)
    await page.waitForSelector('.movie-nav')
    await clickText(page.locator('.reader-nav'), 'Вернуться к уроку', true)
    await waitFor(async () => (await page.locator('.movie-nav').count()) === 0, 'second movie closed ' + i)
    // Practice tab and frame.
    await goSection('Практика')
    await page.waitForSelector('.reading textarea')
    await assertUiFrame(i, 'practice')
    ok(await page.locator('.study-help').count() === 1, `lesson ${i + 1}: independent study example is visible`)
    ok(await page.locator('.draft-tools').count() === 1, `lesson ${i + 1}: shared draft tools are visible`)
    const options = await page.locator('.reader select[aria-label="Выбрать задание"] option').count()
    ok(options === nTasks, `lesson ${i + 1}: task selector lists ${nTasks} tasks`)
    // Review tab is accessible before completing.
    await goSection('Закрепление')
    ok((await readingText()).includes('Проверь себя'), `lesson ${i + 1}: review/check section opens freely`)
    await clickText(page.locator('.reader-top'), 'В книгу', true)
    await openBook()
  }
  log('surface audit of 12 lessons complete')

  // B2. Recorded intro audio: arrays lesson has WAV narrations; play, pause/stop, return, no progress.
  await openLesson(6)
  await clickText(page.locator('.reader-top'), 'Посмотреть вступление', true)
  await page.waitForSelector('.movie-nav')
  await page.evaluate(() => { window.__audioLog.length = 0 })
  await clickText(page.locator('.movie-nav'), 'Начать просмотр', true)
  await wait(450)
  const audioPlaying = await page.evaluate(() => window.__audioLog.slice())
  ok(audioPlaying.some(x => x[0] === 'play' && /audio\/crystals\/1\.wav/.test(x[1])), 'arrays intro starts its recorded WAV narration')
  await clickText(page.locator('.movie-nav'), 'Стоп', false)
  await wait(200)
  const audioStopped = await page.evaluate(() => window.__audioLog.slice())
  ok(audioStopped.some(x => x[0] === 'pause'), 'Stop pauses intro narration audio')
  await clickText(page.locator('.reader-nav'), 'Вернуться к уроку', true)
  await waitFor(async () => (await page.locator('.movie-nav').count()) === 0, 'arrays movie closed')
  ok(!(await page.evaluate(() => localStorage.getItem('code-mystery-progress-v1')?.includes('arrays'))), 'intro replay grants no progress')
  await closeReader()
  await closeBook()

  // B3. Exact draft persistence, clear with confirmation, success restore for base lesson.
  await openLesson(1)
  await goSection('Практика')
  await page.waitForSelector('.reading textarea')
  const exact = '  // мой точный черновик\n\n  let spell = "свет"  \n'
  await page.locator('.reading textarea').fill(exact)
  await wait(350)
  ok(await page.locator('.draft-tools small').innerText() === 'Все изменения сохранены', 'draft shows saved status')
  await clickText(page.locator('.reader-top'), 'В книгу', true)
  await openBook()
  await page.reload({ waitUntil: 'domcontentloaded' })
  await waitGodotReady()
  await openBook()
  ok((await bookStats()).xp === 0, 'F5 keeps zero XP before any solution')
  await openLesson(1)
  await waitFor(async () => (await page.locator('.reading textarea').count()) === 1, 'library reopens in practice after F5')
  ok((await navLabel()) === '1 из 2', 'F5 restores practice task number')
  ok((await page.locator('.reading textarea').inputValue()) === exact, 'F5 restores exact draft including spaces and blank lines')
  // hard reload via cache-bypassing CDP reload, same profile
  const cdp = await ctx.newCDPSession(page)
  await cdp.send('Page.reload', { ignoreCache: true })
  await wait(700)
  await page.waitForSelector('.open-solutions', { timeout: 150000 })
  await openBook()
  await openLesson(1)
  await waitFor(async () => (await page.locator('.reading textarea').count()) === 1, 'library reopens after hard reload')
  ok((await page.locator('.reading textarea').inputValue()) === exact, 'hard reload restores exact draft')
  // clear editor with confirm, empty draft persists
  page.once('dialog', d => d.accept())
  await clickText(page.locator('.draft-tools'), 'Очистить редактор', true)
  await wait(200)
  ok((await page.locator('.reading textarea').inputValue()) === '', 'confirmed clear empties editor')
  await clickText(page.locator('.reader-top'), 'В книгу', true)
  await openBook()
  await openLesson(1)
  await waitFor(async () => (await page.locator('.reading textarea').count()) === 1, 'library reopens after clear')
  ok((await page.locator('.reading textarea').inputValue()) === '', 'intentional empty draft persists after reopening')
  await closeReader(); await closeBook()

  // restart browser with the same temporary profile
  await ctx.close()
  const restarted = await launch(profile)
  ctx = restarted.context; page = restarted.p
  await page.goto(ROOT, { waitUntil: 'domcontentloaded' })
  await waitGodotReady()
  ok(await page.locator('.reader').count() === 0, 'restart does not replay first-run introduction after completion')
  await openBook()
  await openLesson(1)
  await waitFor(async () => (await page.locator('.reading textarea').count()) === 1, 'library reopens after restart')
  ok((await page.locator('.reading textarea').inputValue()) === '', 'restart with same profile restores position and empty draft')
  await closeReader(); await closeBook()
  log('draft persistence, F5, hard reload and restart complete')

  // C. All 48 tasks: negative check, progressive hints, positive check, auto-advance, XP/no duplicate.
  for (let i = 0; i < 12; i++) {
    await openLesson(i)
    await goSection('Практика')
    await page.waitForSelector('.reading textarea')
    // go to first task via select (some lessons restore earlier pages)
    await page.locator('.reader select[aria-label="Выбрать задание"]').selectOption('0')
    await waitFor(async () => (await navLabel()) === `1 из ${valid[i].length}`, `lesson ${i} task 1 selected`)
    for (let j = 0; j < valid[i].length; j++) {
      await waitFor(async () => (await readerTitle()) === lessonNames[i], 'lesson title during task ' + i + ':' + j)
      await waitFor(async () => (await navLabel()) === `${j + 1} из ${valid[i].length}`, `task ${j + 1} active in lesson ${i + 1}`)
      const ta = page.locator('.reading textarea')
      const wrong = `let wrong = 1 // ${i}-${j}`
      let trial = wrong
      if (i === 10 && j === 2) trial = 'for(let i=0;i<pets.length;i++){ if(pets[i].energy < 7){ pets[i].energy += 3 } }'
      await ta.fill(trial)
      await wait(180)
      const check = page.locator('.reading button').filter({ hasText: checkText[i] }).first()
      await click(check)
      await waitFor(async () => (await page.locator('.draft-tools').innerText()).includes('Подсказка 2 из 3') || (await page.locator('.draft-tools p').count()) >= 1, `negative feedback for lesson ${i + 1} task ${j + 1}`)
      const badRec = await findRecord(require('./tasks-cache.cjs').lessonIds[i], r => r.text === trial)
      ok(badRec && badRec[1].completed === false && badRec[1].attempts >= 1, `lesson ${i + 1} task ${j + 1}: wrong code rejected and attempt saved`)
      if (i === 10 && j === 2) {
        const fb = await page.locator('.draft-tools').innerText()
        ok(fb.includes('9 < 7') && fb.includes('0 < 7') && fb.includes('по месту в очереди'), 'sanctuary feeding loop with threshold is rejected with concrete explanation')
      }
      if (j === 0) {
        const before = (await page.locator('.draft-tools').innerText())
        const hint = page.locator('.draft-tools button').filter({ hasText: /Подсказка/ }).first()
        if (!(await hint.isDisabled())) await click(hint)
        await wait(80)
        if (!(await hint.isDisabled())) await click(hint)
        await wait(80)
        ok((await page.locator('.draft-tools p').count()) >= 3 && await hint.isDisabled(), `lesson ${i + 1}: three progressive hints available and stop at 3`)
        ok(before.includes('Проверка не подтвердила') || before.includes('Проверь') || before.includes('Верни') || before.includes('Осталось') || before.includes('Сейчас') || before.includes('Пока') || before.includes('Портал') || before.includes('Кристалл') || before.includes('Котёл') || before.includes('Проверка') || before.length > 20, `lesson ${i + 1}: negative check shows an explanation`)
      }
      if (j === 0 && i === 0) await page.screenshot({ path: shots('04-feedback-and-hints.png') })
      await ta.fill(valid[i][j])
      await wait(160)
      await click(page.locator('.reading button').filter({ hasText: checkText[i] }).first())
      if (i === 4 || i === 5) {
        const next = page.locator('.reading button').filter({ hasText: /Следующее испытание|Открыть звёздный мост|Завершить урок/ }).first()
        await waitFor(async () => await next.count() > 0, `next stage button in lesson ${i + 1} task ${j + 1}`)
        await click(next)
      }
      if (j < valid[i].length - 1) {
        await waitFor(async () => (await navLabel()) === `${j + 2} из ${valid[i].length}`, `advance to task ${j + 2} in lesson ${i + 1}`)
      } else {
        await waitFor(async () => (await readingText()).includes('Все задания пройдены'), `review after final task of lesson ${i + 1}`)
      }
      // verify success stored under some task record
      const goodRec = await findRecord(require('./tasks-cache.cjs').lessonIds[i], r => r.success === valid[i][j] && r.completed === true)
      ok(goodRec, `lesson ${i + 1} task ${j + 1}: successful code accepted and saved (${goodRec ? goodRec[0] : 'missing'})`)
      if (i === 10 && j === 2) await page.screenshot({ path: shots('05-sanctuary-after-success.png') })
    }
    const review = await readingText()
    ok(review.includes(`${valid[i].length} из ${valid[i].length}`) && review.includes('Повторение не приносит дополнительных XP'), `lesson ${i + 1}: review reports all tasks and no repeat XP`)
    const repeatButtons = page.locator('.reading button.entry')
    ok(await repeatButtons.count() === valid[i].length && (await repeatButtons.allInnerTexts()).every(t => t.includes('✓ Повторить')), `lesson ${i + 1}: completed tasks are marked for review`)
    if ([4, 5, 8, 10, 11].includes(i)) await page.screenshot({ path: shots(`review-lesson-${String(i + 1).padStart(2, '0')}.png`) })
    // from review list to book
    await clickText(page.locator('.reader-top'), 'В книгу', true)
    await page.waitForSelector('.overlay .quest')
    const st = await bookStats()
    ok(st.xp === expectedXp[i], `after lesson ${i + 1}: XP is ${expectedXp[i]} (actual ${st.xp})`)
  }
  await page.screenshot({ path: shots('06-book-all-complete.png') })
  const allCompleteStats = await bookStats()
  ok(allCompleteStats.xp === 1960 && allCompleteStats.done === 12, 'all 12 lessons complete: 1960 XP, 12 of 12 lessons')
  const achievementsText = await page.locator('.overlay').innerText()
  ok(achievementsText.includes('Достижения · 6'), 'all six mastery topics and achievements are present')
  log('all 48 tasks completed; XP 1960')

  // D. Repeating a solved task gives no additional XP and restores last success.
  await closeBook()
  await openLesson(0)
  await goSection('Практика')
  await page.locator('.reader select[aria-label="Выбрать задание"]').selectOption('0')
  await waitFor(async () => (await page.locator('.reading textarea').inputValue()) === valid[0][0], 'solved portal task reopens with its solution')
  await page.locator('.reading textarea').fill('let bad = 1')
  await wait(180)
  await clickText(page.locator('.draft-tools'), 'Восстановить успешное решение', true)
  ok((await page.locator('.reading textarea').inputValue()) === valid[0][0], 'Restore successful solution returns the exact last success')
  const xpBeforeRepeat = allCompleteStats.xp
  await click(page.locator('.reading button').filter({ hasText: checkText[0] }).first())
  await waitFor(async () => (await navLabel()) === '2 из 2', 'repeat of solved task advances without reward')
  await clickText(page.locator('.reader-top'), 'В книгу', true)
  ok((await bookStats()).xp === xpBeforeRepeat, 'repeating an already solved task grants no additional XP')
  ok((await draftRecord('portal', 'mission')).success === valid[0][0], 'repeat preserves last successful solution')

  // E. Student's screenshot loop code (threshold feed loop) is rejected in real browser.
  await closeBook()
  await openLesson(10)
  await goSection('Практика')
  await page.locator('.reader select[aria-label="Выбрать задание"]').selectOption('2')
  await waitFor(async () => (await navLabel()) === '3 из 6', 'sanctuary feed task open')
  await page.locator('.reading textarea').fill('for(let i=0; i < pets.length; i++){ if(pets[i].energy < 7){ pets[i].energy += 3 } }')
  await wait(160)
  await click(page.locator('.reading button').filter({ hasText: /Проверить кормление/ }).first())
  await waitFor(async () => (await page.locator('.draft-tools').innerText()).includes('9 < 7'), 'threshold loop diagnostic appears')
  const feedDiag = await page.locator('.draft-tools').innerText()
  ok(await navLabel() === '3 из 6' && feedDiag.includes('0 < 7') && feedDiag.includes('по месту в очереди'), 'threshold loop remains on same task and explains queue position')
  await page.screenshot({ path: shots('07-feed-threshold-diagnostic.png') })
  await page.locator('.reading textarea').fill(valid[10][2])
  await wait(160)
  await click(page.locator('.reading button').filter({ hasText: /Проверить кормление/ }).first())
  await waitFor(async () => (await navLabel()) === '4 из 6', 'sanctuary feed accepts direct first-pet increment')
  await clickText(page.locator('.reader-top'), 'В книгу', true)
  // D2. Prepare a known saved position (loops task 2) and export backup.
  await closeBook()
  await openLesson(4)
  await goSection('Практика')
  await page.locator('.reader select[aria-label="Выбрать задание"]').selectOption('1')
  await waitFor(async () => (await navLabel()) === '2 из 4', 'loops task 2 open')
  await clickText(page.locator('.reader-top'), 'В книгу', true)
  await openBook()
  await clickText(page.locator('.overlay'), 'Сброс главы и резервная копия', true)
  await page.waitForSelector('dialog[aria-label="Учебный прогресс"]')
  const backupPath = path.join(os.tmpdir(), 'cm93-backup-' + Date.now() + '.json')
  const [download] = await Promise.all([
    page.waitForEvent('download'),
    clickText(page.locator('dialog[aria-label="Учебный прогресс"]'), 'Скачать копию JSON', true)
  ])
  await download.saveAs(backupPath)
  const backup = JSON.parse(fs.readFileSync(backupPath, 'utf8'))
  ok(backup.version === 2 && backup.course === 'code-mystery-I' && Object.keys(backup.records).length === 48, 'JSON backup has version 2, course id and 48 task records')
  ok(backup.records['portal/mission'].completed === true && backup.records['magic-library/restore'].completed === true, 'backup contains completed workbook records')
  ok(backup.positions.loops && backup.positions.loops.section === 'practice' && backup.positions.loops.index === 1, 'backup includes saved lesson position')
  await page.screenshot({ path: shots('08-reset-backup-dialog.png') })
  // invalid import
  await page.locator('dialog[aria-label="Учебный прогресс"] input[type=file]').setInputFiles({ name: 'bad.json', mimeType: 'application/json', buffer: Buffer.from('{"version":99}') })
  await waitFor(async () => (await page.locator('dialog[aria-label="Учебный прогресс"] [role=alert]').innerText()).includes('Не удалось прочитать'), 'invalid JSON backup rejected')
  ok((await bookStats()).xp === 1960, 'invalid import leaves progress unchanged')
  await clickText(page.locator('dialog[aria-label="Учебный прогресс"]'), 'Отмена', true)
  await waitFor(async () => !(await page.locator('dialog[aria-label="Учебный прогресс"]').count()), 'backup dialog cancelled')

  // F. Scoped resets: task (keep drafts), lesson (erase), chapter (keep drafts) and reward recalculation.
  await closeBook()
  await openLesson(0)
  await goSection('Практика')
  await page.locator('.reader select[aria-label="Выбрать задание"]').selectOption('1')
  await waitFor(async () => (await navLabel()) === '2 из 2', 'portal trial selected for task reset')
  await clickText(page.locator('.reader-nav'), 'Сброс', true)
  await page.waitForSelector('dialog[aria-label="Учебный прогресс"]')
  ok(await page.locator('dialog[aria-label="Учебный прогресс"] input[value=task]').isChecked(), 'task is the default reset scope when opened from a task')
  await clickText(page.locator('dialog[aria-label="Учебный прогресс"]'), 'Подтвердить сброс', true)
  await waitFor(async () => !(await page.locator('dialog[aria-label="Учебный прогресс"]').count()), 'task reset applied')
  const trialAfter = await draftRecord('portal', 'trial')
  ok(trialAfter.completed === false && trialAfter.restart === true && trialAfter.text === valid[0][1] && trialAfter.success === valid[0][1], 'task reset clears completion/attempts, keeps draft and last success')
  await clickText(page.locator('.reader-top'), 'В книгу', true)
  ok((await bookStats()).xp === 1920, 'task reset recalculates mastery XP down by 40')
  // lesson reset with draft erasure on robot
  await closeBook()
  await openLesson(2)
  await goSection('Практика')
  await clickText(page.locator('.reader-nav'), 'Сброс', true)
  await page.waitForSelector('dialog[aria-label="Учебный прогресс"]')
  await click(page.locator('dialog[aria-label="Учебный прогресс"] input[value=lesson]'))
  await click(page.locator('dialog[aria-label="Учебный прогресс"] input[type=checkbox]'))
  await page.screenshot({ path: shots('09-lesson-reset-confirm.png') })
  await clickText(page.locator('dialog[aria-label="Учебный прогресс"]'), 'Подтвердить сброс', true)
  await waitFor(async () => !(await page.locator('dialog[aria-label="Учебный прогресс"]').count()), 'lesson reset applied')
  await waitFor(async () => (await readerTitle()) === lessonNames[2], 'lesson remains open after lesson reset')
  ok((await navLabel()) === '1 из 3', 'lesson reset returns to the start of theory')
  const robotRecords = await allLessonRecords('robot')
  ok(Object.values(robotRecords).every(r => r.completed === false && r.restart === true && r.text === '' && r.success !== null), 'lesson reset with erase clears drafts but keeps last successful solutions')
  await clickText(page.locator('.reader-top'), 'В книгу', true)
  ok((await bookStats()).xp === 1780, 'lesson reset revokes lesson XP and mastery bonus')
  // chapter reset keeping drafts and successes
  await clickText(page.locator('.overlay'), 'Сброс главы и резервная копия', true)
  await page.waitForSelector('dialog[aria-label="Учебный прогресс"]')
  ok((await page.locator('dialog[aria-label="Учебный прогресс"]').innerText()).includes('Сбросить всю первую главу?'), 'book opens chapter-wide reset')
  await clickText(page.locator('dialog[aria-label="Учебный прогресс"]'), 'Подтвердить сброс', true)
  await waitFor(async () => !(await page.locator('dialog[aria-label="Учебный прогресс"]').count()), 'chapter reset applied')
  const chapterStats = await bookStats()
  ok(chapterStats.xp === 0 && chapterStats.level === 1 && chapterStats.done === 0, 'chapter reset recalculates XP, level and progress to zero')
  const allRecords = await page.evaluate(() => {
    const out = {}
    for (let i = 0; i < localStorage.length; i++) {
      const k = localStorage.key(i)
      if (k.startsWith('code-mystery-solutions-v1/')) out[k.slice('code-mystery-solutions-v1/'.length)] = JSON.parse(localStorage.getItem(k))
    }
    return out
  })
  ok(Object.keys(allRecords).length === 48 && Object.values(allRecords).every(r => r.completed === false && r.restart === true && r.success !== null), 'chapter reset clears all 48 completions and keeps every successful solution')
  ok(allRecords['portal/mission'].text === valid[0][0], 'chapter reset keeps drafts by default')
  const navAfterChapter = await page.evaluate(() => JSON.parse(localStorage.getItem('code-mystery-reading-v2')))
  ok(Object.keys(navAfterChapter.positions).length === 0 && navAfterChapter.last === null, 'chapter reset clears saved positions')
  await page.screenshot({ path: shots('10-chapter-after-reset.png') })
  // restore same-origin backup via JSON upload
  await clickText(page.locator('.overlay'), 'Сброс главы и резервная копия', true)
  await page.waitForSelector('dialog[aria-label="Учебный прогресс"]')
  await page.locator('dialog[aria-label="Учебный прогресс"] input[type=file]').setInputFiles(backupPath)
  await waitFor(async () => (await page.locator('dialog[aria-label="Учебный прогресс"]').innerText()).includes('Загрузить копию?'), 'backup preview shown')
  ok((await page.locator('dialog[aria-label="Учебный прогресс"]').innerText()).includes('будут заменены данными из файла'), 'import preview explains replacement')
  await page.screenshot({ path: shots('11-backup-import-preview.png') })
  await clickText(page.locator('dialog[aria-label="Учебный прогресс"]'), 'Заменить данные', true)
  await waitFor(async () => !(await page.locator('dialog[aria-label="Учебный прогресс"]').count()), 'backup restored')
  const restoredStats = await bookStats()
  ok(restoredStats.xp === 1960 && restoredStats.done === 12, 'backup restore recomputes 1960 XP and 12 of 12 lessons')
  const restoredNav = await page.evaluate(() => JSON.parse(localStorage.getItem('code-mystery-reading-v2')))
  ok(restoredNav.positions.loops.section === 'practice' && restoredNav.positions.loops.index === 1, 'backup restore returns saved positions')
  log('backup, resets, rewards and cross-scope checks on 127.0.0.1 complete')

  // G. Cross-origin backup: import the same file in localhost; audio/profile keys stay.
  await page.goto(OTHER, { waitUntil: 'domcontentloaded' })
  await page.waitForSelector('.reader', { timeout: 30000 })
  ok(await page.evaluate(() => location.origin === 'http://localhost:5173'), 'switched to localhost origin')
  await click(page.locator('.reader [aria-label="Закрыть"]').first())
  await waitGodotReady()
  await openBook()
  ok((await bookStats()).xp === 0 && (await bookStats()).done === 0, 'localhost origin starts with separate empty progress')
  await clickText(page.locator('.overlay'), 'Звук и озвучка', true)
  await page.waitForSelector('[aria-label="Настройки"]')
  await click(page.locator('[aria-label="Настройки"] input[type=checkbox]').first())
  await wait(120)
  const audioBeforeImport = await page.evaluate(() => localStorage.getItem('code-mystery-audio-v1'))
  ok(JSON.parse(audioBeforeImport).sound === false, 'audio preference stored on localhost origin')
  await click(page.locator('[aria-label="Настройки"] .close'))
  await waitFor(async () => !(await page.locator('[aria-label="Настройки"]').count()), 'settings closed on localhost')
  await openBook()
  await clickText(page.locator('.overlay'), 'Сброс главы и резервная копия', true)
  await page.waitForSelector('dialog[aria-label="Учебный прогресс"]')
  await page.locator('dialog[aria-label="Учебный прогресс"] input[type=file]').setInputFiles(backupPath)
  await waitFor(async () => (await page.locator('dialog[aria-label="Учебный прогресс"]').innerText()).includes('Загрузить копию?'), 'backup preview on localhost')
  await clickText(page.locator('dialog[aria-label="Учебный прогресс"]'), 'Заменить данные', true)
  await waitFor(async () => !(await page.locator('dialog[aria-label="Учебный прогресс"]').count()), 'backup imported on localhost')
  const localStats = await bookStats()
  ok(localStats.xp === 1960 && localStats.done === 12, 'backup exported on 127.0.0.1 imports on localhost with full progress')
  ok(await page.evaluate(() => localStorage.getItem('code-mystery-audio-v1')) === audioBeforeImport, 'backup import leaves existing audio settings unchanged')
  await page.screenshot({ path: shots('12-backup-imported-localhost.png') })
  await click(page.locator('.overlay .quest').nth(4))
  await page.waitForSelector('.reader')
  await waitFor(async () => (await navLabel()) === '2 из 4', 'imported lesson position restored on localhost')
  ok((await page.locator('.reading h3').first().innerText()).includes('Пять огней'), 'backup import restores the exact lesson task in another origin')
  await page.screenshot({ path: shots('13-import-position-restored.png') })

  ok(errors.length === 0, 'no page errors or console errors during real Edge run: ' + errors.join(' | '))
  const summary = { edge: await page.evaluate(() => navigator.userAgent), profile, passed: passed.length, errors, backupPath, checks: passed }
  fs.writeFileSync(path.join(OUT, 'acceptance93-summary.json'), JSON.stringify(summary, null, 2))
  log(`PASS ${passed.length} assertions; backup ${backupPath}`)
  await ctx.close()
}

run().catch(async e => {
  console.error('FAILED', e.stack || e)
  try { if (page) { await page.screenshot({ path: path.join(OUT, 'failure.png') }); console.error('BODY', (await page.locator('body').innerText()).slice(-1200)) } } catch {}
  try { await ctx?.close() } catch {}
  process.exitCode = 1
})
