## Hold that clips give audio with chances and sounds of same moment, however they are drawn.
##   Speech here is made for each law: its chances and its loudness count its frames.
##   Files go through disk, since `prepare` writes them and `teach` reads them.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[math, os, random, sequtils, tempfiles, unittest]

import ../../app/teaching/[corpora, readings]
import ../../src/tsicrepu


const  #  Fix samples, and speech that laws draw from.
  CLIPS = 100  ## Count clips that each law draws.
  SEED = 919  ## Fix seed, so each run draws same clips.
  STEPS_LONG = 2_000  ## Fix steps of speech of people.
  STEPS_SENTENCE = [120, 300]  ## Fix steps of each sentence of voice.
  SAMPLES_FRAME = STEP * STEPS_FRAME  ## Count samples of one frame.
  LEVEL_LOUD = -8.0  ## Fix power of middle band between that of noise here and that of silence.


func countFrames(steps: int): int = (steps - STEPS_HEARD) div STEPS_FRAME + 1
  ## Count frames that model gives for steps.


func speechCounted(steps: int): Speech =
  ## Make speech whose audio is noise, and whose chance of silence counts frames in steps of 1/255.
  var
    state = initRand(steps)
    samples = newSeq[float32](steps * STEP)
    frames = newSeq[Shares](steps.countFrames)
  for sample in samples.mitems: sample = float32(state.rand(-0.5..0.5))
  for i, shares in frames.mpairs:
    shares.silent = float32(i mod 250) / 255
    shares.plain[Sound.A] = float32(i div 250) / 255
  samples.toSpeech(frames)


func place(clip: Clip): int =
  ## Read frame of speech where clip starts.
  let known = Phone(role: Role.Plain, sound: Sound.A).reading
  int(clip.chances[0]) + 250 * int(clip.chances[known])



