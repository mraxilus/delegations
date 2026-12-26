## Replicate syllables and marks of CLL chapter 3: period, comma, apostrophe and capital.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[math, options, random, sequtils, strutils, unittest]

import ../../src/tsicrepu
import ./speaker


func spelled(heards: openArray[Heard]): seq[string] =
  ## Reduce speech to what its text can show, sound by sound.
  ##   Text shows run of pauses as one, no stress off nucleus, and pause at end of speech.
  for heard in heards:
    let letters =
      if not heard.is_clear:
        if heard.guess.isSome: MARK_GUESS & $heard.guess.get & MARK_UNCLEAR else: $MARK_UNCLEAR
      elif heard.isStressed: toUpperAscii($heard.sound)
      else: $heard.sound
    if letters == "." and result.len > 0 and result[^1] == ".": continue
    result.add letters
  if result.len > 0 and result[^1] != ".": result.add "."



suite "Chapter 3":
  test "Section 3.3":
    const old_macdonald = [Sound.I, Sound.Ai, Sound.I, Sound.Ai, Sound.O]
    var by_pause, by_apostrophe: seq[Heard]
    for sound in old_macdonald:
      by_pause.add [heard(Sound.Pause), heard(sound)]
      by_apostrophe.add [heard(Sound.Apostrophe), heard(sound)]
    by_apostrophe[0] = heard(Sound.Pause)
    let by_comma = heard(Sound.Pause) & old_macdonald.mapIt(heard(it))
    check by_pause.toLeaves.toText == ".i.ai.i.ai.o."  # Example 3.1
    check toLeaves(by_comma & heard(Sound.N)).toText == ".i,ai,i,ai,on."  # Example 3.2
    check toLeaves(by_apostrophe & heard(Sound.N)).toText == ".i'ai'i'ai'on."  # Example 3.4


  test "Section 3.5":
    for a in SOUNDS_VOWEL:
      for b in SOUNDS_VOWEL:
        let leaves = [heard(a), heard(Sound.Apostrophe), heard(b)].toLeaves
        check leaves.mapIt(it.letters) == [$a, "'" & $b, "."]  # 3.5
    check "meiin".toHeards.toLeaves.toText == "mei,in."  # Example 5.1
    check "me,iin".toHeards.toLeaves.toText == "me,iin."  # Example 5.2


  test "Section 3.9":
    # Text gives syllables that book prints, where book prints two ways it gives one of them.
    for (spoken, written) in [
      ("pujenaicajeba", "pu,je,nai,ca,je,ba."),  # Example 9.1
      ("ninmu", "nin,mu."),  # Example 9.2
      ("fitpri", "fit,pri."),  # Example 9.3
      ("sairgoi", "sair,goi."),  # Example 9.4
      ("klezba", "kle,zba."),  # Example 9.5
      ("dIkyjvo", "DI,ky,jvo."),  # Example 9.6
      (".Armstrong.", ".ARM,strong."),  # Example 9.7
      ("bIsydja", "BI,sy,dja."),  # Example 9.11
      ("da'Udja", "da'U,dja."),  # Example 9.12
      ("e'u brIdi", "e'u,BRI,di."),  # Example 9.13
      ("e'U.brIdi", "e'U.BRI,di."),  # Example 9.13
      ("le re nObli prEnu", "le,re,NO,bli,PRE,nu."),  # Example 9.14
      ("le re no bliprEnu", "le,re,no,bli,PRE,nu."),  # Example 9.15
    ]:
      check spoken.toHeards.toLeaves.toText == written  # 3.9



