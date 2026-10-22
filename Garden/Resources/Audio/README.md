# Soundscape audio

Drop one seamless loop per layer into this folder. Until a file is here, the app plays
a generated placeholder (filtered noise) for that layer, so everything works without them.

| File | Layer | What to look for |
|---|---|---|
| `rain.m4a` | Rain on the window | Steady rain on glass, no thunder |
| `fire.m4a` | Crackling fire | Wood fire with soft crackles, no loud pops |
| `forest.m4a` | Autumn forest | Gentle breeze in trees, a few distant birds |
| `ocean.m4a` | Ocean waves | Slow waves on a beach, no gulls |
| `leaves.m4a` | Crunchy leaves | Footsteps or hands in dry leaves, sparse |
| `crickets.m4a` | Night crickets | A few crickets at night, no traffic |
| `purr.m4a` | Cat purring | A close, steady purr |
| `wind.m4a` | Soft wind | Low, soft wind, no whistling |
| `snoring.m4a` | Soft snoring (dog) | A dog snoring softly |

## Format

- AAC in an `.m4a` container, about 60 seconds, 44.1 kHz.
- The loop must be seamless: trim at zero crossings and crossfade the end into the start.
- Mono is fine and preferred. Stereo files are downmixed to mono, because spatial audio
  places each layer as a single point around the listener.
- Keep levels gentle and even (around −20 LUFS); the app sets the mix volumes.

To convert a WAV: `afconvert -f m4af -d aac -b 128000 -c 1 input.wav rain.m4a`

## Where to find CC0 sounds

- [Freesound](https://freesound.org): search, then filter **License → Creative Commons 0**.
- [Pixabay Sound Effects](https://pixabay.com/sound-effects/) (Pixabay licence, free to use without attribution).
- [BBC Sound Effects](https://sound-effects.bbcrewind.co.uk) is free for personal use only, which
  covers a private gift app but not an App Store release.

Keep a note of each source and licence in this file when you add a sound.
