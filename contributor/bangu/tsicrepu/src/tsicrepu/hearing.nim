## Judge chances of phonetic symbols over time, and give each sound heard.
##   Authority is `The Complete Lojban Language` (CLL), chapter 3; figures are measured.
##   Sound is clear where its chance reaches `CHANCE_CLEAR`, and unclear else.
##     Unclear one gives chance of each likely reason, and never likely sound (#919).
##   Rules of lojban then settle what no single chance tells, in order of `settle`:
##
##   |------------------------------------------------------|-----------|
##   | Heard                                                | CLL       |
##   |------------------------------------------------------|-----------|
##   | breath after `p`, `t` or `k` is part of it           | 3.2       |
##   | same consonant twice is one                          | 3.6       |
##   | `a`, `e` or `o` then `i`, and `a` then `u`, are one  | 3.4       |
##   | glide after any other vowel says nothing             | 3.4, 3.10 |
##   | glide before vowel, right after pause, is one with it| 3.4       |
##   | glide between consonant and `i` softens consonant    | 3.2       |
##   | glide between consonant and other vowel is unclear   | 3.2, 3.4  |
##   | glide before no vowel is unclear, as buffer may be it| 3.8       |
##   | `'` that stands between no two vowels is unclear     | 3.5       |
##   | less sure one of forbidden pair is unclear           | 3.6       |
##   |------------------------------------------------------|-----------|
##
##   Glide after consonant may be soft consonant, or diphthong that only names hold (3.4).
##     Nothing tells them apart, so it is marked; 17 recordings hold 2 such places.
##   Triple of consonants raises no doubt, since name may hold any whose pairs are permitted (3.7).
##   Pause is quiet of `QUIET_PAUSE` steps, or glottal stop (3.2).
##     Output gave pause at 24 of 33 written periods, and at 2 of 482 places inside words.
##     Between two words, 21 of 160 places took one, where speaker may pause (4.9, rule 1).
##   Stress is relative loudness of nucleus (3.9), so it is told from neighbours alone, as chance.
##     Curve is logistic fit to 125 nuclei of brivla, 112 of them by one speaker.
##     At 70%, it found 40 of 62 stressed syllables of brivla, and took 5 of 53 others for stressed.
##     Length told nothing: longest of neighbours was stressed vowel less often than other one.
##     Syllable alone between two pauses has no neighbour, so it has no chance.
##   Each count here is of 17 recordings, on 2026-12-22 (`PROVENANCE.md`, Hearing and Figures).
##   Whole recording is judged at once, since levels of quiet and of voice come from all of it.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, math, options]

from ricysoho import isPairPermissible  # Parser holds rules of 3.6, so nothing here copies them.
import ./[leaves, phones, sounds, waves]