suite "Internal: Leaves":
  test "Text reads back as sounds it was written from, for each run of three":
    var count = 0
    for a in heardsEach():
      for b in heardsEach():
        for c in heardsEach():
          inc count
          if count mod CASES_EACH != 0: continue
          let speech = [a, b, c]
          if speech.toLeaves.toText.toHeards.spelled != speech.spelled:
            checkpoint(speech.toLeaves.toText)
            fail()


  test "Guesses read back as sounds they name, for each run of three":
    const guesses = Sound.Apostrophe..Sound.high
    var count = 0
    for a in guesses:
      for b in guesses:
        for c in guesses:
          inc count
          if count mod CASES_EACH != 0: continue
          let speech = [a, b, c].mapIt(unclear(it in SOUNDS_NUCLEUS, some(it)))
          if speech.toLeaves.toText.toHeards.spelled != speech.spelled:
            checkpoint(speech.toLeaves.toText)
            fail()


  test "Two guesses never share marks where their letters would read as other diphthong":
    const guesses = Sound.Apostrophe..Sound.high
    var count_shared, count_parted = 0
    for a in guesses:
      for b in guesses:
        for (is_nucleus_a, is_nucleus_b) in [(false, false), (false, true), (true, false)]:
          let
            speech = [unclear(is_nucleus_a, some(a)), unclear(is_nucleus_b, some(b))]
            text = speech.toLeaves.toText
            is_shared = MARK_GUESS & $a & $b & MARK_UNCLEAR in text
          check text.toHeards.spelled == speech.spelled
          check not (is_shared and SOUNDS_DIPHTHONG.anyIt($it == ($a)[^1] & ($b)[0]))
          if is_shared: inc count_shared else: inc count_parted
    check min(count_shared, count_parted) > 0


  test "Guess of unclear sound stands between marks, and neighbours in syllable share them":
    let (d, j) = (unclear(false, some(Sound.D)), unclear(false, some(Sound.J)))
    check [heard(Sound.E), heard(Sound.Apostrophe), unclear(guess = some(Sound.E))].toLeaves
      .toText == "e'¿e?."
    check [d, j, heard(Sound.I), heard(Sound.M)].toLeaves.toText == "¿dj?im."
    check [d, unclear(false), heard(Sound.I)].toLeaves.toText == "¿d??i."
    let (i, a) = (unclear(false, some(Sound.I)), unclear(true, some(Sound.A)))
    check [i, a].toLeaves.toText == "¿i?¿a?."  # One pair would name `ia`.
    var stressed = a
    stressed.stress = some(Percent(100))
    check [d, stressed].toLeaves.toText == "¿DA?."


  test "Text reads back as sounds it was written from, for random speech":
    for speech in speechesRandom(): check speech.toLeaves.toText.toHeards.spelled == speech.spelled


  test "Leaf that settled never changes, whatever sound comes next":
    var collector = Collector()
    for speech in speechesRandom():
      var leaves: seq[Leaf]
      for i, heard in speech:
        leaves.add collector.gather(heard)
        check speech[0..i].toLeaves[0..<leaves.len] == leaves
      check leaves & collector.finish == speech.toLeaves  # Next speech then starts as new.


  test "Leaves follow each other in text and in time":
    for speech in speechesRandom():
      let leaves = speech.toLeaves
      if speech.len > 0: check int(leaves[0].time_start) == int(speech[0].time_start)
      for i in 1..leaves.high:
        let (a, b) = (leaves[i-1], leaves[i])
        check b.start - a.finish in 0..1
        check int(b.time_start) >= int(a.time_finish)
        # Sounds follow each other at once, and only run of pauses holds less than its time.
        if a.kind != KindLeaf.Pause: check int(b.time_start) == int(a.time_finish)
        check int(b.time_finish) >= int(b.time_start)
        check not (a.kind == KindLeaf.Pause and b.kind == KindLeaf.Pause)


  test "Each unclear sound stands in syllable that is missing, with its chances":
    for speech in speechesRandom():
      let leaves = speech.toLeaves
      check leaves.toText.toHeards.countIt(not it.is_clear) == speech.countIt(not it.is_clear)
      for leaf in leaves:
        check (leaf.kind == KindLeaf.Missing) == (MARK_UNCLEAR in leaf.letters)
        if leaf.kind == KindLeaf.Missing: check leaf.chances == CHANCES
    let leaves = "mi,kl?ma".toHeards.toLeaves
    check leaves.mapIt(it.letters) == ["mi", "kl?", "ma", "."]
    check leaves.mapIt(it.kind) ==
        [KindLeaf.Syllable, KindLeaf.Missing, KindLeaf.Syllable, KindLeaf.Pause]


  test "Unclear consonant opens syllable of next vowel, and unclear vowel makes its own":
    let (consonant, vowel) = (unclear(as_nucleus = false), unclear(as_nucleus = true))
    check [heard(Sound.A), consonant, heard(Sound.I)].toLeaves.toText == "a,?i."
    check [heard(Sound.A), vowel, heard(Sound.I)].toLeaves.toText == "a,?,i."
    check [heard(Sound.A), consonant, consonant, heard(Sound.I)].toLeaves.toText == "a,??i."


  test "Syllable holds stress of its nucleus, and is capital where that chance is clear":
    for chance in Percent.low..Percent.high:
      var speech = "kla,m?.".toHeards
      for i in [2, 4]: speech[i].stress = some(chance)  # Clear nucleus, then unclear one.
      let leaves = speech.toLeaves
      for leaf in leaves[0..1]:
        check leaf.stress == some(chance)
        check (leaf.letters == leaf.letters.toUpperAscii) == (chance >= STRESS_CLEAR)
      check leaves[^1].stress.isNone
    check [heard(Sound.M)].toLeaves[0].stress.isNone  # No nucleus, so nothing to stress.
    var loud = heard(Sound.M)
    loud.stress = some(Percent(100))
    let closed = [heard(Sound.A), loud].toLeaves[0]
    check closed.letters == "am" and closed.stress == some(Percent(0))  # Consonant has no stress.


  test "Weights become whole percents that keep their order":
    var state = initRand(0)
    for _ in 1..SAMPLES:
      var weights: array[Reason, float]
      for reason in Reason: weights[reason] = if state.rand(2) == 0: 0.0 else: state.rand(1.0)
      if weights.sum == 0: continue
      let chances = weights.toChances
      check chances.sum == 100
      for a in Reason:
        check abs(float(chances[a]) - 100 * weights[a] / weights.sum) < 1
        for b in Reason:
          if weights[a] < weights[b]: check chances[a] <= chances[b]


  test "Chances that are not 100 in all are refused":
    var collector = Collector()
    expect AssertionDefect: discard collector.gather(Heard(is_clear: false))


  test "Guess of pause is refused, since its period would claim one":
    var collector = Collector()
    expect AssertionDefect: discard collector.gather(unclear(guess = some(Sound.Pause)))


  test "Silence alone gives one pause, and no sound gives no leaf":
    check newSeq[Heard]().toLeaves.len == 0
    check [heard(Sound.Pause), heard(Sound.Pause)].toLeaves.toText == "."
