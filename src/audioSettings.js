import { reactive, watch } from 'vue'

export const AUDIO_KEY = 'code-mystery-audio-v1'

const defaults = {
  sound: true,
  voice: true,
  master: 0.8,
  music: 0.35,
  effects: 0.8,
  voiceVolume: 1,
}

export const audioSettings = reactive({ ...defaults })

const clamp = value => Math.min(1, Math.max(0, Number(value)))

function restore() {
  try {
    const saved = JSON.parse(localStorage.getItem(AUDIO_KEY) || 'null')
    if (!saved || typeof saved !== 'object') return
    for (const key of ['sound', 'voice']) {
      if (typeof saved[key] === 'boolean') audioSettings[key] = saved[key]
    }
    for (const key of ['master', 'music', 'effects', 'voiceVolume']) {
      if (Number.isFinite(Number(saved[key]))) audioSettings[key] = clamp(saved[key])
    }
  } catch { /* A broken saved profile must not stop the game. */ }
}

export function saveAudioSettings() {
  try { localStorage.setItem(AUDIO_KEY, JSON.stringify({ ...audioSettings })) } catch {}
}

export function resetAudioSettings() {
  Object.assign(audioSettings, defaults)
  saveAudioSettings()
}

/** Effective linear volume for one channel, including the master switch. */
export function channelVolume(kind) {
  if (!audioSettings.sound) return 0
  const master = clamp(audioSettings.master)
  if (kind === 'voice') return master * clamp(audioSettings.voiceVolume)
  if (kind === 'music') return master * clamp(audioSettings.music)
  return master * clamp(audioSettings.effects)
}

restore()
watch(audioSettings, saveAudioSettings, { deep: true })
