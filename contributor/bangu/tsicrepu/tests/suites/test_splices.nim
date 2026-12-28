## Hold that words read again alone take place of same words of reading, where they are better.
##   Speech is chances made for each law (`reader.nim`).
##   Real judge heard synthetic voices read words again (`PROVENANCE.md`, Words read again).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[math, random, sequtils, unittest]

import ../../app/teaching/[alignments, readings, sentences, slips, texts]
import ../../app/teaching/repeats {.all.}  # Laws read bounds that both kinds of cut share.
import ../../app/teaching/splices {.all.}  # One law reads what `surround` gives.
import ../../src/tsicrepu
import ./[reader, recorder]


const  #  Fix samples.
  SPEECHES = 300  ## Count random speeches that each law takes.
  SPEECHES_LEAST = 200  ## Fix least of them that law should hold for, so guard passes enough.
  SEED = 919  ## Fix seed, so each run makes same speeches.
  SHARE_KEPT = 0.02
    ## Bound share of slips that stay: short wrong sound beside cut can look like silence there.
    ##   Word of one sound is read again here too, which `test_repeats.nim` leaves out.
  SHARE_QUIET = 0.25  ## Fix height of voice in recording of few words, beside that of reading.
  SHARE_SAME = 0.005
    ## Bound share of cuts that stand elsewhere, since wrong word can say sounds of word beside it.
  SHARE_SOFT = 0.4'f32  ## Fix chance of sound that model hears in noise, beside silence.
  SHARE_MUMBLED = 0.45'f32
    ## Fix chance of mumbled sound, where silence has 0.3, so that frame holds neither for sure.
  SAMPLES_SOFT = RATE div 100  ## Fix samples over which sound rises beside cut, i.e. 10 ms.
  TOLERANCE = 0.05
    ## Bound share by which height of joined words can stand off that of reading.
    ##   Recording fades over 10 ms at each end, which its level counts too.
  WEIGHT_LOST = ln(float(reader.CHANCE_SAID)) - ln(1e-4)
    ## Give weight of one sound that is not there at all, by least chance that path reads.


func again(utterance: Utterance, state: var Rand): Again =
  ## Choose one word of sentence or some, which speaker reads again.
  result.said = utterance.text.toSaid
  result.sounds = utterance.sounds
  let
    spans = result.said.spansWord
    first = state.rand(spans.high)
  result.words = first..min(spans.high, first + state.rand(2))
  result.span = spans[result.words.a].a..spans[result.words.b].b


func spoil(sounds: seq[int]; at: int; state: var Rand): seq[int] =
  ## Say other sound in this place, which none beside it is.
  result = sounds
  result[at] = other(sounds[max(0, at-1)..min(at+1, sounds.high)], state)


func isAlone(sounds: seq[int]; at: int): bool =
  ## Say whether sound differs from both beside it, since one long sound says two that are same.
  ##   Glide and vowel of one letter are same too (`toScores`).
  let beside = sounds[max(0, at-1)..<at] & sounds[at+1..min(at+1, sounds.high)]
  sounds[at].letter notin beside.mapIt(it.letter)


func join(scores, scores_few: Scores; splice: Splice): Scores =
  ## Give scores of joined reading.
  scores[splice.before] & scores_few[splice.own] & scores[splice.after]


func splice(again: Again; sounds, sounds_few: seq[int]): tuple[splice: Splice, scores: Scores] =
  ## Say reading and then these words alone, and give joined scores.
  let
    scores = sounds.speak.scores
    scores_few = sounds_few.speak(take = 1).scores
  result.splice = scores.findSplice(scores_few, again.said, again.words)
  result.scores =
    if result.splice.taken.len == 0: scores else: scores.join(scores_few, result.splice)


func mumble(speech: Speech; places: Slice[int]): Speech =
  ## Say these sounds of speech so that model hears each one, but none clearly.
  result = speech
  for frame in speech.places[places.a].a..speech.places[places.b].b:
    if speech.frames[frame].silent == 1: continue
    for chance in result.frames[frame].plain.mitems: chance *= SHARE_MUMBLED / reader.CHANCE_SAID
    for chance in result.frames[frame].glide.mitems: chance *= SHARE_MUMBLED / reader.CHANCE_SAID
    result.frames[frame].silent = 0.3
  result.scores = result.frames.toScores


