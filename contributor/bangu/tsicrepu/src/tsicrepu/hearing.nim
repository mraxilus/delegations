## Judge chances of phonetic symbols over time, and give each sound heard.
##   Authority is `The Complete Lojban Language` (CLL), chapter 3; figures are measured.
##   Sound is clear where its chance reaches `CHANCE_CLEAR`, and unclear else.
##     Unclear one gives chance of each likely reason, and its likeliest sound as guess (#918D9).
##       Guess names what was said for 52 of 109 marks of recordings, and for 100 of 202 live.
##   Judge takes one frame at time, so recorded speech and live speech share each rule.
##     `Loudness` tells it how loud audio is, up to some steps past that frame.
##   Rules of lojban settle what no single chance tells, in order of `settle`:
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
##   Unclear sound with no surer one near it was said by nobody, so it gives nothing.
##     Recogniser gave 16 weak sounds each second in 8 quiet rooms, and no clear one in 8 min.
##   Pause is quiet of `QUIET_PAUSE` steps, or glottal stop (3.2).
##     It is given at once, so it holds time where it starts, and next sound tells its end.
##     Output gave pause at 24 of 33 written periods, and at 2 of 482 places inside words.
##     Between two words, 21 of 160 places took one, where speaker may pause (4.9, rule 1).
##   Stress is relative loudness of nucleus (3.9), so it is told from neighbours alone, as chance.
##     Curve is logistic fit to 125 nuclei of brivla, 112 of them by one speaker.
##     At 70%, it found 42 of 63 stressed syllables of brivla, and took 5 of 62 others for stressed.
##     Length told nothing: longest of neighbours was stressed vowel less often than other one.
##     Syllable alone between two pauses has no neighbour, so it has no chance.
##   Other counts here are of 17 recordings, on 2026-12-22 (`PROVENANCE.md`, Hearing and Figures).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, math, options, sequtils]

from ricysoho import isPairPermissible  # Parser holds rules of 3.6, so nothing here copies them.
import ./[leaves, phones, sounds, waves]


const  #  Fix bounds, chosen on 17 recordings of 2 speakers and 8 of rooms; none met other speech.
  CHANCE_CLEAR* = 0.7  ## Fix least chance of clear sound.
  CHANCE_SAID* = 0.5  ## Fix least chance of sound that shows somebody spoke, foreign one too.
  SILENT_MOST = 0.5  ## Fix chance of silence that no sound reaches.
  STEPS_FRAME* = 2  ## Fix steps of 10 ms that one frame of shares covers.
  STEPS_AHEAD = 3  ## Fix steps before those of first frame, which hears them and 4 after it.
  QUIET_PAUSE = 15  ## Fix least steps of quiet that make pause, i.e. 150 ms.
  QUIET_SHARE = 0.25  ## Fix height of quiet between noise and voice, both in dB.
  SILENT_PAUSE = 100  ## Fix steps without sound that make pause however loud, i.e. 1 s.
  SOUND_MOST = 100  ## Fix most steps of one sound, i.e. 1 s; what goes on past it says no more.
  VOICE_LEAST = 5.0  ## Fix least dB of voice over noise, both lifted.
  VOICE_SHARE = 0.25  ## Fix height of quietest voice between noise and loud voice, all lifted.
  REACH_VOICE = 15  ## Fix steps on each side of sound where voice may stand, i.e. 150 ms.
  REACH_SURE = 50  ## Fix steps from sound with voice to surer one that shows somebody said it.
  DEPTH_LEAST = 12.0  ## Fix least dB from voice down to noise, as when nobody speaks.
  DEPTH_MOST = 60.0  ## Bound dB from voice down to noise, since digital silence has no level.
  REACH_JUDGE* = 3 * (SOUND_MOST + SILENT_PAUSE) + REACH_SURE + SOUND_MOST
    ## Bound steps that judge looks back, which `listening.nim` keeps levels for.
    ##   Longest wait is glide, vowel it opens, and glide that adds nothing, with quiet after each.
    ##     Weak sound then waits for surer one, and that one for its own end.
    ##   Probe of random and built speech found 746 steps, on 2026-12-22.
  SOUNDS_STRESS = 60
    ## Bound sounds that wait for stress of vowel before them; 17 letters by name make 34.
  SOUNDS_USUAL = 100  ## Fix sounds whose middle loudness is usual one, i.e. about 10 s of speech.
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

