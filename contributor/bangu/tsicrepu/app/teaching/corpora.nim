## Keep prepared speech in files, and draw clips from it.
##   Speech of people holds chances that published model gives over whole recording.
##   Speech of voices holds sounds that its text says.
##     `Speech` holds one of both, so one file and one reader serve both.
##   Long speech is drawn more often, so each second of people comes as often as any other.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, math, random, sequtils]

import protobuf_serialization

import ../../src/tsicrepu
import ../../src/tsicrepu/listening {.all.}
import ../../src/tsicrepu/recognisers
import ./[clips, readings]
from ./corpora_schema import nil


const  #  Fix form of clips.
  STEPS_PEOPLE* = STEPS_BEFORE + STEPS_EACH + STEPS_AFTER + STEPS_MARGIN
    ## Fix steps of clip of people, i.e. of window that live listener hears.
  STEPS_AFTER_LEAST = 12  ## Fix least steps after frame that listener may judge, i.e. 0.12 s.
    ##   Listener waits for more today, so model also learns to be asked sooner.
  FRAMES_JUDGED* = STEPS_BEFORE div STEPS_FRAME ..<
      (STEPS_BEFORE + STEPS_EACH + STEPS_AFTER - STEPS_AFTER_LEAST) div STEPS_FRAME
    ## Name frames of that clip that listener may judge, which count more in course.
  STEPS_VOICES* = 800  ## Fix steps of clip of voices, which holds some sentences.
  SECONDS_GAP = 0.75  ## Bound quiet after each sentence of voice.
  DECIBELS_VOICE = -6.0..2.0  ## Bound height of one sentence beside others.
  FULL = 32_767  ## Fix greatest sample of 16 bits.

type  #  Define prepared speech.
  Speech* = corpora_schema.Speech  ## Define one speech with what it teaches.

  Corpora* = object  ## Define speeches of one kind, from any count of files.
    speeches: seq[Speech]
    finishes: seq[int]  ## Count samples of each speech and of those before it.

  Clip* = object  ## Define one clip, spoiled, with what it teaches.
    spectrum*: Spectrum
    chances*: seq[float32]  ## Hold `READINGS` chances for each frame, or nothing.
    sounds*: seq[int]  ## Hold readings of sounds said, or nothing.


func toBytes(samples: openArray[float32]): seq[byte] =
  ## Write samples in 16 bits, lowest byte first.
  for sample in samples:
    let whole = cast[uint16](int16(clamp(sample, -1, 1) * FULL))
    result.add [byte(whole and 0xff), byte(whole shr 8)]


func toSpeech*(samples: openArray[float32], frames: seq[Shares]): Speech =
  ## Make speech of people, whose chances stand in steps of 1/255.
  result.samples = samples.toBytes
  for shares in frames:
    for chance in shares.flat: result.chances.add byte(chance * 255 + 0.5)


func toSpeech*(samples: openArray[float32], sounds: seq[int]): Speech =
  ## Make speech of voice.
  Speech(samples: samples.toBytes, sounds: sounds.mapIt(byte(it)))


proc write*(speeches: seq[Speech], path: string) =
  ## Write speeches to file.
  writeFile(path, Protobuf.encode(corpora_schema.Corpus(speeches: speeches)))


proc add*(corpora: var Corpora, path: string) =
  ## Add speeches of file, but those of people that are shorter than one clip.
  ##   Raise `ValueError` where bytes hold no speech.
  let corpus =
    try: Protobuf.decode(cast[seq[byte]](readFile(path)), corpora_schema.Corpus)
    except SerializationError as error:
      raise newException(ValueError,
        "File should hold prepared speech; got `" & error.msg & "` for `" & path & "`.")
  for speech in corpus.speeches:
    let count = speech.samples.len div 2
    if speech.sounds.len == 0 and count <= (STEPS_PEOPLE + 2 * STEPS_FRAME) * STEP: continue
    corpora.finishes.add count + (if corpora.finishes.len > 0: corpora.finishes[^1] else: 0)
    corpora.speeches.add speech


func len*(corpora: Corpora): int = corpora.speeches.len
  ## Count speeches.


proc cut(speech: Speech; first, count: int): seq[float32] =
  ## Take samples of speech.
  cast[seq[char]](speech.samples[2*first ..< 2*(first+count)]).toSamples


proc finish(samples: seq[float32]; should_spoil: bool; state: var Rand): Spectrum =
  ## Give spectrum of clip, spoiled where asked.
  if not should_spoil: return Wave(samples: samples).toSpectrum
  result = Wave(samples: samples.spoil(state)).toSpectrum
  result.recolour(state)


proc drawPeople*(corpora: Corpora; should_spoil: bool; state: var Rand): Clip =
  ## Draw clip of people from any place of any speech.
  let
    speech = corpora.speeches[corpora.finishes.upperBound(state.rand(corpora.finishes[^1] - 1))]
    frames = (STEPS_PEOPLE - STEPS_HEARD) div STEPS_FRAME + 1
    count = min(
      (speech.samples.len div 2 div STEP - STEPS_PEOPLE) div STEPS_FRAME,
      speech.chances.len div READINGS - frames)  # Last places at which clip can start.
    first = state.rand(count)
  result.spectrum = speech.cut(first * STEPS_FRAME * STEP, STEPS_PEOPLE * STEP).finish(
    should_spoil, state)
  result.chances = speech.chances[first*READINGS ..< (first+frames)*READINGS].mapIt(float32(it))


proc drawVoices*(corpora: Corpora; should_spoil: bool; state: var Rand): Clip =
  ## Draw clip of whole sentences of voices, one after other, with quiet between them.
  var
    samples = newSeq[float32](STEPS_VOICES * STEP)
    at = state.rand(RATE)
  while true:
    let
      speech = state.sample(corpora.speeches)
      count = speech.samples.len div 2
    if at + count > samples.len:
      if result.sounds.len > 0: break
      at = 0  # First sentence is long, so it starts at once.
      if count > samples.len: continue
    let gain = float32(pow(10.0, state.rand(DECIBELS_VOICE) / 20))
    for i, sample in speech.cut(0, count): samples[at+i] = gain * sample
    result.sounds.add speech.sounds.mapIt(int(it))
    at += count + state.rand(int(SECONDS_GAP * RATE))
  result.spectrum = samples.finish(should_spoil, state)