const  #  Fix bounds, each chosen on 17 recordings of 2 speakers; none was tried on other speech.
  CHANCE_CLEAR* = 0.7  ## Fix least chance of clear sound.
  SILENT_MOST = 0.5  ## Fix chance of silence that no sound reaches.
  STEPS_FRAME* = 2  ## Fix steps of 10 ms that one frame of shares covers.
  STEPS_AHEAD = 3  ## Fix steps before those of first frame, which hears them and 4 after it.
  QUIET_PAUSE* = 15  ## Fix least steps of quiet that make pause, i.e. 150 ms.
  QUIET_SHARE = 0.25  ## Fix height of quiet between noise and voice, both in dB.
  DEPTH_MOST = 60.0  ## Bound dB from voice down to noise, since digital silence has no level.
  STRESS_EVEN = 0.50  ## Fix log odds of stress on nucleus as loud as its louder neighbour.
  STRESS_SLOPE = 0.51  ## Fix log odds that each dB above louder neighbour adds.
  STEPS_NUCLEUS = 10  ## Fix steps from start of nucleus where its loudness is read.
  STEPS_ONSET = 5  ## Fix steps before next sound that already belong to it.
  REACH = 2  ## Fix steps around sound that its loudness is read from.
  LOST_LEVEL = -100.0  ## Fix level that no microphone gives, so audio there is lost.
  UNCLEAR_USUAL = 0.15  ## Fix share of sounds that clean speech leaves unclear, or gets wrong.
  LOST_REACH = 6  ## Fix steps on each side of sound where lost audio counts, i.e. 60 ms.

  DIPHTHONGS_CLOSING = [
    (Sound.A, Sound.I, Sound.Ai), (Sound.E, Sound.I, Sound.Ei), (Sound.O, Sound.I, Sound.Oi),
    (Sound.A, Sound.U, Sound.Au),
  ]
    ## List diphthongs whose glide closes them (3.4).
  DIPHTHONGS_OPENING = [
    (Sound.I, Sound.A, Sound.Ia), (Sound.I, Sound.E, Sound.Ie), (Sound.I, Sound.I, Sound.Ii),
    (Sound.I, Sound.O, Sound.Io), (Sound.I, Sound.U, Sound.Iu), (Sound.I, Sound.Y, Sound.Iy),
    (Sound.U, Sound.A, Sound.Ua), (Sound.U, Sound.E, Sound.Ue), (Sound.U, Sound.I, Sound.Ui),
    (Sound.U, Sound.O, Sound.Uo), (Sound.U, Sound.U, Sound.Uu), (Sound.U, Sound.Y, Sound.Uy),
  ]
    ## List diphthongs whose glide opens them (3.4).

type  #  Define what judge holds between its stages.
  Judged = object  ## Define sound as judged so far.
    sound: Sound  ## Name likeliest sound, whether clear or not.
    as_nucleus, is_clear, is_glide: bool
    shares: Shares  ## Hold highest chance of each reading while sound lasted.
    start, finish: int  ## Give steps of 10 ms.

  Loudness = object  ## Define levels that whole recording is judged against, in dB.
    levels: seq[float]
    quiet: float  ## Give level that parts quiet from voice.
    levels_lifted: seq[float]  ## Give levels of lifted wave, which tell how noise hides sounds.
    noise_lifted, usual_lifted: float  ## Give level of noise, and of middle sound, both lifted.



#[ Loudness ]#

func quantile(values: openArray[float], share: float): float =
  ## Read value that `share` of values stand below.
  if values.len == 0: LEVEL_LEAST else: values.sorted[int(share*float(values.high))]


func highest(levels: openArray[float]; start, finish: int): float =
  ## Read highest level from `start` to `finish`, and `REACH` steps beyond.
  result = LEVEL_LEAST
  for step in max(0, start - REACH)..min(levels.high, finish + REACH):
    result = max(result, levels[step])


func initLoudness(wave: Wave): Loudness =
  ## Read levels of recording, and bound of quiet between its noise and its voice.
  result = Loudness(levels: wave.levels, levels_lifted: wave.lift.levels)
  let
    voice = result.levels.quantile(0.95)
    noise = max(result.levels.quantile(0.05), voice - DEPTH_MOST)
  result.quiet = noise + QUIET_SHARE * (voice - noise)
  result.noise_lifted = result.levels_lifted.quantile(0.03)


func findQuiet(loudness: Loudness; start, finish: int): Slice[int] =
  ## Find longest quiet from `start` to `finish`; empty where there is none.
  result = 0 .. -1
  var first = start
  for step in start..min(finish, loudness.levels.high):
    if loudness.levels[step] >= loudness.quiet: first = step + 1
    elif step - first + 1 > result.len: result = first..step



#[ Judging ]#

func toJudged(shares: Shares; start, finish: int): Judged =
  ## Judge chances of one stretch by themselves.
  let sound = shares.best
  var (vowels, consonants) = (shares.foreign[true], shares.foreign[false])
  for sound in SOUNDS_VOWEL: vowels += shares.share(sound)
  for sound in SOUNDS_CONSONANT + {Sound.Apostrophe}: consonants += shares.share(sound)
  Judged(
    sound: sound,
    is_clear: shares.share(sound) >= CHANCE_CLEAR,
    is_glide: shares.glide[sound] > shares.plain[sound],
    as_nucleus: vowels > consonants,
    shares: shares,
    start: start,
    finish: finish
  )