type  #  Define what sounds are judged against, and what judge holds between its stages.
  Loudness* = object
    ## Define levels of last stretch of audio, and bounds they give, in dB; for `listening.nim`.
    start: int  ## Give step of first level kept.
    levels: seq[float]
    levels_lifted: seq[float]  ## Give levels of lifted wave, which tell how noise hides sounds.
    quiet: float  ## Give level that parts quiet from voice.
    noise_lifted, voice_lifted: float  ## Give level of noise and of quietest voice, both lifted.

  Judged = object  ## Define sound as judged so far.
    sound: Sound  ## Name likeliest sound, whether clear or not; unclear one gives it as guess.
    as_nucleus, is_clear, is_foreign, is_glide: bool
    shares: Shares  ## Hold highest chance of each reading while sound lasted.
    start: int  ## Give step of 10 ms where sound starts; it lasts until next one.
    silent_start: int  ## Give step where chances stop telling of sound.
    last_doubt: int  ## Give last step where surer sound would show that somebody said it.
    is_said: bool  ## Tell whether somebody said it, as it or surer sound near it shows.

  Judge* = object
    ## Define judge of one speech, open until `finish` closes it; for `listening.nim`.
    count: int  ## Count frames judged.
    label: Option[int]  ## Give likeliest reading of last frame, where it held any.
    is_open: bool  ## Tell whether `stretch` still takes frames.
    stretch: Judged  ## Hold sound that last frames gave, while they agree.
    silent_start: int  ## Give step where last sound ended, as far as chances tell.
    quiet_start, quiet_read: int  ## Give step where quiet started, and first step not read yet.
    is_paused: bool = true  ## Tell whether pause came since last sound.
    sure_last: int = -REACH_SURE  ## Give step where last sound started that somebody surely said.
    doubted: seq[Judged]  ## Hold sounds from first one that nobody may have said.
    reached: seq[float]  ## Hold lifted levels at starts of last `SOUNDS_USUAL` sounds.
    glide: Option[Judged]  ## Hold glide that waits for sound after it.
    last: Option[Judged]  ## Hold last sound, which next one may still change.
    waiting: seq[Heard]  ## Hold last nucleus and sounds after it, until its stress is known.
    height, height_prev: Option[float]  ## Give loudness of last nucleus, and of one before it.



#[ Loudness ]#

func quantile(values: openArray[float], share: float): float =
  ## Read value that `share` of values stand below.
  if values.len == 0: LEVEL_LEAST else: values.sorted[int(share*float(values.high))]


func highest(loudness: Loudness; levels: openArray[float]; start, finish: int): float =
  ## Read highest of `levels` from `start` to `finish`, and `REACH` steps beyond.
  result = LEVEL_LEAST
  for step in start - REACH .. finish + REACH:
    if step - loudness.start in 0..levels.high: result = max(result, levels[step-loudness.start])

func finish(loudness: Loudness): int = loudness.start + loudness.levels.len
  ## Give step after last one known.


func isQuiet(loudness: Loudness, step: int): bool =
  ## Tell whether step holds no voice; step outside audio holds none.
  step notin loudness.start..<loudness.finish or
      loudness.levels[step-loudness.start] < loudness.quiet


func isVoiced(loudness: Loudness; start, finish: int): bool =
  ## Tell whether any step from `start` to `finish` holds voice, as lifted level tells.
  ##   Noise of room swings by 5 dB as recorded, and by 2 dB once lifted.
  loudness.highest(loudness.levels_lifted, start, finish) >= loudness.voice_lifted


func add*(loudness: var Loudness; levels, levels_lifted: openArray[float]; most = int.high) =
  ## Add levels of next steps, keep last `most` steps alone, and bound quiet and voice by them.
  ##   Whole recording is added at once, and live speech keeps last stretch of it.
  ##   Noise with no voice in it still gets bound above it, by `DEPTH_LEAST`.
  loudness.levels.add levels
  loudness.levels_lifted.add levels_lifted
  let old = max(0, loudness.levels.len - most)
  loudness.levels = loudness.levels[old..^1]
  loudness.levels_lifted = loudness.levels_lifted[old..^1]
  loudness.start += old

  # Bound quiet and quietest voice, each between noise and loud voice.
  let
    voice = loudness.levels.quantile(0.95)
    noise = max(loudness.levels.quantile(0.05), voice - DEPTH_MOST)
  loudness.quiet = noise + QUIET_SHARE * max(voice - noise, DEPTH_LEAST)
  loudness.noise_lifted = loudness.levels_lifted.quantile(0.03)
  let height_lifted = loudness.levels_lifted.quantile(0.95) - loudness.noise_lifted
  loudness.voice_lifted = loudness.noise_lifted + max(VOICE_LEAST, VOICE_SHARE * height_lifted)