suite "Internal: Corpora":
  setup:
    let
      directory = createTempDir("tsicrepu", "")
      path = directory / "speech.binpb"
    var
      corpora: Corpora
      state = initRand(SEED)

  teardown:
    removeDir(directory)


  test "Each reading of phones has number of its own":
    var numbers: seq[int]
    for role in Role:
      case role
      of Role.Silent: numbers.add Phone(role: Role.Silent).reading
      of Role.Foreign:
        for kind in Foreign:
          numbers.add Phone(role: Role.Foreign, kind: kind).reading
      of Role.Glide:
        for sound in Sound: numbers.add Phone(role: Role.Glide, sound: sound).reading
      of Role.Plain:
        for sound in Sound: numbers.add Phone(role: Role.Plain, sound: sound).reading
    check numbers.len == READINGS
    check numbers.deduplicate.len == READINGS
    check numbers.allIt(it in 0..<READINGS)


  test "Chance of symbol stands at its number":
    for symbol in ["<blk>", "ʔ", "a", "j", "w", "æ", "ç", "θ"]:
      let phone = symbol.toPhone
      var shares: Shares
      shares.add(phone, 1)
      for i, chance in shares.flat: check chance == (if i == phone.reading: 1 else: 0)


  test "Clip of people holds chances of same moment as its audio":
    let speech = speechCounted(STEPS_LONG)
    @[speech].write(path)
    corpora.add path
    let samples = cast[seq[char]](speech.samples).toSamples
    var places: seq[int]
    for _ in 1..CLIPS:
      let
        clip = corpora.drawPeople(false, state)
        first = clip.place
      places.add first
      check clip.sounds.len == 0
      check clip.chances.len == STEPS_PEOPLE.countFrames * READINGS
      check clip.spectrum.values == Wave(
        samples: samples[first*SAMPLES_FRAME ..< first*SAMPLES_FRAME+STEPS_PEOPLE*STEP]
      ).toSpectrum.values
    check places.min < STEPS_LONG div 20
    check places.max > (STEPS_LONG - STEPS_PEOPLE) div STEPS_FRAME - STEPS_LONG div 20


  test "Speech shorter than clip of people is left out":
    write(@[speechCounted(STEPS_PEOPLE), speechCounted(STEPS_LONG)], path)
    corpora.add path
    check corpora.len == 1


  test "Damaged file is refused, and empty one gives no speech":
    write(@[speechCounted(STEPS_LONG)], path)
    let whole = readFile(path)
    writeFile(path, whole[0 ..< whole.len div 2])
    expect ValueError: corpora.add path
    writeFile(path, "")
    corpora.add path
    check corpora.len == 0


  test "File that disk does not take whole is refused, however short it is":
    # `/dev/full` of Linux is disk that is always full.
    #   `writeFile` raises nothing there for up to 4,095 bytes (STYLE.md §7).
    expect IOError: write(@[Speech(samples: @[1'u8, 0'u8])], "/dev/full")


  test "Clip of voices holds whole sentences, with their sounds in order":
    var speeches: seq[Speech]
    for i, steps in STEPS_SENTENCE:
      let samples = cast[seq[char]](speechCounted(steps).samples).toSamples
      speeches.add samples.toSpeech(@[10 * i + 1, 10 * i + 2])
    speeches.write(path)
    corpora.add path
    for _ in 1..CLIPS:
      let clip = corpora.drawVoices(false, state)
      check clip.chances.len == 0
      check clip.spectrum.steps == STEPS_VOICES
      var steps = 0
      for i in countup(0, clip.sounds.high, 2):
        let sentence = clip.sounds[i] div 10
        check clip.sounds[i..i+1] == @[10 * sentence + 1, 10 * sentence + 2]
        steps += STEPS_SENTENCE[sentence]
      let loud = toSeq(0..<STEPS_VOICES).countIt(
        clip.spectrum.values[it*BANDS+BANDS div 2] > LEVEL_LOUD)
      check abs(loud - steps) <= 2 * clip.sounds.len  # Two steps hear past each end of sentence.


  test "Speech of file with half weight comes half as often":
    let samples = cast[seq[char]](speechCounted(STEPS_SENTENCE[0]).samples).toSamples
    for i in 0..1:
      write(@[samples.toSpeech(@[i])], path)
      corpora.add(path, 1 / (i + 1))
    var sounds: seq[int]
    while sounds.len < CLIPS: sounds.add corpora.drawVoices(false, state).sounds
    check abs(sounds.count(1) / sounds.len - 1/3) < 0.1


  test "Newest right reading of each sentence stands at age 0, and held one teaches nothing":
    let samples = newSeq[float32](1)
    var readings: seq[seq[seq[Speech]]]
    for i in 0 ..< 3 * STEP_HELD:  # Sentence `i` has `i mod 4` readings of two phrases each.
      readings.add toSeq(0 ..< i mod 4).mapIt(newSeqWith(2, samples.toSpeech(@[i, it])))
    let (ages, held) = readings.toAges
    check ages.len == 3
    for age, speeches in ages:
      var last = -1
      for speech in speeches:
        let (own, reading) = (int(speech.sounds[0]), int(speech.sounds[1]))
        check own >= last
        check own mod STEP_HELD != STEP_HELD - 1
        check reading == own mod 4 - 1 - age
        last = own
    for speech in held:
      check int(speech.sounds[0]) mod STEP_HELD == STEP_HELD - 1
      check int(speech.sounds[1]) == int(speech.sounds[0]) mod 4 - 1
    let sentences = toSeq(0..readings.high)
    check ages.concat.len == 2 * sentences.filterIt(it mod STEP_HELD != STEP_HELD - 1).mapIt(
      readings[it].len).sum
    check held.len == 2 * sentences.countIt(
      it mod STEP_HELD == STEP_HELD - 1 and readings[it].len > 0)


  test "Spoiled clip keeps its length, and each value is number":
    write(@[speechCounted(STEPS_LONG)], path)
    corpora.add path
    for _ in 1..CLIPS:
      let clip = corpora.drawPeople(true, state)
      check clip.spectrum.steps == STEPS_PEOPLE
      check clip.spectrum.values.allIt(it.classify in {fcNormal, fcNegZero, fcZero})


  test "Same seed draws same clips":
    write(@[speechCounted(STEPS_LONG)], path)
    corpora.add path
    var again = initRand(SEED)
    for _ in 1 .. CLIPS div 10:
      check corpora.drawPeople(true, state) == corpora.drawPeople(true, again)
