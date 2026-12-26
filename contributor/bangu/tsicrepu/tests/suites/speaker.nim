## Read text of lojban as sounds speaker makes, so suites know what leaves should give back.
##   Reader is written apart from collector, by rule of 3.5 on pairs of vowels.
##   It lives in suites, since library hears sounds and never speaks them (Article IX.11).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, random, strutils]

import ../../src/tsicrepu


const  #  Fix time and chances that suites give each sound, and bound random speech.
  MILLISECONDS_SOUND* = 100  ## Count milliseconds that each sound of speaker lasts.
  CHANCES* = [Reason.Blend: Percent(0), Percent(5), Percent(0), Percent(60), Percent(35)]
    ## Give chances of each unclear sound: noise, then quiet voice, then lost audio.
  CASES_EACH* = when defined(js): 11 else: 1
    ## Take one case of so many in law that takes thousands.
    ##   JavaScript takes about ten times as long, and native run takes each case.
    ##     So page is held to same laws, by cases enough to show fault of its compiler.
    ##   Prime, so that walk over lists of cases meets each member of them.
  SAMPLES* = 2_000 div CASES_EACH  ## Count random speeches each sampled law takes.
  LENGTH_MAX = 60  ## Bound sounds of one random speech.


func toSound(letters: string): Option[Sound] =
  ## Read letters as one sound, where one is spelled so.
  for sound in Sound:
    if $sound == letters: return some(sound)


func heard*(sound: Sound, is_stressed = false): Heard =
  ## Shorten constructor of clear sound, since suites name many.
  result = Heard(is_clear: true, sound: sound)
  if sound in SOUNDS_NUCLEUS: result.stress = some(Percent(if is_stressed: 100 else: 0))


func unclear*(as_nucleus = true, guess = none(Sound)): Heard =
  ## Shorten constructor of sound nobody made out, which listener may guess.
  Heard(is_clear: false, as_nucleus: as_nucleus, chances: CHANCES, guess: guess)


func timed*(heards: openArray[Heard]): seq[Heard] =
  ## Give each sound its time, one after other.
  for i, heard in heards:
    result.add heard
    result[^1].time_start = Moment(i * MILLISECONDS_SOUND)
    result[^1].time_finish = Moment((i + 1) * MILLISECONDS_SOUND)


func toHeards*(text: string): seq[Heard] =
  ## Read text as its sounds, where vowels pair from left into diphthongs (3.5).
  ##   Comma and space end syllable, and make no sound.
  ##   Capital on nucleus stresses it, and capital on consonant says no more.
  ##   Text does not tell whether unclear sound is vowel, so reader takes it as one.
  ##   Each sound from `¿` to next `?` is guess for unclear one (#918D9).
  var
    at = 0
    is_guess = false
  while at < text.len:
    if text[at] in {',', ' '}:
      inc at
      continue
    if text.continuesWith(MARK_GUESS, at):
      is_guess = true
      at += MARK_GUESS.len
      continue
    if text[at] == MARK_UNCLEAR:
      if not is_guess: result.add unclear()
      is_guess = false
      inc at
      continue

    # Take pair where it spells diphthong, else one letter.
    let pair = text[at..<min(at+2, text.len)]
    var letters = $text[at]
    if pair.len == 2 and pair.toLowerAscii.toSound.isSome: letters = pair
    let sound = letters.toLowerAscii.toSound
    doAssert sound.isSome, "Text should hold letters of lojban alone; got `" & letters & "`."
    result.add(
      if is_guess: unclear(guess = sound)
      else: heard(sound.get, sound.get in SOUNDS_NUCLEUS and letters != letters.toLowerAscii)
    )
    at += letters.len
  result = result.timed


iterator heardsEach*(): Heard =
  ## Yield each value that collector tells apart: each sound, stressed and not, and unclear one.
  ##   Few guesses stand for all, since each more makes runs of three far more.
  for sound in Sound:
    for is_stressed in [false, true]: yield heard(sound, is_stressed)
  for as_nucleus in [false, true]: yield unclear(as_nucleus)
  for guess in [Sound.A, Sound.Ia]: yield unclear(guess = some(guess))
  for guess in [Sound.D, Sound.I]: yield unclear(as_nucleus = false, some(guess))


iterator speechesRandom*(): seq[Heard] =
  ## Yield seeded random speeches of any sounds, empty one among them, with one in ten unclear.
  ##   Three in four of those have guess.
  ##   Nucleus has any chance of stress, clear or not, and one in ten has none.
  var state = initRand(0)
  for _ in 1..SAMPLES:
    var speech: seq[Heard]
    for _ in 1..state.rand(LENGTH_MAX):
      speech.add(
        if state.rand(1.0) > 0.1: heard(state.rand(Sound))
        elif state.rand(3) == 0: unclear(state.rand(1) == 0)
        else: unclear(state.rand(1) == 0, some(state.rand(Sound.Apostrophe..Sound.high)))
      )
      if speech[^1].isNucleus:
        speech[^1].stress =
          if state.rand(1.0) < 0.1: none(Percent) else: some(state.rand(Percent.low..Percent.high))
    yield speech.timed
