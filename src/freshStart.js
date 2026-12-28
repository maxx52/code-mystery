const keys = new Set(['first-steps','progress','mastery','crystals','alchemy','spells','achievements',
  'magic-library','sanctuary','tower'].map(name=>'code-mystery-'+name+'-v1'))
export const archiveKey='code-mystery-archive-20261228'
export function freshStart(storage) {
  if(storage.getItem(archiveKey)!==null)return false
  const entries=Object.keys(storage).filter(k=>keys.has(k)||k.startsWith('code-mystery-solutions-v1/'))
    .map(k=>[k,storage.getItem(k)])
  const backup=JSON.stringify(Object.fromEntries(entries))
  storage.setItem(archiveKey,backup)
  if(storage.getItem(archiveKey)!==backup)throw Error('backup')
  try {
    for(const [k] of entries) storage.removeItem(k)
  } catch(error) {
    for(const [k,v] of entries) storage.setItem(k,v)
    storage.removeItem(archiveKey)
    throw error
  }
  return true
}
