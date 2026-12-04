import {SceneLoader,TransformNode,Vector3} from '@babylonjs/core'
import '@babylonjs/loaders/glTF'
const files={hero:'mini-characters/character-female-a',tree:'nature-kit/tree-detailed',tower:'castle-kit/tower-square'}
export async function loadModel(scene,key,parent,height,shadows){
 const file=files[key];if(!file)return null
 let result
 try{result=await SceneLoader.ImportMeshAsync('',import.meta.env.BASE_URL+'models/',key+'.glb',scene)}
 catch(e){console.warn('Local GLB unavailable:',key);return null}
 if(scene.isDisposed)return null
 const root=new TransformNode(key+'-model',scene)
 for(const m of result.meshes)if(!m.parent)m.parent=root
 for(const n of result.transformNodes||[])if(!n.parent)n.parent=root
 root.computeWorldMatrix(true)
 const bounds=root.getHierarchyBoundingVectors(true)
 const h=bounds.max.y-bounds.min.y
 if(!Number.isFinite(h)||h<=0){root.dispose();return null}
 const scale=height/h
 root.scaling.setAll(scale)
 root.position.set(-(bounds.min.x+bounds.max.x)*scale/2,-bounds.min.y*scale,-(bounds.min.z+bounds.max.z)*scale/2)
 root.parent=parent
 for(const m of result.meshes){m.receiveShadows=true;if(m.getTotalVertices()>0)shadows.addShadowCaster(m)}
 for(const a of result.animationGroups)a.stop()
 return {root,animations:result.animationGroups}
}
