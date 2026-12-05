import {mkdir,writeFile} from 'node:fs/promises'
const files={hero:'mini-characters/character-female-a',tree:'nature-kit/tree-detailed',tower:'castle-kit/tower-square',rock:'castle-kit/rocks-large',wall:'castle-kit/wall-half',flower:'nature-kit/flower-purplea',oak:'nature-kit/tree-oak'}
await mkdir('public/models',{recursive:true})
for(const [key,file] of Object.entries(files)){
 const response=await fetch('https://raw.githubusercontent.com/Hidencod/tge-assets/main/packs/'+file+'.glb')
 if(!response.ok)throw Error(key+': HTTP '+response.status)
 const data=Buffer.from(await response.arrayBuffer())
 if(data.length<20||data.toString('ascii',0,4)!=='glTF'||data.readUInt32LE(4)!==2||data.readUInt32LE(8)!==data.length)throw Error('Invalid GLB: '+key)
 await writeFile('public/models/'+key+'.glb',data)
 console.log(key,data.length,'bytes')
}
await writeFile('public/models/LICENSE.txt','Models by Kenney, CC0 1.0. Sources: https://kenney.nl/assets and https://github.com/Hidencod/tge-assets\n')
