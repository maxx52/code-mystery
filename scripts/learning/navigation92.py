"""Run with Playwright for Python against a running Vite instance. Never opens a personal profile."""
import os
import tempfile
from playwright.sync_api import sync_playwright

pw = sync_playwright().start()
options = dict(channel="msedge", headless=False)
if os.getenv("CM_BROWSER"):
    options = dict(executable_path=os.environ["CM_BROWSER"], headless=True, args=["--disable-webgl"])
profile = tempfile.TemporaryDirectory()
c = pw.chromium.launch_persistent_context(profile.name, **options)
p = c.pages[0]
p.goto("http://127.0.0.1:5173/")
p.wait_for_selector('.reader')
p.evaluate("document.querySelector('.reader [aria-label=Закрыть]').click()")
js="""async i=>{
const wait=async()=>{await Promise.resolve();await Promise.resolve();await Promise.resolve()}
document.querySelectorAll('aside .quest')[i].click();await wait()
const r=document.querySelector('.reader'),nav=r.querySelector('.reader-nav'),body=r.querySelector('.reading')
const visible=e=>{const b=e.getBoundingClientRect();return b.width&&b.height&&b.top>=-1&&b.bottom<=innerHeight+1&&b.left>=-1&&b.right<=innerWidth+1}
const verify=()=>{if(![...r.querySelectorAll('.reader-top button,.reader-nav button')].every(visible)||body.clientHeight<60)throw Error('inaccessible '+i+' '+body.clientHeight)}
verify()
r.querySelector('.reader-nav button:nth-child(2)').click();await wait()
const t=r.querySelector('.entry');if(!t)throw Error('toc')
t.click();await wait()
r.querySelectorAll('.reader-top .row')[1].children[1].click();await wait()
verify()
const edit=body.querySelector('textarea')
if(!edit)throw Error('editor '+i)
edit.scrollIntoView({block:'center'})
verify()
const b=body.querySelector('.draft-tools')
const buttons=[...body.querySelectorAll('button')].filter(e=>b.compareDocumentPosition(e)&4&&!b.contains(e))
if(!buttons.length)throw Error('verify '+i)
buttons[0].scrollIntoView({block:'center'})
if(!visible(buttons[0]))throw Error('verification offscreen '+i)
verify()
body.scrollTop=body.scrollHeight
if(body.scrollHeight>body.clientHeight&&!body.scrollTop)throw Error('scroll')
r.querySelectorAll('.reader-top .row')[1].querySelectorAll('button')[3].click();await wait()
verify()
if(!r.querySelector('.movie-nav'))throw Error('movie '+i+' '+r.innerText.slice(0,200))
r.querySelector('.reader-nav button').click();await wait()
r.querySelector('.reader-top [aria-label=Закрыть]').click();await wait()
}"""
# CSS viewport equivalents only. These do not change native browser zoom.
for w,h in [(800,600),(1024,600),(1280,720),(1366,768),(1920,1080)]:
 for scale in [1,1.25,1.5]:
  p.set_viewport_size(dict(width=round(w/scale),height=round(h/scale)))
  for i in range(12):p.evaluate(js,i)
  print('PASS',w,h,scale,flush=True)
c.close()
pw.stop()
