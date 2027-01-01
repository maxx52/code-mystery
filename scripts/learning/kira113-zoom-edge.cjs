const {chromium}=require('playwright-core')
const fs=require('node:fs'),os=require('node:os'),path=require('node:path')
const EDGE='C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe'
const OUT=path.resolve(__dirname,'../../docs/graphics/kira-quality-11.3')
fs.mkdirSync(OUT,{recursive:true})
const zooms=[['100%',0],['125%',1.2239010857415449],['150%',2.223901085741545]]
;(async()=>{
 const results=[]
 for(const [label,value] of zooms){
  const profile=fs.mkdtempSync(path.join(os.tmpdir(),'cm-kira-zoom-edge-'))
  fs.mkdirSync(path.join(profile,'Default'),{recursive:true})
  fs.writeFileSync(path.join(profile,'Default','Preferences'),JSON.stringify({partition:{default_zoom_level:{x:value}}}))
  const ctx=await chromium.launchPersistentContext(profile,{executablePath:EDGE,headless:false,viewport:null,args:['--window-size=1280,800','--enable-gpu','--ignore-gpu-blocklist']})
  const page=ctx.pages()[0]||await ctx.newPage();const errors=[];page.setDefaultTimeout(150000)
  page.on('pageerror',e=>errors.push(e.message))
  await page.addInitScript(()=>{window.__kiraMsgs=[];addEventListener('message',e=>{if(e.data?.source==='code-mystery-godot')window.__kiraMsgs.push(e.data.payload)})})
  await page.goto('http://localhost:5173/',{waitUntil:'domcontentloaded'})
  await Promise.race([page.waitForSelector('.reader',{timeout:30000}).catch(()=>null),page.waitForSelector('.open-solutions',{timeout:30000}).catch(()=>null)])
  if(await page.locator('.reader').count())await page.evaluate(()=>document.querySelector('.reader [aria-label="Закрыть"]')?.click())
  await page.waitForSelector('.open-solutions',{timeout:150000})
  await page.waitForTimeout(1200)
  const measurement=await page.evaluate(()=>{
   const f=document.querySelector('iframe.godot-frame'),r=f.getBoundingClientRect(),c=f.contentDocument.querySelector('canvas'),b=c.getBoundingClientRect()
   return {innerWidth,innerHeight,devicePixelRatio,visualScale:visualViewport.scale,screenWidth:screen.width,iframe:{left:r.left,right:r.right,top:r.top,bottom:r.bottom,width:r.width,height:r.height},canvas:{left:b.left,right:b.right,top:b.top,bottom:b.bottom,width:b.width,height:b.height,backingWidth:c.width,backingHeight:c.height},overflowX:document.documentElement.scrollWidth>innerWidth+1,overflowY:document.documentElement.scrollHeight>innerHeight+1,hasPlayer:window.__kiraMsgs.some(m=>m.type==='player_state'),renderer:(()=>{const gl=c.getContext('webgl2')||c.getContext('webgl'),ext=gl?.getExtension('WEBGL_debug_renderer_info');return ext?gl.getParameter(ext.UNMASKED_RENDERER_WEBGL):'unavailable'})()}
  })
  const name=label.replace('%','')
  await page.screenshot({path:path.join(OUT,`zoom-${name}-edge.png`)})
  results.push({zoom:label,profile,measurement,errors})
  await ctx.close()
 }
 fs.writeFileSync(path.join(OUT,'zoom-edge-summary.json'),JSON.stringify(results,null,2))
 console.log(JSON.stringify(results,null,2))
})().catch(e=>{console.error(e);process.exit(1)})
