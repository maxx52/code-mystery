import {SceneLoader,TransformNode} from '@babylonjs/core'
import '@babylonjs/loaders/glTF'
const caches=new WeakMap()
const keys=new Set(['hero','tree','tower','dragon','rock','wall','flower','oak'])
function containerFor(scene,key){
 let cache=caches.get(scene)
 if(!cache){cache=new Map();caches.set(scene,cache);scene.onDisposeObservable.addOnce(()=>{for(const p of cache.values())p.then(c=>c.dispose()).catch(()=>{});cache.clear()})}
 if(!cache.has(key))cache.set(key,SceneLoader.LoadAssetContainerAsync(import.meta.env.BASE_URL+'models/',key+'.glb',scene))
 return cache.get(key)
}
export async function loadModel(scene,key,parent,height,shadows){
 if(!keys.has(key))return null
 let container
 try{container=await containerFor(scene,key)}catch(e){console.warn('Local GLB unavailable:',key);return null}
 if(scene.isDisposed)return null
 const instance=container.instantiateModelsToScene(undefined,false,{doNotInstantiate:key==='hero'||key==='dragon'})
 const root=new TransformNode(key+'-model',scene)
 for(const n of instance.rootNodes)n.parent=root
 root.computeWorldMatrix(true)
 const bounds=root.getHierarchyBoundingVectors(true)
 const h=bounds.max.y-bounds.min.y
 if(!Number.isFinite(h)||h<=0){instance.dispose();root.dispose();return null}
 const scale=height/h
 root.scaling.setAll(scale)
 root.position.set(-(bounds.min.x+bounds.max.x)*scale/2,-bounds.min.y*scale,-(bounds.min.z+bounds.max.z)*scale/2)
 root.parent=parent
 for(const m of root.getChildMeshes()){m.receiveShadows=true;if(m.getTotalVertices()>0)shadows.addShadowCaster(m)}
 for(const a of instance.animationGroups)a.stop()
 return {root,animations:instance.animationGroups}
}
