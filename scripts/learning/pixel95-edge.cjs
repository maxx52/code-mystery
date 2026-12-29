const {chromium}=require('playwright-core')
const fs=require('node:fs'),os=require('node:os'),path=require('node:path')
const EDGE='C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe'
const OUT=path.resolve(__dirname,'../../docs/learning/learning-quality-9.5')
fs.mkdirSync(OUT,{recursive:true})

;(async()=>{
 const profile=fs.mkdtempSync(path.join(os.tmpdir(),'cm95-challenge-'))
 const ctx=await chromium.launchPersistentContext(profile,{executablePath:EDGE,headless:false,viewport:{width:1280,height:720},args:['--enable-unsafe-swiftshader','--use-angle=swiftshader','--ignore-gpu-blocklist','--enable-gpu']})
 const page=ctx.pages()[0]||await ctx.newPage();const errors=[]
 page.setDefaultTimeout(30000)
 page.on('pageerror',e=>errors.push(e.message))
 await page.goto('http://127.0.0.1:5173/',{waitUntil:'domcontentloaded'})
 await Promise.race([page.waitForSelector('.reader',{timeout:30000}).catch(()=>null),page.waitForSelector('.open-solutions',{timeout:30000}).catch(()=>null)])
 if(await page.locator('.reader').count())await page.evaluate(()=>document.querySelector('.reader [aria-label="Закрыть"]')?.click())
 await page.waitForSelector('.open-solutions',{timeout:150000})
 await page.evaluate(()=>document.querySelector('.open-solutions').click())
 await page.waitForSelector('.overlay')
 await page.getByRole('button',{name:'Испытание хранителей Академии',exact:true}).evaluate(el=>el.click())
 await page.waitForSelector('.challenge')
 await page.screenshot({path:path.join(OUT,'challenge-intro-1280x720.png')})
 await page.getByRole('button',{name:'Начать испытание',exact:true}).evaluate(el=>el.click())
 await page.waitForSelector('#challenge-code')

 // Wrong, partial hint, then correct alternative
 await page.locator('#challenge-code').fill('let energy = "12"')
 await page.waitForTimeout(120)
 await page.getByRole('button',{name:'Проверить испытание',exact:true}).evaluate(el=>el.click())
 await page.waitForTimeout(300)
 const wrongFeedback=await page.locator('.feedback').innerText()
 await page.getByRole('button',{name:/Подсказка/}).evaluate(el=>el.click())
 await page.waitForTimeout(120)
 await page.locator('#challenge-code').fill('let запас = 12')
 await page.waitForTimeout(120)
 await page.getByRole('button',{name:'Проверить испытание',exact:true}).evaluate(el=>el.click())
 await page.waitForTimeout(300)
 const accepted=await page.locator('.feedback').innerText()

 // Shared Pixel Tutor, no solution and no editor mutation
 await page.getByRole('button',{name:'Помощь Пикселя',exact:true}).evaluate(el=>el.click())
 await page.getByRole('button',{name:'Разбери мой код',exact:true}).evaluate(el=>el.click())
 await page.waitForTimeout(180)
 const tutorText=await page.locator('.pixel-answer').innerText().catch(()=>'')
 const draftBefore=await page.locator('#challenge-code').inputValue()
 await page.getByRole('button',{name:'Приведи другой пример',exact:true}).evaluate(el=>el.click())
 await page.waitForTimeout(120)
 const draftAfter=await page.locator('#challenge-code').inputValue()

 // Next only after success
 await page.getByRole('button',{name:'Далее',exact:true}).evaluate(el=>el.click())
 await page.waitForTimeout(180)
 const task2=await page.locator('.challenge-reading h2').innerText()
 await page.locator('#challenge-code').fill('const total = steps + bonus')
 await page.getByRole('button',{name:'Проверить испытание',exact:true}).evaluate(el=>el.click())
 await page.waitForTimeout(300)

 // Reload exact draft/current page and task progress
 await page.reload({waitUntil:'domcontentloaded'})
 await Promise.race([page.waitForSelector('.open-solutions',{timeout:150000}),page.waitForSelector('.reader',{timeout:30000})])
 await page.waitForTimeout(300)
 await page.evaluate(()=>document.querySelector('.open-solutions')?.click())
 await page.waitForSelector('.overlay')
 await page.getByRole('button',{name:'Испытание хранителей Академии',exact:true}).evaluate(el=>el.click())
 await page.waitForSelector('.challenge')
 await page.waitForSelector('#challenge-code')
 const reloadedDraft=await page.locator('#challenge-code').inputValue().catch(()=>'<no practice>')

 // Reset only task, then reset whole challenge
 await page.getByRole('button',{name:'Сброс',exact:true}).evaluate(el=>el.click())
 await page.getByRole('button',{name:'Сбросить только это задание',exact:true}).evaluate(el=>el.click())
 await page.waitForTimeout(150)
 await page.getByRole('button',{name:'Сброс',exact:true}).evaluate(el=>el.click())
 await page.getByRole('button',{name:'Сбросить всё приключение',exact:true}).evaluate(el=>el.click())
 await page.waitForTimeout(150)
 const resetIntro=await page.locator('.challenge-reading h1').innerText().catch(()=>'<no intro>')

 // Responsive captures
 const sizes=[[1024,600],[1280,720],[1366,768],[1920,1080]]
 const frames=[]
 for(const [width,height] of sizes){
  await page.setViewportSize({width,height});await page.waitForTimeout(150)
  const frame=await page.evaluate(()=>{const r=document.querySelector('.challenge')?.getBoundingClientRect();return {width:innerWidth,height:innerHeight,reader:r&&{left:r.left,right:r.right,top:r.top,bottom:r.bottom},overflowX:document.documentElement.scrollWidth>innerWidth+1}})
  frames.push({width,height,frame});await page.screenshot({path:path.join(OUT,`challenge-${width}x${height}.png`)})
 }

 const result={profile,wrongFeedback,accepted,task2,draftBefore,draftAfter:tutorText?draftAfter:'',draftPreserved:draftBefore===draftAfter,reloadedDraft,resetIntro,hasTutor:/Помощь Пикселя/.test(await page.locator('.challenge').innerText()),noSolution:/const запас = 12|const total = steps \+ bonus/.test(tutorText),errors,frames}
 fs.writeFileSync(path.join(OUT,'pixel95-edge.json'),JSON.stringify(result,null,2))
 console.log(JSON.stringify(result,null,2))
 await ctx.close()
})().catch(e=>{console.error(e);process.exit(1)})
