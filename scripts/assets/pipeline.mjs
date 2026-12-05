import { mkdir, mkdtemp, realpath, stat } from 'node:fs/promises'
import { spawnSync } from 'node:child_process'
import { relative, resolve, sep } from 'node:path'
import { fileURLToPath } from 'node:url'

const root = fileURLToPath(new URL('../../', import.meta.url))
const workspace = resolve(root, '.graphics')
const blender = process.env.BLENDER_EXE ??
  'C:/Program Files/Blender Foundation/Blender 5.3/blender.exe'

try {
  const [input, ...options] = process.argv.slice(2)
  const demo = input === '--demo'
  if (!input || input === '--help') {
    console.log('node scripts/assets/pipeline.mjs <model.glb|gltf|fbx|obj|--demo> [--asset-type tower|academy|tree|heroine|pixel] [--target-triangles N] [--max-surface-error 0.001..0.1] [--unwrap --bake-resolution 512|1024|2048] [--compare] [--no-clean] [--height METERS] [--yaw DEGREES] [--ratio 0.1..1] [--normals] [--strict]')
  } else {
    if (options.some(option => /^(--(?:input|output)(?:=|$)|--$)/.test(option))) {
      throw new Error('Input and output are managed by the pipeline')
    }
    const source = demo ? '--demo' : await realpath(input)
    if (!demo && !(await stat(source)).isFile()) throw new Error('Input must be a file')
    await mkdir(workspace, { recursive: true })
    if (relative(await realpath(root), await realpath(workspace)) !== '.graphics') {
      throw new Error('.graphics must be a real directory inside the project')
    }
    const output = await mkdtemp(workspace + sep + (demo ? 'demo-' : 'model-'))
    console.log('Output:', output)
    const result = spawnSync(blender, [
      '--background', '--factory-startup', '--python-exit-code', '1',
      '--python', resolve(root, 'scripts/blender/pipeline.py'), '--',
      '--input=' + source, '--output=' + output, ...options,
    ], { cwd: root, stdio: 'inherit', windowsHide: true })
    if (result.error) throw result.error
    process.exitCode = result.status ?? 1
  }
} catch (error) {
  console.error(error.message)
  process.exitCode = 1
}