func merge(shares: var Shares, other: Shares) =
  ## Keep higher chance of each reading.
  for sound in Sound:
    shares.plain[sound] = max(shares.plain[sound], other.plain[sound])
    shares.glide[sound] = max(shares.glide[sound], other.glide[sound])
  for is_vowel in [false, true]:
    shares.foreign[is_vowel] = max(shares.foreign[is_vowel], other.foreign[is_vowel])
  shares.silent = max(shares.silent, other.silent)


func toJudgeds(frames: openArray[Shares], loudness: Loudness): seq[Judged] =
  ## Judge each stretch of frames whose likeliest reading is one, with pauses between them.
  const label_foreign = Sound.high.ord + 1  # Label past each sound.
  var (label_prev, stretch) = (none(int), Shares())
  for i in 0..frames.len:
    let (start, finish) = (STEPS_AHEAD + i * STEPS_FRAME, STEPS_AHEAD + (i + 1) * STEPS_FRAME - 1)
    var label = none(int)
    if i < frames.len and frames[i].silent < SILENT_MOST:
      let foreign = frames[i].foreign[false] + frames[i].foreign[true]
      label = some(
        if foreign > frames[i].share(frames[i].best): label_foreign else: frames[i].best.ord
      )
    if label.isSome and label == label_prev:
      stretch.merge(frames[i])
      result[^1].finish = finish
      continue

    # Judge stretch that ended, then open next one.
    if label_prev.isSome: result[^1] = stretch.toJudged(result[^1].start, result[^1].finish)
    if label.isSome:
      result.add Judged(start: start, finish: finish)
      stretch = frames[i]
    label_prev = label

  # Stretch each sound to next one, or to quiet that makes pause before it.
  let peaks = result
  result = @[]
  for i, peak in peaks:
    let
      next = if i < peaks.high: peaks[i+1].start else: loudness.levels.len
      quiet = loudness.findQuiet(peak.start, next)
    result.add peak
    result[^1].finish = if quiet.len >= QUIET_PAUSE: quiet.a else: next
    if quiet.len >= QUIET_PAUSE and i < peaks.high:
      result.add Judged(sound: Sound.Pause, is_clear: true, start: quiet.a, finish: quiet.b + 1)



#[ Rules ]#

func joined(pairs: openArray[(Sound, Sound, Sound)]; a, b: Sound): Option[Sound] =
  ## Find diphthong that two vowels make, where they make one.
  for (first, second, diphthong) in pairs:
    if first == a and second == b: return some(diphthong)

func isVowel(judged: Judged): bool = judged.sound in SOUNDS_VOWEL and not judged.is_glide
  ## Tell whether likeliest sound is vowel by itself.