func toLoudness(wave: Wave): Loudness = result.add(wave.levels, wave.lift.levels)
  ## Read levels of whole recording.



#[ Judging ]#

func label(shares: Shares): Option[int] =
  ## Give likeliest reading of one frame, where it holds sound; each foreign sound is one reading.
  if shares.silent >= SILENT_MOST: return none(int)
  let foreign = shares.foreign[false] + shares.foreign[true]
  some(if foreign > shares.share(shares.best): Sound.high.ord + 1 else: shares.best.ord)


func toJudged(shares: Shares, start: int): Judged =
  ## Judge chances of one stretch by themselves.
  let
    sound = shares.best
    is_foreign = shares.foreign[false] + shares.foreign[true] > shares.share(sound)
  var (vowels, consonants) = (shares.foreign[true], shares.foreign[false])
  for sound in SOUNDS_VOWEL: vowels += shares.share(sound)
  for sound in SOUNDS_CONSONANT + {Sound.Apostrophe}: consonants += shares.share(sound)
  Judged(
    sound: sound,
    is_clear: shares.share(sound) >= CHANCE_CLEAR,
    is_foreign: is_foreign,
    is_glide: not is_foreign and shares.glide[sound] > shares.plain[sound],
    as_nucleus: vowels > consonants,
    shares: shares,
    start: start
  )


func merge(shares: var Shares, other: Shares) =
  ## Keep higher chance of each reading.
  for sound in Sound:
    shares.plain[sound] = max(shares.plain[sound], other.plain[sound])
    shares.glide[sound] = max(shares.glide[sound], other.glide[sound])
  for is_vowel in [false, true]:
    shares.foreign[is_vowel] = max(shares.foreign[is_vowel], other.foreign[is_vowel])
  shares.silent = max(shares.silent, other.silent)

func isVowel(judged: Judged): bool = judged.sound in SOUNDS_VOWEL and not judged.is_glide
  ## Tell whether likeliest sound is vowel by itself.

func isPause(judged: Judged): bool = judged.is_clear and judged.sound == Sound.Pause
  ## Tell whether sound is clear pause.


func joined(pairs: openArray[(Sound, Sound, Sound)]; a, b: Sound): Option[Sound] =
  ## Find diphthong that two vowels make, where they make one.
  for (first, second, diphthong) in pairs:
    if first == a and second == b: return some(diphthong)


func joined(a, b: Judged; diphthong: Sound): Judged =
  ## Join two parts of one diphthong, which is as clear as less clear part.
  result = a
  result.sound = diphthong
  result.silent_start = b.silent_start
  result.is_clear = a.is_clear and b.is_clear
  result.is_glide = false
  result.shares.merge(b.shares)



#[ Reasons ]#

func countLost(loudness: Loudness, step: int): int =
  ## Count steps near `step` whose audio is lost: outside recording, or cut out of voice.
  ##   Recording that opens or ends in quiet lost nothing there.
  let steps = loudness.start..<loudness.finish
  for at in step - LOST_REACH .. step + LOST_REACH:
    if at < steps.a: result += ord(not loudness.isQuiet(steps.a))
    elif at > steps.b: result += ord(not loudness.isQuiet(steps.b))
    elif loudness.levels[at-steps.a] <= LOST_LEVEL:
      var (first, last) = (at, at)
      while first > steps.a and loudness.isQuiet(first - 1): dec first
      while last < steps.b and loudness.isQuiet(last + 1): inc last
      result += ord(last - first + 1 < QUIET_PAUSE and first > steps.a and last < steps.b)


