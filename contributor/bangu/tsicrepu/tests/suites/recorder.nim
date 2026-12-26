## Make recording of speech, with chances that recogniser without fault would give for it.
##   Each sound is as long and as loud as any other, so stress stands in chance of it alone.
##   Each rule meets speech made for it; `tests/measured/hear_recordings.nim` hears real speech.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[math, random]

import ../../src/tsicrepu


const  #  Fix times and levels of recording.
  FRAMES_SOUND* = 6  ## Count frames of 20 ms that each sound lasts.
  FRAMES_PAUSE* = 12  ## Count frames of 20 ms that each pause lasts, silence at both ends too.
  SAMPLES_FRAME* = STEPS_FRAME * STEP  ## Count samples of one frame.
  SAMPLES_AHEAD* = 3 * STEP
    ## Count samples before audio of first frame, as model gives it (`PROVENANCE.md`, Hearing).
  HEIGHT* = 0.1  ## Fix height of voice, where highest wave is 1.
  HEIGHT_NOISE = 0.0001  ## Fix height of noise under voice.
  PITCH = 1_000.0  ## Fix pitch of voice in Hz.

type  #  Define what recorder makes.
  Recording* = object  ## Define wave, and chances that recogniser gives for it.
    wave*: Wave
    frames*: seq[Shares]


func add(recording: var Recording, height: float, state: var Rand) =
  ## Add one sample of voice over noise.
  let i = recording.wave.samples.len
  recording.wave.samples.add float32(
    height * sin(2 * PI * PITCH * float(i) / RATE) + HEIGHT_NOISE * state.gauss()
  )


func parts(sound: Sound): seq[tuple[sound: Sound, is_glide: bool]] =
  ## Split sound into its letters, one of which glides in diphthong (3.4).
  let letters = $sound
  for i, letter in letters:
    for single in SOUNDS_VOWEL + SOUNDS_CONSONANT + {Sound.Apostrophe, Sound.Pause}:
      if $single == $letter:
        let is_opening = letters[0] in {'i', 'u'}
        result.add (single, letters.len == 2 and (i == 0) == is_opening)


func record*(recording: var Recording, count: int, height: float, state: var Rand) =
  ## Add frames of voice at one height over noise, and leave their chances silent.
  if recording.wave.samples.len == 0:
    for _ in 1..SAMPLES_AHEAD: recording.add(0, state)
  for _ in 1..count:
    recording.frames.add Shares(silent: 1)
    for _ in 1..SAMPLES_FRAME: recording.add(height, state)


func record*(
  recording: var Recording; sound: Sound; chance: float; count: int; height: float;
  state: var Rand; stress = 0.0
) =
  ## Add frames of voice, first of which gives chance to one sound, and to its stress.
  let first = recording.frames.len
  recording.record(count, height, state)
  recording.frames[first] = Shares(silent: 0.05)
  recording.frames[first].plain[sound] = chance
  recording.frames[first].stress = stress


func record*(recording: var Recording, heard: Heard, state: var Rand) =
  ## Add one clear sound, whose chances stand in its first frames, or silence for pause.
  ##   Model gives chance of stress in each frame, though only that of full vowel says anything.
  ##     So each other frame gives false one here, and listener that reads it fails.
  if heard.sound == Sound.Pause:
    recording.record(FRAMES_PAUSE, 0, state)
    return
  let first = recording.frames.len
  recording.record(FRAMES_SOUND, HEIGHT, state)
  for i, (sound, is_glide) in heard.sound.parts:
    let is_true = sound in SOUNDS_VOWEL - SOUNDS_WEAK and not is_glide
    var shares = Shares(
      silent: 0.05, stress: if is_true: float32(ord(heard.isStressed))
        else: float32(ord(not heard.isStressed)))
    if is_glide: shares.glide[sound] = 0.95 else: shares.plain[sound] = 0.95
    recording.frames[first+2*i] = shares


proc toRecording*(heards: openArray[Heard]): Recording =
  ## Record speech of clear sounds between two silences.
  var state = initRand(0)
  result.record(FRAMES_PAUSE, 0, state)
  for heard in heards: result.record(heard, state)
  result.record(FRAMES_PAUSE, 0, state)


func heards*(recording: Recording): seq[Heard] =
  ## Give sounds of whole recording, without pause that ends each speech.
  result = recording.frames.toHeards(recording.wave)
  if result.len > 0 and result[^1].is_clear and result[^1].sound == Sound.Pause: result.setLen(
      result.len - 1)
