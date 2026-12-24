## Cut reading into phrases, each short enough for one clip, with what each one says.
##   Phrase ends where speaker was quiet longest, so no cut goes through word.
##   Sentence with slip gives no phrase, since its error should teach nothing (`slips.nim`).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, sequtils, tables]

import ./[alignments, readings, slips, texts]


const  #  Bound phrases.
  FRAMES_PHRASE = 300  ## Bound frames of phrase, i.e. 6 s, so that clip holds one or more.
  FRAMES_EDGE = 10  ## Bound frames of quiet that phrase keeps at each end.
  SHARE_CLEAR_LEAST = 0.7  ## Fix least share of clear sounds in reading that can be judged.
  SLIPS_HABIT = 3  ## Fix least slips on one sound that make habit.
  SHARE_HABIT = 0.1  ## Fix least share of its places where sound of habit slips.

type  #  Define phrases, what reading holds, and habits.
  Phrase* = object  ## Define part of sentence.
    frames*: Slice[int]
    readings*: seq[int]

  Sentence* = object  ## Define sentence as speaker read it.
    slips*: seq[Slip]  ## Hold slips, counted from first sound of sentence.
    phrases*: seq[Phrase]  ## Hold phrases; empty where sentence holds slip.

  Reading* = object  ## Define what one file holds.
    sentences*: seq[Sentence]
    share_clear*: float  ## Give share of its sounds that are clear.

  Habit* = object  ## Define sound that speaker often says wrong, or not at all.
    letter*: string
    slips*: int  ## Count places where it slips.
    count*: int  ## Count its places in text.


func cut(places: openArray[Slice[int]]; said: openArray[Said]; span: Slice[int]): seq[Slice[int]] =
  ## Split run of sounds at widest quiet between two words, until each part is short.
  if places[span.b].b - places[span.a].a < FRAMES_PHRASE: return @[span]
  var (at, widest) = (-1, -1)
  for i in span.a+1..span.b:
    let quiet = places[i].a - places[i-1].b
    if said[i].word != said[i-1].word and quiet > widest: (at, widest) = (i, quiet)
  if at < 0: return @[span]  # One word stays whole, however long it lasts.
  places.cut(said, span.a..at-1) & places.cut(said, at..span.b)


func isClear*(reading: Reading): bool = reading.share_clear >= SHARE_CLEAR_LEAST
  ## Say whether reading is clear enough, since noise makes slips that speaker never made.


func toReading*(scores: Scores, sentences: seq[seq[Said]]): Reading =
  ## Read speech that holds these sentences, all of them in order.
  let
    said = sentences.concat
    readings = said.mapIt(it.reading)
    places = scores.align(readings).places
    found = scores.findSlips(readings)
  result.share_clear = scores.shareClear(places, readings)
  var first = 0
  for own in sentences:
    let last = first + own.high
    var sentence: Sentence
    for slip in found:
      if slip.at in first..last or (last == said.high and slip.at > last):  # None comes after.
        sentence.slips.add slip
        sentence.slips[^1].at -= first
    let is_followed = found.anyIt(it.fault == Fault.Extra and it.at == last + 1)
      # Sound between two sentences is named in later one, and can stand in edge of this one.
    if sentence.slips.len == 0 and not is_followed and places.len > 0:
      for part in places.cut(said, first..last):
        let
          before = if part.a > 0: (places[part.a-1].b + places[part.a].a) div 2 else: 0
          after =
            if part.b < places.high: (places[part.b].b + places[part.b+1].a) div 2
            else: scores.high
        sentence.phrases.add Phrase(
          frames: max(before, places[part.a].a - FRAMES_EDGE)..
              min(after, places[part.b].b + FRAMES_EDGE),
          readings: readings[part]
        )
    result.sentences.add sentence
    first = last + 1


func habits*(reading: Reading, sentences: seq[seq[Said]]): seq[Habit] =
  ## Give each sound that slips often, most slips first, since practice mends it at once.
  ##   Extra sound counts for none, since text has no place for it.
  var found: OrderedTable[string, Habit]
  for i, sentence in reading.sentences:
    for said in sentences[i]:
      let letter = said.reading.letter
      inc found.mgetOrPut(letter, Habit(letter: letter)).count
    for slip in sentence.slips:
      if slip.fault != Fault.Extra: inc found[sentences[i][slip.at].reading.letter].slips
  result = found.values.toSeq.filterIt(
    it.slips >= SLIPS_HABIT and float(it.slips) >= SHARE_HABIT * float(it.count))
  result.sort(proc (a, b: Habit): int = cmp(b.slips, a.slips))
