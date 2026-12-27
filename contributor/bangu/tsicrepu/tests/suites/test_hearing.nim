## Hold that chances over time become sounds that speaker said, by rules of CLL chapter 3.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, math, options, random, sequtils, strutils, unittest]

import ricysoho
import ../../src/tsicrepu
from ../../src/tsicrepu/hearing import Judge, Loudness, add, gather
import ./[recorder, speaker, words]


const  #  Bound corpus of random speech.
  SPEECHES = 300 div CASES_EACH  ## Count random speeches of real words.
  FRAMES_RANDOM = 200  ## Count frames of chances that follow no rule.
  FRAMES_SILENT = 50  ## Count frames of digital silence that opens recording.
  FRAMES_GAP = 2  ## Count frames where voice falls between two sounds, too few for pause.
  HEIGHT_WEAK = 0.0001  ## Fix height of voice that noise covers.


func shortened(heards: openArray[Heard]): seq[string] =
  ## Reduce speech to letters, with capital for stress, `?` for unclear sound, one pause in row.
  for heard in heards:
    let letters =
      if not heard.is_clear: $MARK_UNCLEAR
      elif heard.isStressed: toUpperAscii($heard.sound)
      else: $heard.sound
    if letters == "." and (result.len == 0 or result[^1] == "."): continue
    result.add letters


proc recorded(letters: string): Recording =
  ## Record symbols of phonetic alphabet, and space for pause.
  ##   Chance of each is 0.95, or what mark after it says: 0.8 `!`, 0.6 `?` and 0.4 `-`.
  var state = initRand(0)
  result.record(FRAMES_PAUSE, 0, state)
  for symbol in letters.split(' '):
    if symbol == "":
      result.record(FRAMES_PAUSE, 0, state)
      continue
    let
      share =
        case symbol[^1]
        of '!': 0.8
        of '?': 0.6
        of '-': 0.4
        else: 0.95
      first = result.frames.len
    result.record(FRAMES_SOUND, 0.1, state)
    result.frames[first] = Shares(silent: float32(1 - share))
    result.frames[first].add(symbol.strip(chars = {'!', '?', '-'}).toPhone, share)
  result.record(FRAMES_PAUSE, 0, state)


proc heardsFrom(letters: string): string = letters.recorded.heards.shortened.join.toLowerAscii
  ## Record symbols, and spell what is heard.


func heardsHeld(groups: openArray[tuple[sound: Sound, is_glide: bool, count: int]]): seq[Heard] =
  ## Record sounds, each of which chances show in each of its frames, and hear them.
  var
    recording = Recording()
    state = initRand(0)
  recording.record(FRAMES_PAUSE, 0, state)
  for (sound, is_glide, count) in groups:
    let first = recording.frames.len
    recording.record(count, HEIGHT, state)
    for shares in recording.frames.toOpenArray(first, recording.frames.high).mitems:
      shares.silent = 0.05
      if is_glide: shares.glide[sound] = 0.95 else: shares.plain[sound] = 0.95
  recording.record(FRAMES_PAUSE, 0, state)
  recording.frames.toHeards(recording.wave)


proc chancesSpoiled(height, height_noise: float; spoil: proc (recording: var Recording, at: int)):
    Chances =
  ## Record twenty syllables, one sound of which is unclear, spoil it, and give its chances.
  ##   That sound and first one are `height` loud, so first one alone tells no usual loudness.
  var
    recording = Recording()
    state = initRand(1)
    at = 0
  recording.record(FRAMES_PAUSE, 0, state)
  for i in 0..<20:
    let first = recording.frames.len
    recording.record(FRAMES_SOUND, if i in {0, 10}: height else: 0.1, state)
    recording.frames[first+2] = Shares(silent: 0.05)
    if i == 10:
      at = first + 2
      recording.frames[at].plain[Sound.E] = 0.55
      recording.frames[at].plain[Sound.I] = 0.4
    else:
      let sound = if i mod 2 == 0: Sound.A else: Sound.M
      recording.frames[first+2].plain[sound] = 0.95
  recording.record(FRAMES_PAUSE, 0, state)
  for sample in recording.wave.samples.mitems: sample += float32(height_noise * state.gauss())
  recording.spoil(at)
  let unclears = recording.heards.filterIt(not it.is_clear)
  doAssert unclears.len == 1, "One sound should be unclear; got `" & $unclears.len & "`."
  unclears[0].chances



