## Hold that speech heard while its audio arrives gives same leaves as speech heard whole.
##   Recogniser here tells sounds by pitch, so it hears audio of each window and nothing else.
##     So window that stands in wrong place gives wrong sounds.
##   No suite hears real speech yet (#1588).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[math, random, sequtils, strutils, unittest]

import ../../src/tsicrepu
import ./[speaker, words]


const  #  Fix how sounds become tones, and bound corpus.
  SPEECHES = 12  ## Count random speeches of real words.
  PARTS = 4  ## Count ways that each speech is cut into parts.
  PARTS_MOST = 40_000  ## Bound samples of one part, i.e. 2.5 s.
  SECONDS_SOUND = 0.12  ## Fix time that each sound lasts.
  SECONDS_PAUSE = 0.24  ## Fix time that each pause lasts, silence at both ends too.
  BAND_FIRST = 24
    ## Fix pitch band of first sound, since low ones stand nearer than transform tells.
  BANDS_SOUND = 2  ## Count pitch bands from one sound to next.
  HEIGHT = 0.1  ## Fix height of voice, where highest wave is 1.
  HEIGHT_NOISE = 0.0001  ## Fix height of noise under voice.
  MILLISECONDS_LATE = 1_700  ## Bound time from end of syllable to its leaf.
  SECONDS_LONG = 60  ## Fix length of speech that shows storage is bounded.
  BYTES_GROWN = 4_096  ## Bound bytes that listener may hold more later than before.
  SINGLES = SOUNDS_VOWEL + SOUNDS_CONSONANT + {Sound.Apostrophe}
    ## Give sounds that have pitch of their own; diphthong takes two.


func pitch(band: int): float =
  ## Give pitch in Hz at middle of band, as `spectra.nim` places bands by even steps of mel.

  func toMel(pitch: float): float = 1127 * ln(1 + pitch / 700)
    ## Convert pitch in Hz to mel.

  let (low, high) = (toMel(20.0), toMel(RATE / 2 - 400))
  700 * (exp((low + float(band + 1) * (high - low) / (BANDS + 1)) / 1127) - 1)

func band(sound: Sound): int = BAND_FIRST + BANDS_SOUND * SINGLES.toSeq.find(sound)
  ## Give band of single sound.


func parts(sound: Sound): seq[Sound] =
  ## Split sound into single ones, by its letters.
  for letter in $sound: result.add SINGLES.toSeq.filterIt($it == $letter)


func toSamples(heards: openArray[Heard]): seq[float32] =
  ## Record each sound as tone of its pitch, louder where stressed, between two silences.
  var state = initRand(0)

  func add(samples: var seq[float32]; seconds, height, pitch: float; state: var Rand) =
    ## Add one tone over noise.
    for _ in 1..int(seconds * RATE):
      samples.add float32(height * sin(2 * PI * pitch * float(samples.len) / RATE) +
        HEIGHT_NOISE * state.gauss())

  result.add(SECONDS_PAUSE, 0, 0, state)
  for heard in heards:
    if heard.sound == Sound.Pause:
      result.add(SECONDS_PAUSE, 0, 0, state)
      continue
    let parts = heard.sound.parts
    for part in parts:
      result.add(SECONDS_SOUND / float(parts.len), (if heard.isStressed: 2 else: 1) * HEIGHT,
        part.band.pitch, state)
  result.add(SECONDS_PAUSE, 0, 0, state)


func hear(spectrum: Spectrum): seq[Shares] =
  ## Give each frame sound whose pitch stands in its middle, or silence.
  for frame in 0 .. (spectrum.steps - STEPS_HEARD) div STEPS_FRAME:
    let
      step = frame * STEPS_FRAME + STEPS_HEARD div 2
      values = spectrum.values[step*BANDS..<(step+1)*BANDS]
      loudest = values.maxIndex
      place = (loudest - BAND_FIRST + BANDS_SOUND div 2) div BANDS_SOUND
    result.add(if values[loudest] < 0 or place notin 0..<SINGLES.len: Shares(silent: 1)
      else: Shares(silent: 0.05))
    if result[^1].silent < 1: result[^1].plain[SINGLES.toSeq[place]] = 0.95


proc heardWhole(samples: seq[float32]): seq[Leaf] =
  ## Give leaves of speech as recording.
  let wave = Wave(samples: samples)
  wave.toSpectrum.hear.toHeards(wave).toLeaves


proc heardLive(samples: openArray[float32], lengths: proc (): int): seq[Leaf] =
  ## Give leaves of speech that comes in parts, each as long as `lengths` says.
  var
    listener = Listener()
    at = 0
  while at < samples.len:
    let next = min(samples.len, at + lengths())
    result.add listener.listen(samples.toOpenArray(at, next - 1), hear)
    at = next
  result.add listener.finish(hear)



suite "Internal: Listening":
  test "Speech in parts of any length gives leaves of whole speech":
    var state = initRand(0)
    for words in speechesRandom(SPEECHES):
      let
        samples = words.heardsSpoken.toSamples
        leaves = samples.heardWhole
      let spoken = words.heardsSpoken.toLeaves.toText
      check leaves.toText == spoken.multiReplace(("ii", "i"), ("uu", "u"))  # Each is one pitch.
      for _ in 1..PARTS:
        let most = state.sample([100, 1_000, PARTS_MOST])
        check samples.heardLive(proc (): int = state.rand(1..most)).toNif == leaves.toNif


  test "Speech shorter than one window waits for its end, and empty one gives nothing":
    var listener = Listener()
    check listener.finish(hear).len == 0
    for letters in ["coi", "mi"]:
      let samples = letters.toHeards.toSamples
      check listener.listen(samples, hear).len == 0
      check listener.finish(hear).toText == letters & "."
    for count in [1, STEP div 2, STEP, WINDOW, STEPS_HEARD * STEP]:
      check newSeq[float32](count).heardLive(proc (): int = 7).len == 0


  test "Listener that finished is as new":
    let samples = "la,lojban.mi,klama".toHeards.toSamples
    var
      listener = Listener()
      texts: seq[string]
    for _ in 1..2: texts.add(toNif(listener.listen(samples, hear) & listener.finish(hear)))
    check texts[0] == texts[1] and texts[0] == samples.heardWhole.toNif


  test "Leaf comes soon after its syllable ends":
    for words in speechesRandom(SPEECHES):
      let samples = words.heardsSpoken.toSamples
      var
        listener = Listener()
        at = 0
      while at < samples.len:
        let next = min(samples.len, at + STEP)
        for leaf in listener.listen(samples.toOpenArray(at, next - 1), hear):
          check next div (RATE div 1_000) - int(leaf.time_finish) <= MILLISECONDS_LATE
        at = next


  test "Listener holds no more as speech goes on":
    let samples = "la,lojban.mi,klama,le,zarci".toHeards.toSamples
    var
      listener = Listener()
      held: array[2, int]
    for bytes in held.mitems:  # Listener is full long before first half ends.
      for _ in 0 .. SECONDS_LONG * RATE div samples.len div 2: discard listener.listen(
        samples,
        hear
      )
      bytes = getOccupiedMem()
    check held[1] - held[0] < BYTES_GROWN
