// Soundscape playback with Web Audio: one looping source per layer, placed around the
// listener with an HRTF panner when spatial audio is on (port of AudioEngine.swift).
import type { MixLayer, SoundLayer } from '../model/domain'
import { SYNTH_RATE, renderLayer } from './synth'

// Fixed places around the listener (x right, y up, z towards the listener's back).
const POSITION: Record<SoundLayer, [number, number, number]> = {
  rain: [0, 2.5, -0.5], fire: [-1.4, -0.3, -1.4], forest: [2.2, 0.6, -2.2], ocean: [0, 0, -4],
  leaves: [1.2, -0.8, 0.4], crickets: [-3, 0.2, 1.5], purr: [0.3, -0.4, -0.6], snoring: [0.3, -0.4, -0.6], wind: [3, 1.5, 0],
}

interface Voice { layer: SoundLayer; source: AudioBufferSourceNode; gain: GainNode; volume: number }

class AudioEngine {
  private ctx: AudioContext | null = null
  private master: GainNode | null = null
  private voices = new Map<SoundLayer, Voice>()
  private buffers = new Map<SoundLayer, Promise<AudioBuffer>>()
  private stopTimer: number | undefined
  spatial = true

  /** Call from a tap so iOS lets audio start. */
  unlock() {
    if (!this.ctx) {
      // Keep playing with the silent switch on and while the screen is locked (Safari 16.4+).
      const nav = navigator as Navigator & { audioSession?: { type: string } }
      if (nav.audioSession) nav.audioSession.type = 'playback'
      this.ctx = new AudioContext()
      this.master = this.ctx.createGain()
      this.master.connect(this.ctx.destination)
    }
    if (this.ctx.state !== 'running') void this.ctx.resume()
    return this.ctx
  }

  private buffer(layer: SoundLayer): Promise<AudioBuffer> {
    let p = this.buffers.get(layer)
    if (!p) {
      const ctx = this.unlock()
      p = (async () => {
        // A real loop in public/audio wins; otherwise a generated placeholder.
        for (const ext of ['m4a', 'mp3']) {
          try {
            const res = await fetch(`${import.meta.env.BASE_URL}audio/${layer}.${ext}`)
            if (res.ok && (res.headers.get('content-type') ?? '').startsWith('audio')) {
              return await ctx.decodeAudioData(await res.arrayBuffer())
            }
          } catch { /* fall through to the placeholder */ }
        }
        await new Promise((r) => setTimeout(r, 0))
        const data = renderLayer(layer)
        const buf = ctx.createBuffer(1, data.length, SYNTH_RATE)
        buf.copyToChannel(data, 0)
        return buf
      })()
      this.buffers.set(layer, p)
    }
    return p
  }

  private ramp(param: AudioParam, to: number, seconds: number) {
    const now = this.ctx!.currentTime
    param.cancelScheduledValues(now)
    param.setValueAtTime(param.value, now)
    param.linearRampToValueAtTime(to, now + Math.max(0.02, seconds))
  }

  /** Crossfades to a new set of layers (volumes 0–100). */
  async play(layers: MixLayer[], crossfade = 2) {
    const ctx = this.unlock()
    this.cancelScheduledStop()
    if (this.master) this.ramp(this.master.gain, 1, 0.2)
    const wanted = new Set(layers.map((l) => l.layer))
    for (const [layer, v] of this.voices) {
      if (!wanted.has(layer)) this.fadeOut(v, crossfade)
    }
    for (const item of layers) {
      const target = item.volume / 100
      const existing = this.voices.get(item.layer)
      if (existing) {
        existing.volume = target
        this.ramp(existing.gain.gain, target, crossfade)
        continue
      }
      const buf = await this.buffer(item.layer)
      if (this.voices.has(item.layer)) continue
      const source = ctx.createBufferSource()
      source.buffer = buf
      source.loop = true
      const gain = ctx.createGain()
      gain.gain.value = 0
      source.connect(gain)
      if (this.spatial) {
        const panner = new PannerNode(ctx, { panningModel: 'HRTF', distanceModel: 'inverse', refDistance: 1, rolloffFactor: 0.6 })
        const [x, y, z] = POSITION[item.layer]
        panner.positionX.value = x; panner.positionY.value = y; panner.positionZ.value = z
        gain.connect(panner).connect(this.master!)
      } else {
        gain.connect(this.master!)
      }
      // Start each loop at a random point so layers don't line up.
      source.start(0, Math.random() * buf.duration)
      const voice = { layer: item.layer, source, gain, volume: target }
      this.voices.set(item.layer, voice)
      this.ramp(gain.gain, target, crossfade)
    }
  }

  /** Live volume change (the mixer sliders), 0–100. */
  setVolume(layer: SoundLayer, volume: number) {
    const v = this.voices.get(layer)
    if (!v) return
    v.volume = volume / 100
    this.ramp(v.gain.gain, v.volume, 0.05)
  }

  private fadeOut(v: Voice, seconds: number) {
    this.voices.delete(v.layer)
    this.ramp(v.gain.gain, 0, seconds)
    try { v.source.stop(this.ctx!.currentTime + seconds + 0.05) } catch { /* already stopped */ }
  }

  stop(fade = 2) {
    clearTimeout(this.stopTimer)
    this.stopTimer = undefined
    for (const v of [...this.voices.values()]) this.fadeOut(v, fade)
    // Restore the master level once the voices are gone (after any scheduled fade).
    if (this.ctx && this.master) {
      const at = this.ctx.currentTime + fade + 0.1
      this.master.gain.cancelScheduledValues(at)
      this.master.gain.setValueAtTime(1, at)
    }
  }

  pause() { void this.ctx?.suspend() }
  resume() { void this.ctx?.resume() }

  /** Fades over the final 10 s (or less), then stops. The fade runs on the audio clock, so it
   *  still happens if the page is frozen while the screen is locked. */
  scheduleStop(afterSeconds: number) {
    this.cancelScheduledStop()
    if (!this.ctx || !this.master) return
    const fade = Math.min(10, Math.max(0.5, afterSeconds))
    const now = this.ctx.currentTime
    const g = this.master.gain
    g.cancelScheduledValues(now)
    g.setValueAtTime(g.value, now)
    g.setValueAtTime(g.value, now + Math.max(0, afterSeconds - fade))
    g.linearRampToValueAtTime(0, now + Math.max(0.05, afterSeconds))
    this.stopTimer = window.setTimeout(() => this.stop(0.05), Math.max(0, afterSeconds) * 1000 + 200)
  }

  cancelScheduledStop() {
    clearTimeout(this.stopTimer)
    this.stopTimer = undefined
    if (this.ctx && this.master) this.ramp(this.master.gain, 1, 0.2)
  }

  get isPlaying() { return this.voices.size > 0 }
}

export const audio = new AudioEngine()

/** Lock-screen title and controls. */
export function nowPlaying(title: string, handlers?: { play: () => void; pause: () => void }) {
  if (!('mediaSession' in navigator)) return
  navigator.mediaSession.metadata = new MediaMetadata({
    title, artist: 'Garden', artwork: [{ src: `${import.meta.env.BASE_URL}icons/icon-512.png`, sizes: '512x512', type: 'image/png' }],
  })
  navigator.mediaSession.setActionHandler('play', handlers?.play ?? null)
  navigator.mediaSession.setActionHandler('pause', handlers?.pause ?? null)
}