func weigh(judged: Judged, finish: int, usual: float, loudness: Loudness): array[Reason, float] =
  ## Weigh each reason that sound is unclear, by what recording shows.
  ##   Both curves are measured on 717 sounds of 17 recordings, on 2026-12-22:
  ##     Noise: pink and white noise and hum, each at 4 levels, over lifted levels.
  ##       At 0 to 5 dB over noise, 69%, 67% and 25% of sounds were lost.
  ##       At 5 to 10 dB, 21%, 20% and 17% were, i.e. hardly more than in clean speech.
  ##     Cut: 40, 80 and 120 ms of silence over sound lost 11%, 23% and 65% of them.
  ##   Noise takes share that it would lose at usual loudness of voice.
  ##     Quiet takes what sound lost beyond that, since it was quieter than usual.
  ##     Usual loudness is middle one of last `SOUNDS_USUAL` sounds, each at its start.
  ##   Each share is of all sounds, and this one is known to be unclear.
  ##     So by rule of Bayes, each cause stands against `UNCLEAR_USUAL`, which needs no such cause.
  ##     That rest goes to foreign and blended sounds, by chances that model gave.

  func hide(decibels: float): float = 1 / (1 + exp(decibels - 2))
    ## Give share of sounds that noise hides from model.

  let
    lost = loudness.countLost((judged.start + min(finish, judged.start + 4)) div 2)
    cut = if lost == 0: 0.0 else: 1 / (1 + exp((105 - 10 * float(lost)) / 30))
    level =
      loudness.highest(loudness.levels_lifted, judged.start, min(finish, judged.start + 3))
    hidden_usual = hide(usual - loudness.noise_lifted)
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



#[ Giving ]#

func toStress(margin: float): Percent =
  ## Convert dB of nucleus above louder neighbour to chance of its stress.
  Percent(int(round(100 / (1 + exp(-STRESS_EVEN - STRESS_SLOPE * margin)))))


func release(judge: var Judge, height_next: Option[float]): seq[Heard] =
  ## Give nucleus that waits, and sounds after it, with chance that nucleus is stressed.
  ##   Chance comes from nuclei before and after it between two pauses.
  ##   Nucleus alone between two pauses has none, since nothing tells.
  ##   Nucleus `SOUNDS_STRESS` sounds further on is no neighbour, so storage stays bounded.
  result = judge.waiting
  judge.waiting = @[]
  if judge.height.isSome and (judge.height_prev.isSome or height_next.isSome):
    let neighbour = max(judge.height_prev.get(LEVEL_LEAST), height_next.get(LEVEL_LEAST))
    result[0].stress = some(toStress(judge.height.get - neighbour))
  judge.height_prev = judge.height
  judge.height = height_next


func give(judge: var Judge, judged: Judged, finish: int, loudness: Loudness): seq[Heard] =
  ## Give sound that nothing can change now, or keep it until stress before it is known.
  ##   Syllable that holds `y` never has stress and never counts as neighbour (3.9).
  ##     Unclear one that is likeliest `y` never counts either, and has no chance.
  ##   Glottal stop is no guess, since period in text would claim pause.
  var heard =
    if judged.is_clear: Heard(is_clear: true, sound: judged.sound)
    else:
      Heard(is_clear: false, as_nucleus: judged.as_nucleus,
        guess: if judged.sound == Sound.Pause: none(Sound) else: some(judged.sound),
        chances: judged.weigh(finish, judge.reached.quantile(0.5), loudness).toChances)
  heard.time_start = Moment(10 * judged.start)
  heard.time_finish = Moment(10 * finish)
  if judged.isPause:
    result = judge.release(none(float))
    result.add heard
  elif heard.isNucleus and judged.sound notin SOUNDS_WEAK:
    let last = max(judged.start, min(finish - STEPS_ONSET, judged.start + STEPS_NUCLEUS))
    result = judge.release(some(loudness.highest(loudness.levels, judged.start, last)))
    judge.waiting.add heard
  else:
    if judged.is_clear and judged.sound in SOUNDS_WEAK: heard.stress = some(Percent(0))
    if judge.waiting.len == SOUNDS_STRESS: result = judge.release(none(float))
    if judge.waiting.len > 0: judge.waiting.add heard else: result.add heard


func put(judge: var Judge, judged: Judged, loudness: Loudness): seq[Heard] =
  ## Put sound after last one, which nothing can change then.
  ##   Pause is given at once, so it holds time where it starts, and next sound tells its end.
  if judge.last.isSome and not judge.last.get.isPause:
    result = judge.give(judge.last.get, judged.start, loudness)
  judge.last = some(judged)
  if judged.isPause: result.add judge.give(judged, judged.start, loudness)



