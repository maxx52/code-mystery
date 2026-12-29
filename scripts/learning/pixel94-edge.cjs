const {chromium}=require('playwright-core')
const fs=require('node:fs'),os=require('node:os'),path=require('node:path')
const EDGE='C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe'
const OUT=path.resolve(__dirname,'../../docs/learning/learning-quality-9.4')
fs.mkdirSync(OUT,{recursive:true})

;(async()=>{
 const profile=fs.mkdtempSync(path.join(os.tmpdir(),'cm94-pixel-'))
 const ctx=await chromium.launchPersistentContext(profile,{executablePath:EDGE,headless:false,viewport:{width:1280,height:720},args:['--enable-unsafe-swiftshader','--use-angle=swiftshader','--ignore-gpu-blocklist','--enable-gpu']})
 const page=ctx.pages()[0]||await ctx.newPage();const errors=[]
 page.setDefaultTimeout(30000)
 page.on('pageerror',e=>errors.push(e.message))
 await page.goto('http://127.0.0.1:5173/',{waitUntil:'domcontentloaded'})
 await Promise.race([
  page.waitForSelector('.reader',{timeout:30000}).catch(()=>null),
  page.waitForSelector('.open-solutions',{timeout:30000}).catch(()=>null)
 ])
 if(await page.locator('.reader').count())await page.evaluate(()=>document.querySelector('.reader [aria-label="Закрыть"]')?.click())
 await page.waitForSelector('.open-solutions',{timeout:150000})
 await page.evaluate(()=>document.querySelector('.open-solutions').click())
 await page.waitForSelector('.overlay')
 await page.evaluate(()=>{const qs=[...document.querySelectorAll('.overlay .quest')];qs[10]?.click()})
 await page.waitForSelector('.reader')
 await page.evaluate(()=>{const b=[...document.querySelectorAll('.reader-top button')].find(b=>b.textContent.includes('Практика'));b?.click()})
 await page.waitForSelector('.reading textarea')
 await page.locator('.reading textarea').fill('for(let i=0; i < pets.length; i++){ if(pets[i].energy < 7){ pets[i].energy += 3 } }')
 await page.waitForTimeout(300)
 const button=page.locator('.draft-tools button',{hasText:'Помощь Пикселя'})
 await button.evaluate(el=>el.click())
 await page.waitForSelector('.pixel-tutor')
 await page.screenshot({path:path.join(OUT,'pixel-tutor-lesson11-1280x720.png')})

 // Analyze real Kira code. It must describe loop/members and must never insert a solution.
 await page.getByRole('button',{name:'Разбери мой код',exact:true}).evaluate(el=>el.click())
 await page.waitForTimeout(220)
 const analysis=await page.locator('.pixel-answer').innerText()
 const hasLoop=analysis.includes('цик')||analysis.includes('loop')
 const hasMember=/pets|питом|энерг|карточк/i.test(analysis)
 const noSolution=/const [a-z]+ = 7|pets\[0\]\.energy = 7|energy \+= 3/.test(analysis)

 // Error/help and level changes
 await page.getByRole('button',{name:'Где моя ошибка?',exact:true}).evaluate(el=>el.click())
 await page.getByRole('radio',{name:'Подробный разбор'}).evaluate(el=>el.click())
 await page.waitForTimeout(120)
 const levelSaved=await page.evaluate(()=>JSON.stringify(localStorage).includes('code-mystery-pixel-v1'))

 // Debugger static safe snapshot controls
 await page.getByRole('button',{name:'Запустить',exact:true}).evaluate(el=>el.click())
 await page.waitForTimeout(120)
 const snapshotVisible=await page.locator('.snapshot').count()
 await page.getByRole('button',{name:'Предыдущий шаг',exact:true}).evaluate(el=>el.click())
 await page.waitForTimeout(120)
 await page.getByRole('button',{name:'Начать заново',exact:true}).evaluate(el=>el.click())

 // Return to theory preserving draft
 await page.getByRole('button',{name:'Повторить теорию',exact:true}).evaluate(el=>el.click())
 await page.waitForTimeout(250)
 await page.evaluate(()=>{const b=[...document.querySelectorAll('.reader-top button')].find(b=>b.textContent.trim()==='Практика');b?.click()})
 await page.waitForTimeout(200)
 const draft=await page.locator('.reading textarea').inputValue()

 const resolutions=[[1024,600],[1280,720],[1366,768],[1920,1080]]
 const sizeResults=[]
 for(const [width,height] of resolutions){
  await page.setViewportSize({width,height})
  await page.waitForTimeout(160)
  const frame=await page.evaluate(()=>{
   const r=document.querySelector('.reader')?.getBoundingClientRect()
   const p=document.querySelector('.pixel-tutor')?.getBoundingClientRect()
   const editor=document.querySelector('.reading textarea')?.getBoundingClientRect()
   return {innerWidth,innerHeight,reader:r&&{left:r.left,right:r.right,top:r.top,bottom:r.bottom},panel:p&&{left:p.left,right:p.right,top:p.top,bottom:p.bottom},editor:editor&&{left:editor.left,right:editor.right,top:editor.top,bottom:editor.bottom},overflowX:document.documentElement.scrollWidth>innerWidth+1}
  })
  sizeResults.push({width,height,frame})
  await page.screenshot({path:path.join(OUT,`pixel-tutor-${width}x${height}.png`)})
 }

 await page.evaluate(()=>document.querySelector('.reader [aria-label="Закрыть"]')?.click())
 await page.waitForTimeout(300)
 await page.reload({waitUntil:'domcontentloaded'})
 await page.waitForSelector('.open-solutions',{timeout:150000})

 const result={profile,hasLoop,hasMember,noSolution,draftPreserved:draft.includes('pets.length'),levelSaved,snapshotVisible,errors,sizeResults}
 fs.writeFileSync(path.join(OUT,'pixel94-edge.json'),JSON.stringify(result,null,2))
 console.log(JSON.stringify(result,null,2))
 await ctx.close()
})().catch(e=>{console.error(e);process.exit(1)})
