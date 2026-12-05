import { mkdtemp, writeFile } from 'node:fs/promises'
import { join } from 'node:path'
import { fileURLToPath } from 'node:url'

const providers = {
  meshy: {
    base: 'https://api.meshy.ai/openapi/v2',
    key: 'MESHY_API_KEY',
    create: '/text-to-3d',
    payload: prompt => ({
      prompt, ai_model: 'meshy-7.1', should_texture: true, texture_model: 'meshy-7',
      enable_pbr: true, target_formats: ['glb'],
    }),
    result: body => ({ id: body.id, status: body.status, progress: body.progress,
      url: body.status === 'SUCCEEDED' ? body.output?.model_urls?.glb : undefined }),
  },
  tripo: {
    base: 'https://openapi.tripo3d.ai/v3',
    key: 'TRIPO_API_KEY',
    create: '/generation/text-to-model',
    payload: prompt => ({ prompt, model: 'v3.1-20260211', texture: true, pbr: true }),
    result: body => {
      if (body.code !== 0 || !body.data) throw new Error('Tripo API returned an unsuccessful response')
      const task = body.data
      return { id: task.task_id, status: task.status, progress: task.progress,
        url: task.status === 'success' ? task.output?.model_url : undefined }
    },
  },
}

async function request(provider, route, payload) {
  const token = process.env[provider.key]
  if (!token?.trim()) throw new Error('Set ' + provider.key + ' in the environment')
  const response = await fetch(provider.base + route, {
    method: payload ? 'POST' : 'GET',
    headers: {
      Authorization: 'Bearer ' + token,
      ...(payload && { 'Content-Type': 'application/json' }),
    },
    body: payload ? JSON.stringify(payload) : undefined,
    redirect: 'error',
    signal: AbortSignal.timeout(30_000),
  })
  if (!response.ok) throw new Error('Provider request failed (HTTP ' + response.status + ')')
  const result = provider.result(await response.json())
  if (!result.id) throw new Error('Provider response did not contain a task ID')
  return result
}

async function download(url) {
  if (!url || new URL(url).protocol !== 'https:') throw new Error('No completed HTTPS GLB available')
  const response = await fetch(url, { redirect: 'error', signal: AbortSignal.timeout(120_000) })
  if (!response.ok || !response.body) throw new Error('GLB download failed (HTTP ' + response.status + ')')
  const chunks = []
  let bytes = 0
  for await (const chunk of response.body) {
    bytes += chunk.length
    if (bytes > 128 * 1024 * 1024) throw new Error('GLB exceeds 128 MiB')
    chunks.push(chunk)
  }
  const buffer = Buffer.concat(chunks, bytes)
  if (bytes < 20 || buffer.toString('ascii', 0, 4) !== 'glTF' ||
      buffer.readUInt32LE(4) !== 2 || buffer.readUInt32LE(8) !== bytes) {
    throw new Error('Provider result is not a valid GLB 2.0 container')
  }
  const source = fileURLToPath(new URL('../../assets/source/', import.meta.url))
  const folder = await mkdtemp(join(source, 'external-'))
  const target = join(folder, 'model.glb')
  await writeFile(target, buffer, { flag: 'wx' })
  return target
}

async function main() {
  const [name, command, argument, approval, ...extra] = process.argv.slice(2)
  if (!name || name === '--help') {
    console.log('node scripts/assets/providers.mjs <meshy|tripo> <status|download> <task-id>')
    console.log('node scripts/assets/providers.mjs <meshy|tripo> generate "<prompt>" --allow-paid')
    return
  }
  if (!Object.hasOwn(providers, name) || !argument?.trim() || extra.length) {
    throw new Error('Invalid arguments. See --help')
  }
  const provider = providers[name]
  if (command === 'generate') {
    if (approval !== '--allow-paid') throw new Error('Generation requires --allow-paid after cost approval')
    const { id } = await request(provider, provider.create, provider.payload(argument))
    console.log(JSON.stringify({ id }))
    return
  }
  if (!['status', 'download'].includes(command) || approval || !/^[\w-]+$/.test(argument)) {
    throw new Error('Invalid command or task ID. See --help')
  }
  const { id, status, progress, url } = await request(provider, '/tasks/' + argument)
  if (command === 'download') console.log(await download(url))
  else console.log(JSON.stringify({ id, status, progress, glbAvailable: Boolean(url) }))
}

try {
  await main()
} catch (error) {
  console.error(error instanceof TypeError ? 'Network or provider response error' : error.message)
  process.exitCode = 1
}