#[ Rules ]#

func doubt(judge: var Judge, judged: Judged, loudness: Loudness): seq[Heard] =
  ## Put sound after last one, and make unclear what no word of lojban holds.
  var judged = judged
  let prev = judge.last.get(Judged(sound: Sound.Pause, is_clear: true))
  if judged.sound == Sound.Apostrophe and prev.sound notin SOUNDS_NUCLEUS: judged.is_clear = false
  if prev.sound == Sound.Apostrophe and judged.sound notin SOUNDS_VOWEL:
    judge.last.get.is_clear = false
  if judged.is_clear and prev.is_clear and judged.sound in SOUNDS_CONSONANT and
      prev.sound in SOUNDS_CONSONANT and
      not isPairPermissible(($prev.sound)[0], ($judged.sound)[0]):
    if judged.shares.share(judged.sound) < prev.shares.share(prev.sound): judged.is_clear = false
    else: judge.last.get.is_clear = false
  judge.put(judged, loudness)


func settle(judge: var Judge, judged: Judged, loudness: Loudness): seq[Heard] =
  ## Settle sound by rules of lojban, against one before it.
  ##   Glide that nothing before it takes waits for sound after it.
  var judged = judged
  if judge.glide.isSome:
    let
      glide = judge.glide.get
      opening = DIPHTHONGS_OPENING.joined(glide.sound, judged.sound)
      is_first = judge.last.isNone or judge.last.get.sound == Sound.Pause
    judge.glide = none(Judged)
    if opening.isSome and judged.isVowel and is_first: judged = joined(glide, judged, opening.get)
    elif glide.sound != Sound.I or judged.sound != Sound.I or not judged.isVowel:
      var unclear = glide
      unclear.is_clear = false
      result = judge.doubt(unclear, loudness)

  # Drop what adds no sound to one before it, and close diphthong that its glide ends.
  #   Foreign sound keeps its place, since likeliest sound of lojban says little of it.
  #   Sound that starts `SOUND_MOST` after end of one before it is no part of it.
  #     So one that comes again and again never holds back that first one, nor levels of its start.
  if judge.last.isSome and not judge.last.get.is_foreign and not judged.is_foreign and
      (judge.last.get.isPause or judged.start - judge.last.get.silent_start <= SOUND_MOST):
    let
      prev = judge.last.get
      is_breath = judged.sound == Sound.Apostrophe and
          prev.sound in {Sound.K, Sound.P, Sound.T} and prev.is_clear
      is_double = judged.sound == prev.sound and
          judged.sound in SOUNDS_CONSONANT + {Sound.Apostrophe, Sound.Pause}
      closing = DIPHTHONGS_CLOSING.joined(prev.sound, judged.sound)
      is_idle = judged.is_glide and prev.sound in SOUNDS_NUCLEUS and closing.isNone
    if is_double and judged.is_clear and not prev.is_clear:
      judge.last.get.is_clear = true
      if judged.isPause: result.add judge.give(judge.last.get, judge.last.get.start, loudness)
    if is_breath or is_double or is_idle: return
    if closing.isSome:
      judge.last = some(joined(prev, judged, closing.get))
      return
  if judged.is_glide: judge.glide = some(judged)
  else: result.add judge.doubt(judged, loudness)



#[ Judge ]#

func pause(judge: var Judge, start: int, loudness: Loudness): seq[Heard] =
  ## Settle pause that starts at `start`; next sound ends it.
  judge.is_paused = true
  judge.settle(Judged(sound: Sound.Pause, is_clear: true, start: start), loudness)


func read(judge: var Judge, step: int, loudness: Loudness): seq[Heard] =
  ## Read quiet since last sound up to `step`, and give pause once it lasted long enough.
  ##   Noise may hide quiet, so `SILENT_PAUSE` steps where nothing speaks are pause too.
  while judge.quiet_read <= step and not judge.is_paused:
    if not loudness.isQuiet(judge.quiet_read): judge.quiet_start = judge.quiet_read + 1
    inc judge.quiet_read
    let is_quiet = judge.quiet_read - judge.quiet_start >= QUIET_PAUSE
    if is_quiet or judge.quiet_read - judge.silent_start >= SILENT_PAUSE:
      let start = if is_quiet: judge.quiet_start else: judge.silent_start
      result = judge.pause(start, loudness)


