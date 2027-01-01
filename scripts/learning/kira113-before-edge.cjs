const {chromium}=require('playwright-core')
const http=require('node:http'),fs=require('node:fs'),os=require('node:os'),path=require('node:path')
const ROOT=path.resolve(__dirname,'../../public/godot')
const BACKUP=path.resolve('C:/Users/gospe/AppData/Local/Temp/opencode/kira113-pre-export')
const OUT=path.resolve(__dirname,'../../docs/graphics/kira-quality-11.3')
const mime={'.html':'text/html','.js':'text/javascript','.wasm':'application/wasm','.pck':'application/octet-stream','.png':'image/png','.ico':'image/x-icon'}
;(async()=>{
 const server=http.createServer((req,res)=>{
  const clean=decodeURIComponent(new URL(req.url,'http://localhost').pathname).replace(/^\/+/, '')||'index.html'
  const file=clean==='index.html'?path.join(BACKUP,'index.html'):clean==='index.pck'?path.join(BACKUP,'index.pck'):path.join(ROOT,clean)
  if(!file.startsWith(ROOT)&&!file.startsWith(BACKUP)){res.writeHead(403).end();return}
  fs.readFile(file,(err,data)=>{if(err){res.writeHead(404).end();return}res.writeHead(200,{'Content-Type':mime[path.extname(file)]||'application/octet-stream','Cache-Control':'no-store'});res.end(data)})
 })
 await new Promise(resolve=>server.listen(5182,'127.0.0.1',resolve))
 const profile=fs.mkdtempSync(path.join(os.tmpdir(),'cm-kira113-before-'))
 const ctx=await chromium.launchPersistentContext(profile,{executablePath:'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe',headless:false,viewport:{width:1280,height:720},args:['--enable-gpu','--ignore-gpu-blocklist']})
 const page=ctx.pages()[0]||await ctx.newPage();const errors=[]
 page.on('pageerror',e=>errors.push(e.message))
 page.on('console',m=>{if(m.type()==='error')errors.push(m.text())})
 await page.goto('http://127.0.0.1:5182/index.html',{waitUntil:'domcontentloaded',timeout:60000})
 await page.waitForSelector('#canvas',{timeout:30000})
 await page.waitForTimeout(65000)
 await page.screenshot({path:path.join(OUT,'00-before-kira-face-edge.png')})
 await page.mouse.move(640,390);await page.mouse.down();await page.mouse.move(1000,390,{steps:20});await page.mouse.up();await page.waitForTimeout(160)
 await page.mouse.move(450,390);await page.mouse.down();await page.mouse.move(820,390,{steps:20});await page.mouse.up();await page.waitForTimeout(160)
 await page.mouse.move(360,390);await page.mouse.down();await page.mouse.move(940,390,{steps:24});await page.mouse.up();await page.waitForTimeout(800)
 await page.screenshot({path:path.join(OUT,'00-before-kira-face-close-edge.png')})
 console.log(JSON.stringify({profile,origin:'before-export PCK served from temp backup',errors},null,2))
 await ctx.close();await new Promise(resolve=>server.close(resolve))
})().catch(e=>{console.error(e);process.exit(1)})