func settle(judgeds: openArray[Judged]): seq[Judged] =
  ## Settle sounds by rules of lojban, in one walk from first to last.
  ##   Joined sound is as clear as less clear part of it.
  var i = 0
  while i < judgeds.len:
    var judged = judgeds[i]
    let
      prev = if result.len > 0: result[^1] else: Judged(sound: Sound.Pause, is_clear: true)
      next = if i < judgeds.high: judgeds[i+1] else: Judged(sound: Sound.Pause, is_clear: true)
    inc i

    # Drop what adds no sound to one before it.
    let
      is_breath = judged.sound == Sound.Apostrophe and
          prev.sound in {Sound.K, Sound.P, Sound.T} and prev.is_clear
      is_double = result.len > 0 and judged.sound == prev.sound and
          judged.sound in SOUNDS_CONSONANT + {Sound.Apostrophe, Sound.Pause}
      closing = DIPHTHONGS_CLOSING.joined(prev.sound, judged.sound)
      is_idle = judged.is_glide and prev.sound in SOUNDS_NUCLEUS and closing.isNone
    if is_breath or is_double or is_idle:
      result[^1].finish = judged.finish
      if is_double: result[^1].is_clear = prev.is_clear or judged.is_clear
      continue

    # Join two parts of one diphthong.
    if closing.isSome and not prev.is_glide:
      result[^1].sound = closing.get
      result[^1].is_clear = prev.is_clear and judged.is_clear
      result[^1].finish = judged.finish
      result[^1].shares.merge(judged.shares)
      continue
    if judged.is_glide:
      let opening = DIPHTHONGS_OPENING.joined(judged.sound, next.sound)
      if opening.isSome and next.isVowel and prev.sound == Sound.Pause:
        judged.sound = opening.get
        judged.is_clear = judged.is_clear and next.is_clear
        judged.is_glide = false
        judged.finish = next.finish
        judged.shares.merge(next.shares)
        inc i
      elif judged.sound == Sound.I and next.sound == Sound.I and next.isVowel: continue
      else: judged.is_clear = false

    # Doubt what no word of lojban holds.
    if judged.sound == Sound.Apostrophe and prev.sound notin SOUNDS_NUCLEUS: judged.is_clear = false
    if prev.sound == Sound.Apostrophe and judged.sound notin SOUNDS_VOWEL:
      result[^1].is_clear = false
    if judged.is_clear and prev.is_clear and judged.sound in SOUNDS_CONSONANT and
        prev.sound in SOUNDS_CONSONANT and
        not isPairPermissible(($prev.sound)[0], ($judged.sound)[0]):
      if judged.shares.share(judged.sound) < prev.shares.share(prev.sound): judged.is_clear = false
      else: result[^1].is_clear = false
    result.add judged
  if result.len > 0 and result[^1].sound == Sound.Apostrophe: result[^1].is_clear = false



#[ Reasons ]#

func countLost(loudness: Loudness, step: int): int =
  ## Count steps near `step` whose audio is lost: outside recording, or cut out of voice.
  ##   Recording that opens or ends in quiet lost nothing there.

  func isLoud(at: int): bool =
    ## Tell whether step holds voice; step outside recording holds none.
    at in 0..loudness.levels.high and loudness.levels[at] >= loudness.quiet

  for at in step - LOST_REACH .. step + LOST_REACH:
    if at < 0: result += ord(isLoud(0))
    elif at > loudness.levels.high: result += ord(isLoud(loudness.levels.high))
    elif loudness.levels[at] <= LOST_LEVEL:
      var (first, last) = (at, at)
      while first > 0 and loudness.levels[first-1] < loudness.quiet: dec first
      while last < loudness.levels.high and loudness.levels[last+1] < loudness.quiet: inc last
      result += ord(last - first + 1 < QUIET_PAUSE and isLoud(first - 1) and isLoud(last + 1))


func weigh(judged: Judged, loudness: Loudness): array[Reason, float] =
  ## Weigh each reason that sound is unclear, by what recording shows.
  ##   Both curves are measured on 717 sounds of 17 recordings, on 2026-12-22:
  ##     Noise: pink and white noise and hum, each at 4 levels, over lifted levels.
  ##       At 0 to 5 dB over noise, 69%, 67% and 25% of sounds were lost.
  ##       At 5 to 10 dB, 21%, 20% and 17% were, i.e. hardly more than in clean speech.
  ##     Cut: 40, 80 and 120 ms of silence over sound lost 11%, 23% and 65% of them.
  ##   Noise takes share that it would lose at usual loudness of voice.
  ##     Quiet takes what sound lost beyond that, since it was quieter than usual.
  ##   Each share is of all sounds, and this one is known to be unclear.
  ##     So by rule of Bayes, each cause stands against `UNCLEAR_USUAL`, which needs no such cause.
  ##     That rest goes to foreign and blended sounds, by chances that model gave.

  func hide(decibels: float): float = 1 / (1 + exp(decibels - 2))
    ## Give share of sounds that noise hides from model.

  let
    lost = loudness.countLost((judged.start + min(judged.finish, judged.start + 4)) div 2)
    cut = if lost == 0: 0.0 else: 1 / (1 + exp((105 - 10 * float(lost)) / 30))
    level = loudness.levels_lifted.highest(judged.start, min(judged.finish, judged.start + 3))
    hidden_usual = hide(loudness.usual_lifted - loudness.noise_lifted)
    hidden = max(hidden_usual, hide(level - loudness.noise_lifted))
    foreign = float(judged.shares.foreign[false] + judged.shares.foreign[true])
  var heard = 0.0
  for sound in Sound: heard += float(judged.shares.share(sound))
  let blend = max(0.01, heard - float(judged.shares.share(judged.shares.best)))
  result[Reason.Cut] = cut
  result[Reason.Noise] = (1 - cut) * hidden_usual
  result[Reason.Quiet] = (1 - cut) * (hidden - hidden_usual)
  let rest = (1 - cut) * (1 - hidden) * UNCLEAR_USUAL
  result[Reason.Foreign] = rest * foreign / (foreign + blend)
  result[Reason.Blend] = rest * blend / (foreign + blend)