func quiet(gap: int): int = min(FRAMES_EDGE, gap div 2)
  ## Give frames that stay at one side of cut, of so many quiet ones before sound that falls out.


proc record(frames: seq[Shares]; height: float; state: var Rand): Wave =
  ## Record speech whose voice has this height, and which is quiet where nothing is said.
  var recording = Recording()
  for i, shares in frames:
    recording.record(1, if shares.silent == 1: 0.0 else: height, state)
  recording.wave



suite "Internal: Splices":
  setup:
    var state = initRand(SEED)
    let utterances = newSeqWith(SPEECHES, state.utter)
    var count, count_kept = 0  # Counts speeches that law held for, and those whose slip stays.


  test "Recording says which words of text it holds, also where it holds them twice":
    for utterance in utterances:
      let
        again = utterance.again(state)
        words = again.said.splitSaid
        own = again.sounds[again.span]
      for few in [own.speak, speak(own & own)]:
        let found = few.scores.findSentences(words)
        check words[found].concat.mapIt(it.reading) == own


  test "Sound that went wrong in reading is right once its words are read again":
    for utterance in utterances:
      let
        again = utterance.again(state)
        at = state.rand(again.span)
      if not again.sounds.isAlone(at): continue
      inc count
      let
        (splice, scores) = again.splice(again.sounds.spoil(at, state), again.sounds[again.span])
      check again.said[at].word in splice.taken
      check splice.slips.len == 0
      check splice.weight > 0.99 * WEIGHT_LOST  # Other sound inside word can add its own.
      check splice.weight < 2 * WEIGHT_LOST
      count_kept += ord(scores.findSlips(again.sounds).len > 0)
    check count > SPEECHES_LEAST
    check float(count_kept) <= SHARE_KEPT * float(count)


  test "Word that speaker left out stands in its place once it is read again":
    for utterance in utterances:
      let
        again = utterance.again(state)
        word = state.rand(again.words)
        rest = toSeq(again.said.low..again.said.high).filterIt(again.said[it].word != word)
      if 2 * rest.len < again.said.len: continue  # Else speech is too short for whole text.
      inc count
      let (splice, scores) = again.splice(
        rest.mapIt(again.sounds[it]), again.sounds[again.span])
      check word in splice.taken
      count_kept += ord(scores.findSlips(again.sounds).len > 0)
    check count > SPEECHES_LEAST div 2
    check float(count_kept) <= SHARE_KEPT * float(count)


  test "Words that are right in both come from recording, since speaker chose to read them again":
    for utterance in utterances:
      let
        again = utterance.again(state)
        (splice, scores) = again.splice(again.sounds, again.sounds[again.span])
      check splice.taken.len == again.words.len
      check abs(splice.weight) < 1e-3  # Neither is better.
      count_kept += ord(scores.findSlips(again.sounds).len > 0)
    check float(count_kept) <= SHARE_KEPT * SPEECHES


  test "Word that went wrong in recording stays out, and its slip is named":
    for utterance in utterances:
      let
        again = utterance.again(state)
        at = state.rand(again.span)
      if not again.sounds.isAlone(at): continue
      inc count
      let few = again.sounds.spoil(at, state)[again.span]
      for sounds in [again.sounds, again.sounds.spoil(at, state)]:  # Reading can be wrong too.
        let (splice, _) = again.splice(sounds, few)
        check again.said[at].word notin splice.taken
        if splice.words.len == 0: check again.span.len == 1  # Recording says no sound of word.
        else:
          check splice.slips.len > 0
          check splice.slips.allIt(it.at in again.span.a..again.span.b+1)
        if again.words.len == 1: check splice.weight == 0
    check count > SPEECHES_LEAST


  test "Silence, noise, other words and speech that is too short change nothing":
    for i, utterance in utterances:
      let
        again = utterance.again(state)
        lacking = toSeq(Sound.B..Sound.Z).mapIt(Phone(role: Role.Plain, sound: it).reading)
          .filterIt(it notin again.sounds)
      if again.sounds.len < 4 or lacking.len == 0: continue  # Long text can hold each sound.
      inc count
      var noise = Phone(role: Role.Plain, sound: state.rand(Sound.B..Sound.Z)).reading.toShares
      for chance in noise.plain.mitems: chance *= SHARE_SOFT / reader.CHANCE_SAID
      noise.silent = 1 - SHARE_SOFT
      let
        others = newSeqWith(4, state.sample(lacking))
        rest = again.sounds[0..<again.span.a] & again.sounds[again.span.b+1..^1]
        spoiled = again.sounds.spoil(state.rand(again.span), state)
        # Reading is right, wrong, or lacks these words; each speech takes one pair, in turn.
        sounds = [again.sounds, spoiled, rest & others][i mod 3]
        few = [
          newSeqWith(50, SILENCE.toShares), newSeqWith(50, noise), others.speak.frames,
          newSeqWith(1, SILENCE.toShares), @[]
        ][i mod 5].toScores
        found = few.findSentences(again.said.splitSaid)
        splice = sounds.speak.scores.findSplice(few, again.said, found)
      check splice.taken.len == 0
      check splice.words.len == 0  # Report says so, in place of naming words.
    check count > SPEECHES_LEAST
    let said = "coi munje".toSaid
    for few in [0, 3]:  # Reading itself can be empty, or too short for its text.
      check newSeqWith(few, SILENCE.toShares).toScores.findSplice(
        said.mapIt(it.reading).speak.scores, said, 0..1).taken.len == 0


  test "Words that text holds twice go where reading said them worst":
    let
      said = "lo gerku cu viska lo mlatu gi'e viska lo cipni".toSaid
      sounds = said.mapIt(it.reading)
      spans = said.spansWord
    for (words, places) in [(0..0, @[0, 4, 8]), (3..4, @[3, 7])]:
      for place in places:
        let
          at = spans[place].b
          scores = sounds.spoil(at, state).speak.scores
          few = sounds[spans[words.a].a..spans[words.b].b].speak.scores
          splice = scores.findSplice(few, said, words)
        check splice.words == place..place+words.len-1
        check place in splice.taken


  test "Each cut stands in quiet halfway to sound that falls out, or right before it":
    for utterance in utterances:
      let
        again = utterance.again(state)
        words = again.said.spansWord
        # Speaker says word before and after these ones too, first of which is wrong in recording.
        read = max(0, again.words.a - 1)..min(again.said[^1].word, again.words.b + 1)
        (first, last) = (words[read.a].a, words[read.b].b)
      var few_sounds = again.sounds[first..last]
      if read.a < again.words.a: few_sounds = few_sounds.spoil(0, state)
      if read.b > again.words.b: few_sounds = few_sounds.spoil(few_sounds.high, state)
      if again.sounds.spoil(again.span.a, state).len < 4: continue
      if (again.span.a - 1 .. again.span.b + 1).anyIt(
        it in 0..again.sounds.high and not again.sounds.isAlone(it)): continue
      for is_close in [false, true]:
        let
          wrong = again.sounds.spoil(again.span.a, state).spoil(again.span.b, state)
          old = if is_close: wrong.speakClosely else: wrong.speak
          few = if is_close: few_sounds.speakClosely else: few_sounds.speak(take = 1)
          splice = old.scores.findSplice(few.scores, again.said, read)
        if splice.taken != again.words: continue  # Word of one sound can look right in recording.
        inc count
        var (before, after) = (NONE, NONE)
        if again.span.a > 0:
          let gap = old.places[again.span.a].a - old.places[again.span.a-1].b - 1
          before = 0..old.places[again.span.a-1].b + gap.quiet
        if again.span.b < again.sounds.high:
          let gap = old.places[again.span.b+1].a - old.places[again.span.b].b - 1
          after = old.places[again.span.b+1].a - gap.quiet .. old.scores.high
        count_kept += ord((splice.before, splice.after) != (before, after))
        check splice.before.len == 0 or splice.after.len == 0 or splice.before.b < splice.after.a
        let
          (opens, closes) = (again.span.a - first, again.span.b - first)
          edge = if opens > 0: few.places[opens-1].b else: -1
          edge_next = if closes < few.places.high: few.places[closes+1].a else: few.scores.len
        check splice.own.a == few.places[opens].a - (few.places[opens].a - edge - 1).quiet
        check splice.own.b == few.places[closes].b + (edge_next - few.places[closes].b - 1).quiet
    check count > SPEECHES_LEAST
    check float(count_kept) <= SHARE_SAME * float(count)


  test "Word that recording mumbles stays out, and cut stops right beside it":
    for i, utterance in utterances:
      let
        again = utterance.again(state)
        spans = again.said.spansWord
      if again.words.len != 2: continue
      let
        (mumbled, clear) = if i mod 2 == 0: (again.words.a, again.words.b)
          else: (again.words.b, again.words.a)
        few = again.sounds[again.span].speakClosely.mumble(
          spans[mumbled].a-again.span.a..spans[mumbled].b-again.span.a)
        splice = again.sounds.spoil(state.rand(spans[clear]), state).speak.scores.findSplice(
          few.scores, again.said, again.words)
        own = few.places[spans[clear].a-again.span.a].a..few.places[spans[clear].b-again.span.a].b
      if not (again.sounds.isAlone(spans[clear].a) and again.sounds.isAlone(spans[clear].b)):
        continue
      if splice.taken.len == 0: continue  # Word of one sound can look like slip beside mumbled one.
      inc count
      check splice.taken == clear..clear
      if i mod 2 == 0: check splice.own.a == own.a
      else: check splice.own.b == own.b
    check count > SPEECHES_LEAST div 5


  test "Cuts never cross where reading mumbles other word between them":
    for utterance in utterances:
      let
        again = utterance.again(state)
        lacking = toSeq(Sound.B..Sound.Z).mapIt(Phone(role: Role.Plain, sound: it).reading)
          .filterIt(it notin again.sounds)
      if again.span.a == 0 or again.span.b == again.sounds.high or lacking.len == 0: continue
      inc count
      let
        others = newSeqWith(3, state.sample(lacking))
        rest = again.sounds[again.span.b+1..^1]
        old = speakClosely(again.sounds[0..<again.span.a] & others & rest).mumble(
          again.span.a..again.span.a+2)
        splice = old.scores.findSplice(
          again.sounds[again.span].speak.scores, again.said, again.words)
      check splice.taken == again.words
      check splice.before.b < splice.after.a
      check splice.before.b >= old.places[again.span.a-1].b
      check splice.after.a <= old.places[again.span.a+3].a
    check count > SPEECHES_LEAST div 5


  test "Recording that opens and ends in voice rises from nothing, with quiet around it":
    for count_samples in [0, 5, 2 * SAMPLES_SOFT, 1_000]:
      let samples = Wave(samples: newSeqWith(count_samples, 1'f32)).surround.samples
      check samples.len == count_samples + 2 * FRAMES_EDGE * SAMPLES_FRAME
      for distance in 0 ..< FRAMES_EDGE * SAMPLES_FRAME + min(SAMPLES_SOFT, count_samples):
        let most = max(0, distance + 1 - FRAMES_EDGE * SAMPLES_FRAME) / SAMPLES_SOFT
        check samples[distance] <= most
        check samples[^(distance+1)] <= most


  test "Joined reading holds words at its own level, with no click, and hears itself once":
    for utterance in utterances[0..<40]:
      let
        again = utterance.again(state)
        at = state.rand(again.span)
      if not again.sounds.isAlone(at): continue
      let
        spoiled = again.sounds.spoil(at, state).speak
        around = newSeqWith(FRAMES_EDGE, SILENCE.toShares)
        voice = again.sounds[again.span].speak(take = 1)
        few = voice.frames[voice.places[0].a..voice.places[^1].b]  # Speaker trimmed file close.
        few_around = around & few & around  # Model hears silence that program puts there.
        splice = spoiled.scores.findSplice(few_around.toScores, again.said, again.words)
      if spoiled.scores.keepBest(again.said).repeats.len > 0:
        continue  # Sound that was spoiled can look like word said twice.
      inc count
      var joined = spoiled.frames[splice.before] & few_around[splice.own] &
        spoiled.frames[splice.after]
      for i, shares in joined.mpairs: shares.stress = float32(i / joined.len)
      var
        hearings = @[spoiled.frames, few_around, @[SILENCE.toShares], joined]
        heard = 0  # Counts hearings.
      hearings[2] = around & around & newSeqWith(20, SILENCE.toShares)
      proc hear(spectrum: Spectrum): seq[Shares] =
        ## Give chances of reading, of two recordings, and of joined reading, in this order.
        result = hearings[heard]
        check abs(spectrum.steps div STEPS_FRAME - result.len) <= 2
        inc heard
      var reading = record(spoiled.frames, HEIGHT, state).hearBest(hear, @[again.said])
      let
        waves = [
          record(few, HEIGHT * SHARE_QUIET, state),
          record(newSeqWith(20, SILENCE.toShares), HEIGHT, state)
        ]
        splices = reading.splice(waves, hear, again.said)
      check splices.mapIt(it.taken.len > 0) == [true, false]
      check splices[0].taken == splice.taken
      check heard == 4
      check reading.stresses == hearings[3].mapIt(it.stress)
      check reading.toWhole(100) == 100  # Times are those of joined reading.

      # Read level where words speak, and at each side of both cuts.
      let
        words = again.said.spansWord
        places = reading.scores.align(again.sounds).places
        own = places[words[splice.taken.a].a..words[splice.taken.b].b]
        samples = reading.wave.samples
        opens = splice.before.len * SAMPLES_FRAME + SAMPLES_AHEAD
        closes = opens + splice.own.len * SAMPLES_FRAME
      check splices[0].time == own[0].a * MILLISECONDS_FRAME
      for place in own:
        let
          first = place.a * SAMPLES_FRAME + SAMPLES_AHEAD
          part = samples[first+SAMPLES_SOFT..<first+place.len*SAMPLES_FRAME-SAMPLES_SOFT]
          level = sqrt(part.mapIt(float(it) * float(it)).sum / float(part.len))
        check abs(level * sqrt(2.0) - HEIGHT) < TOLERANCE * HEIGHT
      for (joint, is_there) in [(opens, splice.before.len > 0), (closes, splice.after.len > 0)]:
        if not is_there: continue
        for distance in 0..<SAMPLES_SOFT:
          for at in [joint - 1 - distance, joint + distance]:
            check abs(samples[at]) <= 1.1 * HEIGHT * float(distance + 1) / SAMPLES_SOFT
    check count > 15


  test "Repeat that was cut before has no time in joined reading":
    let
      said = "coi munje gerku".toSaid
      sounds = said.mapIt(it.reading)
      whole = speak(sounds[0..7] & sounds[3..^1])
      kept = whole.scores.keepBest(said).kept.mapIt(whole.frames[it]).concat
      few = speak(sounds[8..^1], take = 1).frames
      splice = kept.toScores.findSplice(few.toScores, said, 2..2)
      hearings = @[
        whole.frames, kept, few, kept[splice.before] & few[splice.own] & kept[splice.after]]
    var heard = 0  # Counts hearings.
    proc hear(spectrum: Spectrum): seq[Shares] =
      ## Give chances of whole reading, of joined one, of few words, and of what holds both.
      result = hearings[heard]
      inc heard
    var reading = record(whole.frames, HEIGHT, state).hearBest(hear, @[said])
    check reading.repeats.len == 1
    check reading.splice([record(few, HEIGHT, state)], hear, said)[0].taken == 2..2
    check reading.repeats.len == 0
    check reading.toWhole(500) == 500