suite "Chapter 3":
  test "Section 3.2":
    check "p ʰ e t h a k h o".heardsFrom == "petako"  # 3.2: breath is part of stop.
    check "k? h a".heardsFrom == "??a"  # 3.2: breath follows stop alone.
    check "s h a".heardsFrom == "s?a"  # 3.2
    check "a ʔ e".heardsFrom == "a.e"  # 3.2: glottal stop is pause.
    check "a ʔ? ʔ e".heardsFrom == "a.e"  # 3.2: one stop, heard clearly in part.
    for (symbols, letters) in {"ʔ a": "a", "ʔ? a": "?a", "ʔ j a": "ia", "ʔ": ""}:
      check symbols.heardsFrom == letters  # 3.3: speech may open with glottal stop.


  test "Section 3.4":
    for sound in SOUNDS_DIPHTHONG:
      let
        speech = [heard(sound), heard(Sound.Pause), heard(Sound.M), heard(sound)]
        recording = speech.toRecording
        heards = recording.heards
      check heards[0].is_clear and heards[0].sound == sound  # 3.4
      let letters = $sound
      if letters[0] in {'a', 'e', 'o'}:
        check heards.shortened == [letters, ".", "m", letters]  # 3.4
      elif sound == Sound.Ii: check heards.shortened == ["ii", ".", "m", "i"]  # 3.2: `m` is soft.
      else:  # After consonant, only name holds these (3.4), and soft consonant sounds alike (3.2).
        check heards.shortened == [letters, ".", "m", "?", letters[1..1]]
    check "m j? i".heardsFrom == "mi"  # 3.2
    check "m w? a".heardsFrom == "m?a"  # 3.4


  test "Section 3.5":
    check "a h i".heardsFrom == "a'i"  # 3.5
    check "h i".heardsFrom == "?i"  # 3.5: apostrophe joins two vowels, and opens no word.
    check "a h m i".heardsFrom == "a?mi"  # 3.5
    for symbols in ["a h? h i", "a h h? i"]:
      check symbols.heardsFrom == "a'i"  # 3.5: one breath, heard clearly in part.
    check "a h".heardsFrom == "a?"  # 3.5


  test "Section 3.6":
    for symbols in ["m i s s i", "m i s? s i", "m i s s? i"]:
      check symbols.heardsFrom == "misi"  # 3.6, rule 1
    for a in SOUNDS_CONSONANT:
      for b in SOUNDS_CONSONANT:
        let
          speech = [heard(Sound.A), heard(a), heard(b), heard(Sound.A)]
          recording = speech.toRecording
          heards = recording.heards
        if a == b: check heards.shortened == ["a", $a, "a"]  # 3.6, rule 1
        else:
          check heards.allIt(it.is_clear) == isPairPermissible(($a)[0], ($b)[0])  # 3.6, rules 2-4
    check "a b! f a".heardsFrom == "a?fa"  # 3.6: less sure one is doubted.
    check "a b f! a".heardsFrom == "ab?a"  # 3.6


  test "Section 3.8":
    check "m ɪ p".heardsFrom == "m?p"  # 3.8: buffer vowel, or `i` said loosely.
    check "a ɪ".heardsFrom == "ai"  # 3.4
    check "a ɪ?".heardsFrom == "?"  # `a` and `ai` stay apart only where glide is sure.


  test "Section 3.9":
    # Model gives chance of stress on each vowel, so words give back stress that speaker put.
    for words in speechesRandom(SPEECHES):
      let
        speech = words.heardsSpoken
        recording = speech.toRecording
      check recording.heards.shortened == speech.shortened  # 3.9
    let buffered = [heard(Sound.A), heard(Sound.M), heard(Sound.Y, true), heard(Sound.M),
        heard(Sound.A)].toRecording
    check buffered.heards[2].stress == some(Percent(0))  # 3.9: `y`.
    var loud = heard(Sound.M)
    loud.stress = some(Percent(100))
    let closed = [heard(Sound.A), heard(Sound.M), heard(Sound.A), loud].toRecording
    check closed.heards.allIt(not it.isStressed)  # 3.9: of vowel alone.


  test "Section 3.10":
    check "ʃ o w ʃ o ʊ h o ʊ".heardsFrom == "coco'o"  # 3.10: off-glide of `o` is no sound.
    check "k æ t".heardsFrom == "k?t"  # 3.10: `æ` is no lojban sound.
    for symbols in ["æ", "a æ", "æ  a", "a æ  æ a"]:  # 3.10: foreign sound beside pause stays.
      check symbols.heardsFrom == symbols.multiReplace(("  ", "."), (" ", ""), ("æ", "?"))