#[ Sounds ]#

func toStress(margin: float): Percent =
  ## Convert dB of nucleus above louder neighbour to chance of its stress.
  Percent(int(round(100 / (1 + exp(-STRESS_EVEN - STRESS_SLOPE * margin)))))


func stresses(judgeds: openArray[Judged], loudness: Loudness): seq[Option[Percent]] =
  ## Give chance of stress of each nucleus, from nuclei before and after it between two pauses.
  ##   Nucleus alone between two pauses has none, since nothing tells.
  ##   Syllable that holds `y` never has stress and never counts (3.9).
  ##     Unclear one that is likeliest `y` never counts either, and has no chance.
  result = newSeq[Option[Percent]](judgeds.len)
  var
    nuclei: seq[int]  # Nuclei since last pause.
    heights: seq[float]
  for i in 0..judgeds.len:
    if i < judgeds.len and not (judgeds[i].is_clear and judgeds[i].sound == Sound.Pause):
      let
        judged = judgeds[i]
        is_nucleus = if judged.is_clear: judged.sound in SOUNDS_NUCLEUS else: judged.as_nucleus
      if judged.sound in SOUNDS_WEAK:
        if judged.is_clear: result[i] = some(Percent(0))
      elif is_nucleus:
        nuclei.add i
        let last = min(judged.finish - STEPS_ONSET, judged.start + STEPS_NUCLEUS)
        heights.add loudness.levels.highest(judged.start, max(judged.start, last))
      continue
    if nuclei.len > 1:
      for j in 0..nuclei.high:
        var neighbour = LEVEL_LEAST
        if j > 0: neighbour = heights[j-1]
        if j < nuclei.high: neighbour = max(neighbour, heights[j+1])
        result[nuclei[j]] = some(toStress(heights[j] - neighbour))
    nuclei = @[]
    heights = @[]


func toHeards*(frames: openArray[Shares], wave: Wave): seq[Heard] =
  ## Give each sound of recording, clear or not, with its time.
  var loudness = wave.initLoudness
  doAssert frames.len == 0 or STEPS_AHEAD + frames.len * STEPS_FRAME <= loudness.levels.len,
    "Frames should fit their wave; got `" & $frames.len & "` frames for `" &
    $loudness.levels.len & "` steps."
  let judgeds = frames.toJudgeds(loudness).settle
  var reached: seq[float]
  for judged in judgeds:
    if judged.sound != Sound.Pause:
      reached.add loudness.levels_lifted.highest(judged.start, judged.start)
  loudness.usual_lifted = reached.quantile(0.5)
  let stresses = judgeds.stresses(loudness)
  for i, judged in judgeds:
    let (start, finish) = (Moment(10 * judged.start), Moment(10 * judged.finish))
    result.add(
      if judged.is_clear:
        Heard(is_clear: true, sound: judged.sound, stress: stresses[i], time_start: start,
          time_finish: finish)
      else:
        Heard(is_clear: false, as_nucleus: judged.as_nucleus, stress: stresses[i],
          chances: judged.weigh(loudness).toChances, time_start: start, time_finish: finish)
    )
