import { audioSettings, channelVolume } from './audioSettings.js'

let context = null
let masterGain = null
let musicGain = null
let effectsGain = null
let pad = null
let unlocked = false

function ensureContext() {
  if (typeof window === 'undefined') return null
  if (!context) {
    const AudioContext = window.AudioContext || window.webkitAudioContext
    if (!AudioContext) return null
    context = new AudioContext()
    masterGain = context.createGain()
    masterGain.connect(context.destination)
    musicGain = context.createGain()
    musicGain.connect(masterGain)
    effectsGain = context.createGain()
    effectsGain.connect(masterGain)
  }
  return context
}

function applyVolumes() {
  if (!context) return
  const now = context.currentTime
  masterGain.gain.setTargetAtTime(audioSettings.sound ? 1 : 0, now, 0.05)
  musicGain.gain.setTargetAtTime(channelVolume('music') * 0.12, now, 0.15)
  effectsGain.gain.setTargetAtTime(channelVolume('effects') * 0.22, now, 0.05)
}

function startPad() {
  if (pad || !context) return
  const filter = context.createBiquadFilter()
  filter.type = 'lowpass'
  filter.frequency.value = 520
  filter.Q.value = 0.7
  const voices = [110, 164.81, 220].map((frequency, index) => {
    const oscillator = context.createOscillator()
    oscillator.type = index === 2 ? 'triangle' : 'sine'
    oscillator.frequency.value = frequency
    oscillator.detune.value = index === 1 ? 6 : -4
    const gain = context.createGain()
    gain.gain.value = index === 2 ? 0.12 : 0.3
    oscillator.connect(gain).connect(filter)
    oscillator.start()
    return oscillator
  })
  const lfo = context.createOscillator()
  const lfoDepth = context.createGain()
  lfo.frequency.value = 0.055
  lfoDepth.gain.value = 190
  lfo.connect(lfoDepth).connect(filter.frequency)
  lfo.start()
  filter.connect(musicGain)
  pad = { voices, lfo }
}

/** Called from the first real pointer or keyboard interaction. */
export function unlockAudio() {
  const ctx = ensureContext()
  if (!ctx) return
  unlocked = true
  if (ctx.state === 'suspended') ctx.resume().catch(() => {})
  applyVolumes()
  startPad()
}

export function syncAudioVolumes() {
  if (!context) return
  if (context.state === 'suspended' && unlocked) context.resume().catch(() => {})
  applyVolumes()
}

export function playEffect(kind = 'click') {
  if (!unlocked || !audioSettings.sound || channelVolume('effects') <= 0) return
  const ctx = ensureContext()
  if (!ctx) return
  applyVolumes()
  const now = ctx.currentTime
  const notes = kind === 'success' ? [523.25, 659.25, 783.99] : [392]
  notes.forEach((frequency, index) => {
    const oscillator = ctx.createOscillator()
    const gain = ctx.createGain()
    oscillator.type = 'sine'
    oscillator.frequency.value = frequency
    const start = now + index * 0.09
    gain.gain.setValueAtTime(0.0001, start)
    gain.gain.exponentialRampToValueAtTime(0.9, start + 0.02)
    gain.gain.exponentialRampToValueAtTime(0.0001, start + (kind === 'success' ? 0.55 : 0.18))
    oscillator.connect(gain).connect(effectsGain)
    oscillator.start(start)
    oscillator.stop(start + (kind === 'success' ? 0.6 : 0.2))
  })
}
