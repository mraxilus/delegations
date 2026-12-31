## Hold that speech heard while its audio arrives gives same leaves as speech heard whole.
##   Recogniser here tells sounds by pitch, so it hears audio of each window and nothing else.
##     So window that stands in wrong place gives wrong sounds.
##   `tests/measured/hear_recordings.nim` hears real speech, live too.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[math, random, sequtils, strutils, unittest]

import ../../src/tsicrepu
import ./[speaker, words]


const  #  Fix how sounds become tones, and bound corpus.
  SPEECHES = 12 div min(4, CASES_EACH)  ## Count random speeches of real words.
  PARTS = 4  ## Count ways that each speech is cut into parts.
  PARTS_MOST = 40_000  ## Bound samples of one part, i.e. 2.5 s.
  SECONDS_SOUND = 0.12  ## Fix time that each sound lasts.
  SECONDS_PAUSE = 0.24  ## Fix time that each pause lasts, silence at both ends too.
  BAND_FIRST = 24
    ## Fix pitch band of first sound, since low ones stand nearer than transform tells.
  BANDS_SOUND = 2  ## Count pitch bands from one sound to next.
  HEIGHT = 0.1  ## Fix height of voice, where highest wave is 1.
  HEIGHT_NOISE = 0.0001  ## Fix height of noise under voice.
  LEVEL_STRESSED = 4.06
    ## Fix level of tone that recogniser takes for stressed; others reach 3.96, and these 4.17.
  MILLISECONDS_LATE = [Pace.Quick: 1_200, Pace.Steady: 1_680]
    ## Bound time from end of syllable to its leaf; vowel that waited for next one broke it.
  SECONDS_LONG = 60  ## Fix length of speech that shows storage is bounded.
  SECONDS_HELD = [0.8, 3.0, 12.0]
    ## Fix time of sound that goes on: for one sound, past it, and past all that listener keeps.
  SECONDS_GAP = 0.04  ## Fix quiet between two sounds that makes no pause.
  STEPS_WINDOW_MOST = 7_000  ## Bound steps that model hears at once, i.e. 70 s; see `hearWhole`.
  STEPS_AROUND = 500  ## Fix steps of speech on each side of sound, where recording has as many.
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


func add(samples: var seq[float32]; seconds, height, pitch: float; state: var Rand) =
  ## Add one tone over noise.
  for _ in 1..int(seconds * RATE):
    samples.add float32(height * sin(2 * PI * pitch * float(samples.len) / RATE) +
      HEIGHT_NOISE * state.gauss())


func toSamples(heards: openArray[Heard]): seq[float32] =
  ## Record each sound as tone of its pitch, louder where stressed, between two silences.
  var state = initRand(0)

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
  ##   Loud tone is stressed, and frame that hears edge of tone is less clear.
  for frame in 0 .. (spectrum.steps - STEPS_HEARD) div STEPS_FRAME:
    let
      step = frame * STEPS_FRAME + STEPS_HEARD div 2
      values = spectrum.values[step*BANDS..<(step+1)*BANDS]
      loudest = values.maxIndex
      place = (loudest - BAND_FIRST + BANDS_SOUND div 2) div BANDS_SOUND
    result.add(if values[loudest] < 0 or place notin 0..<SINGLES.len: Shares(silent: 1)
      else: Shares(silent: 0.05))
    if result[^1].silent < 1:
      result[^1].plain[SINGLES.toSeq[place]] = 0.75 + 0.02 * values[loudest]
      result[^1].stress = float32(ord(values[loudest] > LEVEL_STRESSED))


proc heardWhole(samples: seq[float32]): seq[Leaf] =
  ## Give leaves of speech as recording.
  let wave = Wave(samples: samples)
  wave.toSpectrum.hear.toHeards(wave).toLeaves


proc heardLive(
  samples: openArray[float32], lengths: proc (): int, pace = Pace.Quick
): seq[Leaf] =
  ## Give leaves of speech that comes in parts, each as long as `lengths` says.
  var
    listener = Listener(pace: pace)
    at = 0
  while at < samples.len:
    let next = min(samples.len, at + lengths())
    result.add listener.listen(samples.toOpenArray(at, next - 1), hear)
    at = next
  result.add listener.finish(hear)