func close(judge: var Judge, step: int, loudness: Loudness) =
  ## Judge sound of last frames, which ended before `step`, and tell whether somebody said it.
  ##   Recogniser gives weak chances where nobody speaks, so weak sound needs surer one near it.
  ##     Where no voice stands over noise, surer one must stand nearer.
  ##     Cost: speech where nothing reaches `CHANCE_SAID` gives nothing, and not marks.
  var judged = judge.stretch.shares.toJudged(judge.stretch.start)
  let
    is_loud = loudness.isVoiced(judged.start - REACH_VOICE, judged.start + REACH_VOICE)
    reach = if is_loud: REACH_SURE else: REACH_VOICE
  judged.silent_start = step
  judged.last_doubt = judged.start + reach
  let foreign = judged.shares.foreign[false] + judged.shares.foreign[true]
  if max(judged.shares.share(judged.sound), foreign) >= CHANCE_SAID:
    judge.sure_last = judged.start
    for doubted in judge.doubted.mitems:
      if judged.start <= doubted.last_doubt: doubted.is_said = true
  judged.is_said = judged.start - judge.sure_last <= reach
  judge.doubted.add judged


func admit(judge: var Judge, step: int, loudness: Loudness): seq[Heard] =
  ## Settle each sound that somebody said, in order, and drop each that nobody did by `step`.
  ##   Quiet before each is read first, for pause that parts it from sound before.
  while judge.doubted.len > 0 and
      (judge.doubted[0].is_said or judge.doubted[0].last_doubt < step):
    let judged = judge.doubted[0]
    judge.doubted.delete 0
    if not judged.is_said: continue
    result.add judge.read(judged.start, loudness)
    judge.is_paused = false
    judge.silent_start = judged.silent_start
    judge.quiet_start = judged.start
    judge.quiet_read = judged.start
    if judge.reached.len == SOUNDS_USUAL: judge.reached.delete 0
    judge.reached.add loudness.highest(loudness.levels_lifted, judged.start, judged.start)
    result.add judge.settle(judged, loudness)
  let start = if judge.doubted.len > 0: judge.doubted[0].start else: step
  result.add judge.read(start, loudness)


func gather*(judge: var Judge, shares: Shares, loudness: Loudness): seq[Heard] =
  ## Judge one frame, and give each sound that it settles.
  ##   Sound settles once next one ends, or pause comes; stress waits for next nucleus too.
  ##   Sound that goes on ends after `SOUND_MOST`, so live speech never waits for its end.
  let
    start = STEPS_AHEAD + judge.count * STEPS_FRAME
    label = shares.label
  inc judge.count
  let is_same = label.isSome and label == judge.label
  if is_same and judge.is_open and start - judge.stretch.start < SOUND_MOST:
    judge.stretch.shares.merge(shares)
    return
  if judge.is_open: judge.close(start, loudness)
  judge.is_open = label.isSome and not is_same
  judge.label = label
  if judge.is_open: judge.stretch = Judged(shares: shares, start: start)
  result = judge.admit(start, loudness)


func finish*(judge: var Judge, loudness: Loudness): seq[Heard] =
  ## Give each sound that still waits, then pause where audio ends, unless one came already.
  ##   Sound that waits for surer one goes, since none comes.
  if judge.is_open: judge.close(loudness.finish, loudness)
  judge.doubted.keepItIf(it.is_said)
  result = judge.admit(loudness.finish - 1, loudness)
  if not judge.is_paused: result.add judge.pause(loudness.finish, loudness)
  judge = Judge()


func toHeards*(frames: openArray[Shares], wave: Wave): seq[Heard] =
  ## Convert whole recording to its sounds, i.e. each `gather`, then `finish`.
  let loudness = wave.toLoudness
  doAssert frames.len == 0 or STEPS_AHEAD + frames.len * STEPS_FRAME <= loudness.finish,
    "Frames should fit their wave; got `" & $frames.len & "` frames for `" &
    $loudness.finish & "` steps."
  var judge = Judge()
  for shares in frames: result.add judge.gather(shares, loudness)
  result.add judge.finish(loudness)