suite "Internal: Hearing":
  test "Sound under least chance is unclear, vowel or consonant as its chances say":
    for sound in SOUNDS_VOWEL + SOUNDS_CONSONANT:
      var recording = [heard(Sound.A), heard(Sound.Pause), heard(sound)].toRecording
      for shares in recording.frames.toOpenArray(recording.frames.len div 2,
          recording.frames.high).mitems:
        shares.plain[sound] = shares.plain[sound] * (CHANCE_CLEAR - 0.05) / 0.95
      let last = recording.heards[^1]
      check not last.is_clear
      check last.as_nucleus == (sound in SOUNDS_VOWEL)


  test "Chance of stress is that of model where vowel is clearest, clear vowel or not":
    for is_clear in [false, true]:
      for clearest in 0..2:
        var
          recording = Recording()
          state = initRand(0)
        recording.record(FRAMES_PAUSE, 0, state)
        let first = recording.frames.len
        recording.record(FRAMES_SOUND, HEIGHT, state)
        for i in 0..2:
          var shares = Shares(silent: 0.05, stress: if i == clearest: 0.42 else: 0.99)
          shares.plain[Sound.A] = if i != clearest: 0.55 elif is_clear: 0.95 else: 0.6
          recording.frames[first+i] = shares
        recording.record(FRAMES_PAUSE, 0, state)
        let heards = recording.heards
        check heards.len == 1 and heards[0].is_clear == is_clear
        check heards[0].stress == some(Percent(42))


  test "Stress of diphthong is that of its full vowel, though its other part is clearer":
    for (symbols, letters) in {"a ɪ": "ai", "e i": "ei", "o i": "oi", "w a": "ua", "j e": "ie"}:
      checkpoint letters
      var recording = symbols.recorded
      let places = toSeq(0..recording.frames.high).filterIt(recording.frames[it].silent < 0.5)
      check places.len == 2
      let full = places[ord(symbols[0] in {'w', 'j'})]
      for place in places: recording.frames[place].stress = if place == full: 0.9 else: 0.1
      for sound in Sound: recording.frames[full].plain[sound] *= 0.9
      let heards = recording.heards
      check heards.shortened == @[letters.toUpperAscii]
      check heards[0].stress == some(Percent(90))


  test "Stress of vowel hangs on no other sound, and on no loudness":
    var
      recording = Recording()
      state = initRand(0)
    recording.record(FRAMES_PAUSE, 0, state)
    recording.record(Sound.A, 0.95, FRAMES_SOUND, HEIGHT, state, 0.3)
    recording.record(FRAMES_GAP, 0.01, state)
    recording.record(Sound.E, 0.95, FRAMES_SOUND, 4 * HEIGHT, state, 0.2)
    recording.record(FRAMES_PAUSE, 0, state)
    recording.record(Sound.I, 0.95, FRAMES_SOUND, HEIGHT / 4, state, 0.9)  # Alone between pauses.
    recording.record(FRAMES_PAUSE, 0, state)
    check recording.heards.filterIt(it.isNucleus).mapIt(it.stress) ==
        [30, 20, 90].mapIt(some(Percent(it)))


  test "Sound that takes no stress has none, whatever model gives there":
    for (sound, chance, stress) in [
      (Sound.Y, 0.95, some(Percent(0))),  # 3.9: `y` never has stress.
      (Sound.Y, 0.6, none(Percent)),  # Likely `y`, so nothing tells.
      (Sound.M, 0.95, none(Percent)),
      (Sound.M, 0.6, none(Percent)),  # Unclear consonant makes no syllable.
    ]:
      var
        recording = Recording()
        state = initRand(0)
      recording.record(FRAMES_PAUSE, 0, state)
      recording.record(sound, chance, FRAMES_SOUND, HEIGHT, state, 0.95)
      recording.record(FRAMES_PAUSE, 0, state)
      check recording.heards.mapIt(it.stress) == @[stress]
    var glide = "k w a".recorded  # Glide after consonant can be soft consonant (3.2, 3.4).
    for shares in glide.frames.mitems: shares.stress = 0.95
    check glide.heards.mapIt((it.is_clear, it.stress)) == @[
      (true, none(Percent)), (false, none(Percent)), (true, some(Percent(95)))]
    for sound in [Sound.Iy, Sound.Uy]:  # 3.9: syllable that contains `y`.
      let heards = [heard(sound, true)].toRecording.heards
      check heards.mapIt(it.stress) == @[some(Percent(0))]


  test "Syllable settles once sound after next vowel ends, and waits for no stress after it":
    # Two syllables, then sound that ends second vowel: first leaf should be there by then.
    var
      recording = Recording()
      state = initRand(0)
      judge = Judge()
      collector = Collector()
      loudness = Loudness()
      count = 0  # Leaves of syllables so far.
    recording.record(FRAMES_PAUSE, 0, state)
    for sound in [Sound.M, Sound.A, Sound.M, Sound.E, Sound.M]:
      recording.record(heard(sound), state)
    loudness.add(recording.wave.levels, recording.wave.lift.levels)
    let last = recording.frames.len - FRAMES_SOUND  # Frame that gives third `m`.
    for shares in recording.frames[0..last+1]:
      for heard in judge.gather(shares, loudness): count += collector.gather(heard).len
    check count == 1


  test "Unclear glottal stop parts no vowels, as only clear one is pause":
    var
      recording = Recording()
      state = initRand(0)
    recording.record(FRAMES_PAUSE, 0, state)
    recording.record(Sound.A, 0.95, FRAMES_SOUND, HEIGHT, state)
    let first = recording.frames.len
    recording.record(Sound.Pause, 0.35, FRAMES_SOUND, HEIGHT, state)
    for sound in [Sound.A, Sound.E]: recording.frames[first].plain[sound] = 0.3
    recording.record(Sound.A, 0.95, FRAMES_SOUND, HEIGHT, state)
    recording.record(FRAMES_PAUSE, 0, state)
    let heards = recording.heards
    check heards.mapIt(it.is_clear) == @[true, false, true]
    check heards.allIt(it.stress.isSome)


  test "Quiet makes pause from 150 ms on, and frame that is mostly silence holds no sound":
    for (count, letters) in {6: "aa", 9: "a.a"}:  # Two steps to frame.
      var
        recording = Recording()
        state = initRand(0)
      recording.record(FRAMES_PAUSE, 0, state)
      recording.record(heard(Sound.A), state)
      recording.record(count, 0, state)
      recording.record(heard(Sound.A), state)
      recording.record(FRAMES_PAUSE, 0, state)
      check recording.heards.shortened.join == letters
    check "a m- a".heardsFrom == "aa"


  test "Speech ends in one pause, which holds time where it starts":
    for (count, start) in {FRAMES_PAUSE: 390, 2: 430}:  # Long quiet gives it, else end of audio.
      var
        recording = Recording()
        state = initRand(0)
      recording.record(FRAMES_PAUSE, 0, state)
      recording.record(heard(Sound.A), state)
      recording.record(count, 0, state)
      let heards = recording.frames.toHeards(recording.wave)
      check heards.shortened == ["a", "."]
      check abs(int(heards[1].time_start) - start) <= 10
      check heards[1].time_finish == heards[1].time_start
      check heards[0].time_finish == heards[1].time_start


  test "Pause that opens with unclear glottal stop holds time where it starts too":
    var
      recording = Recording()
      state = initRand(0)
    recording.record(FRAMES_PAUSE, 0, state)
    for (sound, chance) in {Sound.A: 0.95, Sound.Pause: 0.6}:
      recording.record(sound, chance, FRAMES_SOUND, HEIGHT, state)
    recording.record(FRAMES_PAUSE, 0, state)
    recording.record(Sound.A, 0.95, FRAMES_SOUND, HEIGHT, state)
    recording.record(FRAMES_PAUSE, 0, state)
    let heards = recording.heards
    check heards.shortened == ["a", ".", "a"]
    check heards[1].time_finish == heards[1].time_start


  test "Voice that says nothing for 1 s makes pause too, since noise may hide quiet":
    for (count, letters) in {48: "aa", 52: "a.a"}:  # Two steps to frame.
      var
        recording = Recording()
        state = initRand(0)
      recording.record(FRAMES_PAUSE, 0, state)
      recording.record(Sound.A, 0.95, count, HEIGHT, state)
      recording.record(Sound.A, 0.95, FRAMES_SOUND, HEIGHT, state)
      recording.record(FRAMES_PAUSE, 0, state)
      check recording.heards.shortened.join == letters


  test "Sound that comes again is one with first for 1 s, and next one after it":
    for (count, sounds) in {4: 1, 8: 1, 10: 2, 18: 2, 20: 3}:  # Each lasts 120 ms.
      var
        recording = Recording()
        state = initRand(0)
      recording.record(FRAMES_PAUSE, 0, state)
      for _ in 1..count: recording.record(Sound.S, 0.95, FRAMES_SOUND, HEIGHT, state)
      recording.record(FRAMES_PAUSE, 0, state)
      check recording.heards.len == sounds


  test "Glide after vowel is part of it, however long vowel lasts":
    for count in [FRAMES_SOUND, 50, 52, 60, 75, 95]:  # Two steps to frame, so 1.9 s at most.
      checkpoint $count
      let
        drawn = [(Sound.C, false, FRAMES_SOUND), (Sound.O, false, count),
          (Sound.I, true, FRAMES_SOUND)]
        idle = [(Sound.G, false, FRAMES_SOUND), (Sound.O, false, count),
          (Sound.U, true, FRAMES_SOUND)]
      check drawn.heardsHeld.shortened == ["c", "oi", "."]
      check idle.heardsHeld.shortened == ["g", "o", "."]


  test "Sound that is held gives pause where its first second ends, once next one passes":
    for (count, time) in {90: 1_800, 105: 1_000, 150: 1_000}:  # Two steps to frame.
      let heards = [(Sound.A, false, count)].heardsHeld
      checkpoint $heards
      check heards.shortened == ["a", "."]
      check abs(int(heards[1].time_start) - int(heards[0].time_start) - time) <= 20


  test "Audio that ends inside sound that is held gives it once":
    for count in [40, 60, 150]:
      var
        recording = Recording()
        state = initRand(0)
      recording.record(FRAMES_PAUSE, 0, state)
      recording.record(count, HEIGHT, state)
      for shares in recording.frames.toOpenArray(FRAMES_PAUSE, recording.frames.high).mitems:
        shares.silent = 0.05
        shares.plain[Sound.A] = 0.95
      check recording.frames.toHeards(recording.wave).shortened == ["a", "."]


  test "Quiet between words is heard though recording holds digital silence too":
    var
      recording = Recording()
      state = initRand(0)
    recording.record(FRAMES_SILENT, 0, state)
    recording.record(Sound.A, 0.95, FRAMES_SOUND, HEIGHT, state)
    recording.record(FRAMES_PAUSE, 0, state)
    recording.record(Sound.A, 0.95, FRAMES_SOUND, HEIGHT, state)
    recording.record(FRAMES_PAUSE, 0, state)
    for i in 0 ..< SAMPLES_AHEAD + FRAMES_SILENT * SAMPLES_FRAME: recording.wave.samples[i] = 0
    check recording.heards.shortened == ["a", ".", "a"]


  test "Unclear sound names its likeliest one as guess, and glottal stop names none":
    for sound in SOUNDS_VOWEL + SOUNDS_CONSONANT:
      var
        recording = Recording()
        state = initRand(0)
      recording.record(FRAMES_PAUSE, 0, state)
      recording.record(sound, 0.6, FRAMES_SOUND, HEIGHT, state)
      recording.record(FRAMES_PAUSE, 0, state)
      check recording.heards.filterIt(not it.is_clear).mapIt(it.guess) == [some(sound)]
    let stop = "ʔ? a".recorded.heards.filterIt(not it.is_clear)
    check stop.mapIt(it.guess) == [none(Sound)]  # Period in text would claim pause.
    let diphthong = "a ɪ?".recorded.heards.filterIt(not it.is_clear)
    check diphthong.mapIt(it.guess) == [some(Sound.Ai)]


  test "Weak sound stands where surer one near it shows that somebody spoke":
    # Each row holds chance of weak sound, frames to surer one, height of voice, and what is heard.
    for (chance, distance, height, letters) in [
      (CHANCE_SAID + 0.01, 0, HEIGHT, "?"), (CHANCE_SAID - 0.01, 0, HEIGHT, ""),
      (0.2, 24, HEIGHT, "?a"), (0.2, 26, HEIGHT, "a"),
      (0.2, 7, HEIGHT_WEAK, "?.a"), (0.2, 8, HEIGHT_WEAK, "a"),
    ]:
      for is_after in [false, true]:
        var
          recording = Recording()
          state = initRand(0)
        recording.record(FRAMES_PAUSE, 0, state)
        let first = recording.frames.len
        recording.record(max(FRAMES_SOUND, distance) + FRAMES_SOUND, height, state)
        recording.record(FRAMES_PAUSE, 0, state)
        let (weak, sure) = if is_after: (first + distance, first) else: (first, first + distance)
        if distance > 0: recording.frames[sure].plain[Sound.A] = 0.95
        recording.frames[sure].silent = 0.05
        recording.frames[weak].plain[Sound.E] = chance
        recording.frames[weak].silent = 0.3
        checkpoint $(chance, distance, height, is_after)
        let heard = recording.heards.shortened.join
        check heard == (if is_after: letters.reversed.join else: letters)


  test "Weak sound needs voice quarter of way up from noise to loud voice":
    for (height, letters) in {0.001: "a", 0.004: "?a"}:  # About 15% and 40% of way up, in dB.
      var
        recording = Recording()
        state = initRand(0)
      recording.record(FRAMES_PAUSE, 0, state)
      recording.record(Sound.E, 0.3, 20, height, state)
      recording.record(Sound.A, 0.95, FRAMES_SOUND, HEIGHT, state)
      recording.record(FRAMES_PAUSE, 0, state)
      check recording.heards.shortened.join.replace(".", "").toLowerAscii == letters


  test "Pause after weak sound stays after it, though surer one shows only later that it stands":
    var
      recording = Recording()
      state = initRand(0)
    recording.record(FRAMES_PAUSE, 0, state)
    recording.record(Sound.A, 0.95, 32, HEIGHT, state)
    recording.record(Sound.E, 0.3, 1, HEIGHT, state)
    recording.record(FRAMES_PAUSE, 0, state)
    recording.record(Sound.A, 0.95, FRAMES_SOUND, HEIGHT, state)
    recording.record(FRAMES_PAUSE, 0, state)
    check recording.heards.shortened.join == "a?.a"


  test "Sound starts where its audio does":
    let recording = [heard(Sound.A), heard(Sound.Pause), heard(Sound.M), heard(Sound.A)].toRecording
    var starts: seq[int]
    for heard in recording.heards:
      if heard.sound != Sound.Pause: starts.add int(heard.time_start) div 10
    let levels = recording.wave.levels
    for start in starts[0..1]:  # Each comes after quiet, so loudness rises with it.
      check levels[start+1] > -30 and levels[start-2] < -60


  test "Times follow each other, and chances are 100 in all, whatever chances come in":
    var state = initRand(0)
    for _ in 1..20:
      var recording = Recording()
      recording.record(FRAMES_RANDOM, 0.1, state)
      for shares in recording.frames.mitems:
        shares.silent = float32(state.rand(1.0))
        for _ in 1..3: shares.plain[state.sample({Sound.Apostrophe..Sound.Y})] +=
            float32(state.rand(0.5))
        shares.glide[state.sample([Sound.I, Sound.U])] += float32(state.rand(0.5))
        shares.foreign[Foreign(state.rand(1))] += float32(state.rand(0.3))
      let heards = recording.heards
      check heards.len > FRAMES_RANDOM div 10
      for i, heard in heards:
        check int(heard.time_start) <= int(heard.time_finish)
        if i > 0: check int(heards[i-1].time_finish) <= int(heard.time_start)
        if heard.is_clear and heard.sound == Sound.Pause:
          check heard.time_finish == heard.time_start
        if not heard.is_clear: check heard.chances.sum == 100


  test "Likeliest reason is what spoiled sound":
    func keep(recording: var Recording, at: int) = discard
      ## Leave recording as spoken.

    func estrange(recording: var Recording, at: int) =
      ## Give sound at `at` chances of consonant that lojban lacks.
      recording.frames[at] = Shares(silent: 0.1, foreign: [false: 0.0, true: 0.9])

    func hum(recording: var Recording, at: int) =
      ## Add low pitch under whole recording, as loud as its voice.
      for i, sample in recording.wave.samples.mpairs:
        sample += float32(0.1 * sin(2 * PI * 50 * float(i) / RATE))

    func cut(recording: var Recording, at: int) =
      ## Cut audio around `at` to digital silence, 125 ms long.
      let middle = SAMPLES_AHEAD + at * SAMPLES_FRAME
      for i in middle - 1_000 .. middle + 1_000: recording.wave.samples[i] = 0

    func cutLater(recording: var Recording, at: int) =
      ## Cut audio to digital silence from 100 ms to 200 ms after `at`.
      let first = SAMPLES_AHEAD + (at + 5) * SAMPLES_FRAME
      for i in first ..< first + 5 * SAMPLES_FRAME: recording.wave.samples[i] = 0

    for (reason, chances) in {
      Reason.Blend: chancesSpoiled(0.1, 0, keep),
      Reason.Cut: chancesSpoiled(0.1, 0.0001, cut),
      Reason.Foreign: chancesSpoiled(0.1, 0, estrange),
      Reason.Noise: chancesSpoiled(0.1, 0.1, keep),
      Reason.Quiet: chancesSpoiled(0.0005, 0.002, keep),
    }.toSeq & @[(Reason.Blend, chancesSpoiled(0.1, 0, hum))]:
      checkpoint($reason & ": " & $chances)
      check Reason(chances.maxIndex) == reason
    check chancesSpoiled(0.1, 0.0001, cutLater)[Reason.Cut] == 0  # Sound itself lost nothing.


  test "Quiet word is told from its speech, and not from its own loudness":
    var
      recording = Recording()
      state = initRand(1)
    recording.record(FRAMES_PAUSE, 0, state)
    for i in 0..<30:
      let
        sound = if i mod 2 == 0: Sound.M else: Sound.A
        chance = if i == 28: 0.55 else: 0.95
      recording.record(sound, chance, FRAMES_SOUND, if i < 20: 0.1 else: 0.0005, state)
    recording.record(FRAMES_PAUSE, 0, state)
    for sample in recording.wave.samples.mitems: sample += float32(0.002 * state.gauss())
    let unclears = recording.heards.filterIt(not it.is_clear)
    check unclears.len == 1
    check Reason(unclears[0].chances.maxIndex) == Reason.Quiet


  test "Recording that opens inside sound may have lost part of it":
    for is_cut in [false, true]:
      checkpoint $is_cut
      var
        recording = Recording()
        state = initRand(0)
      if not is_cut: recording.record(FRAMES_PAUSE, 0, state)
      recording.record(FRAMES_SOUND, 0.1, state)
      recording.frames[^FRAMES_SOUND].plain[Sound.A] = 0.6
      recording.frames[^FRAMES_SOUND].silent = 0
      if is_cut:  # Voice fills audio before first frame too.
        for i in 0..<SAMPLES_AHEAD:
          recording.wave.samples[i] = recording.wave.samples[i+SAMPLES_AHEAD]
      recording.record(heard(Sound.A), state)  # Clear sound shows that somebody spoke.
      recording.record(FRAMES_PAUSE, 0, state)
      check (recording.heards[0].chances[Reason.Cut] > 0) == is_cut


  test "Recording with no sound gives none":
    let silence = newSeq[Heard]().toRecording
    check silence.heards.len == 0
    check newSeq[Shares]().toHeards(Wave()).len == 0


  test "Frames that run past their wave are refused":
    let recording = [heard(Sound.A)].toRecording
    expect AssertionDefect: discard recording.frames.toHeards(Wave())