suite "Internal: Listening":
  test "Recording of any length is heard in windows, with speech around each sound":
    # Each step names its own place here, so window that stands in wrong place shows.
    proc hearPlaces(spectrum: Spectrum): seq[Shares] =
      ## Give each frame its place in recording, then its distance to both ends of window.
      check spectrum.steps <= STEPS_WINDOW_MOST
      for step in countup(0, spectrum.steps - STEPS_HEARD, STEPS_FRAME):
        result.add Shares(silent: spectrum.values[step*BANDS])
        result[^1].plain[Sound.A] = float32(step)
        result[^1].plain[Sound.B] = float32(spectrum.steps - step)

    const lengths = [
      STEPS_HEARD - 1, STEPS_HEARD, STEPS_WINDOW_MOST - 1, STEPS_WINDOW_MOST,
      STEPS_WINDOW_MOST + 1, STEPS_WINDOW_MOST + 2, 2 * STEPS_WINDOW_MOST + 333, 27_001,
      25_100,  # Synthetic reading of earlier passage: in one piece, it needs over 7.6 GB (#1660).
    ]
    for steps in lengths:
      checkpoint $steps
      var spectrum = Spectrum(values: newSeq[float32](steps * BANDS))
      for step in 0..<steps: spectrum.values[step*BANDS] = float32(step)
      let shares = spectrum.hearWhole(hearPlaces)
      check shares.len == max(0, steps - STEPS_HEARD + STEPS_FRAME) div STEPS_FRAME
      for frame, share in shares:
        let place = frame * STEPS_FRAME
        if share.silent != float32(place): fail()
        if share.plain[Sound.A] < float32(min(place, STEPS_AROUND)): fail()
        if share.plain[Sound.B] < float32(min(steps - place, STEPS_AROUND)): fail()


  test "Speech in parts of any length gives leaves of whole speech":
    var state = initRand(0)
    for words in speechesRandom(SPEECHES):
      let
        samples = words.heardsSpoken.toSamples
        leaves = samples.heardWhole
      let spoken = words.heardsSpoken.toLeaves.toText
      check leaves.toText == spoken.multiReplace(("ii", "i"), ("uu", "u"))  # Each is one pitch.
      for pace in Pace:
        checkpoint $pace
        for _ in 1..PARTS:
          let most = state.sample([100, 1_000, PARTS_MOST])
          check samples.heardLive(proc (): int = state.rand(1..most), pace).toNif == leaves.toNif


  test "Speech gives leaves of whole speech too where pace changes between its parts":
    var state = initRand(0)
    for words in speechesRandom(SPEECHES):
      let samples = words.heardsSpoken.toSamples
      for _ in 1..PARTS:
        let most = state.sample([1_000, PARTS_MOST])
        var
          listener = Listener()
          leaves: seq[Leaf]
          at = 0
        while at < samples.len:
          let next = min(samples.len, at + state.rand(1..most))
          listener.pace = state.sample([Pace.Quick, Pace.Steady])
          leaves.add listener.listen(samples.toOpenArray(at, next - 1), hear)
          at = next
        leaves.add listener.finish(hear)
        check leaves.toNif == samples.heardWhole.toNif


  test "Steady pace hears half as often":
    let samples = "la,lojban.mi,klama,le,zarci".toHeards.toSamples
    var counts: array[Pace, int]
    for pace, count in counts.mpairs:
      proc hearCounted(spectrum: Spectrum): seq[Shares] =
        ## Count windows that listener asks for.
        inc counts[pace]
        spectrum.hear
      var listener = Listener(pace: pace)
      discard listener.listen(samples, hearCounted)
    check counts[Pace.Steady] > 2
    check counts[Pace.Quick] - 2 * counts[Pace.Steady] in 0..1  # Last window may be half of one.


  test "Sound that goes on gives leaves of whole speech, held or said again and again":
    # After 10 s of voice alone, nothing tells it from noise, so last pause may start early.
    func starts(leaves: seq[Leaf]): seq[(string, Moment)] =
      ## Give letters and start of each leaf but last.
      for leaf in leaves[0..^2]: result.add (leaf.letters, leaf.time_start)

    for is_held in [false, true]:
      for sound in [Sound.A, Sound.M, Sound.S]:
        for seconds in SECONDS_HELD:
          checkpoint $(is_held, sound, seconds)
          var
            samples = "ma".toHeards.toSamples
            state = initRand(0)
          samples.setLen samples.len - int(SECONDS_PAUSE * RATE)
          if is_held: samples.add(seconds, HEIGHT, sound.band.pitch, state)
          else:
            for _ in 1..int(seconds / (SECONDS_SOUND + SECONDS_GAP)):
              samples.add(SECONDS_GAP, 0, 0, state)
              samples.add(SECONDS_SOUND, HEIGHT, sound.band.pitch, state)
          samples.add "ke".toHeards.toSamples
          let leaves = samples.heardWhole
          check samples.heardLive(proc (): int = STEP).starts == leaves.starts
          check leaves.toText.replace(",", "").startsWith("ma")
          check leaves[^2].letters == "ke"


  test "Speech shorter than one window waits for its end, and empty one gives nothing":
    var listener = Listener()
    check listener.finish(hear).len == 0
    for letters in ["coi", "mi"]:
      let samples = letters.toHeards.toSamples
      check listener.listen(samples, hear).len == 0
      check listener.finish(hear).toText == letters & "."
    for count in [1, STEP div 2, STEP, WINDOW, STEPS_HEARD * STEP]:
      check newSeq[float32](count).heardLive(proc (): int = 7).len == 0


  test "Listener that finished is as new, at its pace":
    let samples = "la,lojban.mi,klama".toHeards.toSamples
    for pace in Pace:
      var
        listener = Listener(pace: pace)
        texts: seq[string]
      for _ in 1..2: texts.add(toNif(listener.listen(samples, hear) & listener.finish(hear)))
      check texts[0] == texts[1] and texts[0] == samples.heardWhole.toNif
      check listener.pace == pace


  test "Speech after pause stands behind speech before it, and is heard as alone":
    var state = initRand(0)
    for pace in Pace:
      var
        listener = Listener(pace: pace)
        leaves: seq[Leaf]
        length = 0  # Count samples of speeches that ended.
      check listener.pause(hear).len == 0 and int(listener.time) == 0
      for words in speechesRandom(SPEECHES):
        let
          samples = words.heardsSpoken.toSamples
          at = if leaves.len > 0: leaves[^1].finish else: 0
          next = listener.listen(samples, hear) & listener.pause(hear)
        for (leaf, alone) in zip(next, samples.heardLive(proc (): int = STEP, pace)):
          var moved = alone
          moved.start += at
          moved.finish += at
          moved.time_start = Moment(int(alone.time_start) + length div (RATE div 1_000))
          moved.time_finish = Moment(int(alone.time_finish) + length div (RATE div 1_000))
          check leaf == moved
        check next.len == samples.heardLive(proc (): int = STEP, pace).len
        leaves.add next

        # Silence between two speeches takes time, and gives no second pause.
        let silence = newSeq[float32](state.rand(RATE))
        check listener.listen(silence, hear).len == 0 and listener.pause(hear).len == 0
        length += samples.len + silence.len
      check leaves.toText.count("..") == 0


  test "Leaf comes soon after its syllable ends":
    for words in speechesRandom(SPEECHES):
      let samples = words.heardsSpoken.toSamples
      for pace in Pace:
        var
          listener = Listener(pace: pace)
          at = 0
        while at < samples.len:
          let next = min(samples.len, at + STEP)
          for leaf in listener.listen(samples.toOpenArray(at, next - 1), hear):
            check next div (RATE div 1_000) - int(leaf.time_finish) <= MILLISECONDS_LATE[pace]
          at = next


  test "Listener holds no more as speech goes on":
    when defined(js): skip()  # JavaScript tells no page how much memory it holds.
    else:
      func unpaused(samples: seq[float32]): seq[float32] =
        ## Drop silence at both ends, so nothing parts one round from next.
        samples[int(SECONDS_PAUSE*RATE)..<samples.len-int(SECONDS_PAUSE*RATE)]

      for speech in ["la,lojban.mi,klama,le,zarci", "ksksksksks", "ssssssssss", "aaaaaaaaaa"]:
        checkpoint speech
        var samples = speech.toHeards.toSamples
        if '.' notin speech: samples = samples.unpaused
        var
          listener = Listener()
          held: array[2, int]
        discard listener.listen("a".toHeards.toSamples.unpaused, hear)  # Syllable waits for end.
        for bytes in held.mitems:  # Listener is full long before first half ends.
          for _ in 0 .. SECONDS_LONG * RATE div samples.len div 2:
            discard listener.listen(samples, hear)
          bytes = getOccupiedMem()
        check held[1] - held[0] < BYTES_GROWN
