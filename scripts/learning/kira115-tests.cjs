// Run in a disposable copy so even tests that save local progress are isolated.
const fs = require('node:fs')
const path = require('node:path')
const os = require('node:os')
const {spawnSync,execFileSync} = require('node:child_process')
const godot = process.env.GODOT || 'D:/Tools/Godot/Godot_v4.7.2-stable_win64_console.exe'
const dir = fs.mkdtempSync(path.join(os.tmpdir(),'cm-ground-'))
const output = 'docs/graphics/kira-quality-11.5'
const user = path.basename(dir)
const results = []
function run(name,args) {
  const result = spawnSync(godot,['--headless','--path',dir,...args],{encoding:'utf8',timeout:120000,maxBuffer:16000000})
  const log = result.stdout+'\n'+result.stderr
  const errors = log.split(/\r?\n/).filter(s=>/^(SCRIPT ERROR|ERROR:|FAIL)/.test(s))
  const marker = {
    library12_test:'LIBRARY',mechanism_tower_test:'TOWER',
    sanctuary_test:'SANCTUARY',spell_hall_test:'SPELL_HALL'
  }[name]
  const passed = marker ? new RegExp(`^${marker} requests=.* result=true\\s*$`,'m').test(log) : /^PASS/m.test(log)
  const ok = result.status===0 && !errors.length && (name==='import'||passed)
  console.log(name,ok?'PASS':'FAIL',result.status,errors.slice(0,4))
  if(!ok) {
    console.log(log.slice(-900))
    process.exitCode = 1
  }
  results.push({name,status:ok?'PASS':'FAIL',exit:result.status,errors:errors.slice(0,5)})
  if(name==='kira_ground_contact_test')fs.writeFileSync(path.join(output,'ground.txt'),result.stdout)
}
try {
  const files = execFileSync('git',['ls-files','-z','godot'],{encoding:'utf8',maxBuffer:8000000}).split('\0').filter(Boolean)
  for(const file of files) {
    const dst = path.join(dir,path.relative('godot',file))
    fs.mkdirSync(path.dirname(dst),{recursive:true})
    if(file==='godot/assets/models/kira_star.glb')
      fs.writeFileSync(dst,execFileSync('git',['show',':'+file],{maxBuffer:5000000}))
    else fs.copyFileSync(file,dst)
  }
  fs.writeFileSync(path.join(dir,'override.cfg'),`[application]\nconfig/use_custom_user_dir=true\nconfig/custom_user_dir_name="${user}"\n`)
  run('import',['--import'])
  const flags = {movement_camera:'movement',star_bridge_traversal:'star-bridge',mechanism_tower:'tower',spell_hall:'spells'}
  for(const file of files.filter(f=>/\/tests\/(.*_test|test_runner)\.gd$/.test(f))) {
    const name = path.basename(file,'.gd')
    const key = name.replace(/_test$/,'')
    const target = fs.existsSync(file.replace('.gd','.tscn')) ? [`res://tests/${name}.tscn`,'--'] :
      fs.readFileSync(file,'utf8').startsWith('extends SceneTree')? ['--script',`res://tests/${name}.gd`,'--'] :
        ['--','--test-'+(flags[key]||key.replaceAll('_','-'))]
    run(name,['--fixed-fps','60',...target,'--isolated-storage'])
  }
  fs.writeFileSync(path.join(output,'tests.json'),JSON.stringify(results,null,2))
} finally {
  fs.rmSync(dir,{recursive:true,force:true})
  if(process.env.APPDATA) fs.rmSync(path.join(process.env.APPDATA,user),{recursive:true,force:true})
}
