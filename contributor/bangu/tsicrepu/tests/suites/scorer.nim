## Count how many sounds of known speech come back right, as unclear, as other ones or not at all.
##   Text heard is laid beside text said, so that fewest letters differ (`PROVENANCE.md`, Figures).
##     Mark beside letter costs least, since it claims sound and names none.
##     Wrong letter costs half of missing one beside one too many, so such pair counts as wrong.
##   Pause, stress and edges of syllables are left out, so count speaks of sounds alone.
##   Guess never counts as sound heard, so counts of texts with and without guesses compare.
##   It lives in suites, since library hears speech and never knows what was said (Article IX.11).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, sequtils, strutils]

import ../../src/tsicrepu
import ./speaker


const  #  Fix cost of each way that two texts can differ, in tenths of one letter.
  COST_MARK = 3  ## Weigh mark that stands for letter said.
  COST_MARK_EXTRA = 6  ## Weigh mark that stands for none.
  COST_LETTER = 10  ## Weigh letter that is wrong, missing or too many.

type  #  Define counts, and steps that lay two texts beside each other.
  Outcome* = enum  ## Define what became of one letter, said or written.
    Right = "right"  # Each letter said is one of first four.
    Marked = "marked"
    Wrong = "wrong"
    Missing = "missing"
    Extra = "extra"  # Letter or mark written here stands for no letter said.
    MarkedExtra = "marked extra"

  Score* = array[Outcome, int]  ## Define count of letters of each outcome.


func read(text: string): tuple[letters: string, guesses: seq[string]] =
  ## Keep letters and marks of text, without case, pauses and edges of syllables.
  ##   Guess counts as mark alone, one for each sound that it names, and stands beside that mark.
  var
    at = 0
    text = text.toLowerAscii
  while at < text.len:
    if text.continuesWith(MARK_GUESS, at):
      let last = text.find(MARK_UNCLEAR, at)
      for heard in text[at+MARK_GUESS.len..<last].toHeards:
        result.letters.add MARK_UNCLEAR
        result.guesses.add $heard.sound
      at = last
    elif text[at] in {'a'..'z', '\'', MARK_UNCLEAR}:
      result.letters.add text[at]
      result.guesses.add ""
    inc at


func letters*(text: string): string = text.read.letters
  ## Keep letters of text, and mark for each unclear sound.


func `+=`*(score: var Score, other: Score) =
  ## Add counts of other speech.
  for outcome, count in other: score[outcome] += count

func said*(score: Score): int = score[Right] + score[Marked] + score[Wrong] + score[Missing]
  ## Count letters said.

func written*(score: Score): int = score[Right] + score[Wrong] + score[Extra]
  ## Count letters written, marks aside.


func toLine*(score: Score): string =
  ## Spell counts on one line, each with its name, after count of letters said.
  result = $score.said & " said"
  for outcome, count in score: result.add ", " & $count & " " & $outcome


func lay(heard, said: string): seq[Outcome] =
  ## Lay letters heard beside letters said at least cost, and give each outcome in their order.
  ##   Of two ways at one cost, pair goes before letter too many, and that before missing one.
  ##   Time and storage grow with product of both lengths, i.e. 4.1 M places for passage.
  type Place = tuple[cost: int, outcome: Outcome]  #  Define cheapest way to one place.
  var places = newSeq[seq[Place]](heard.len + 1)

  # Fill cheapest way to each pair of places.
  for i in 0..heard.len:
    places[i].setLen(said.len + 1)
    for j in 0..said.len:
      if i == 0 and j == 0: continue
      let is_mark = i > 0 and heard[i-1] == MARK_UNCLEAR
      var best: Place = (int.high, Right)
      if i > 0 and j > 0:
        let (cost, outcome) =
          if is_mark: (COST_MARK, Marked)
          elif heard[i-1] == said[j-1]: (0, Right)
          else: (COST_LETTER, Wrong)
        best = (places[i-1][j-1].cost + cost, outcome)
      if i > 0:
        let (cost, outcome) =
          if is_mark: (COST_MARK_EXTRA, MarkedExtra) else: (COST_LETTER, Extra)
        if places[i-1][j].cost + cost < best.cost:
          best = (places[i-1][j].cost + cost, outcome)
      if j > 0 and places[i][j-1].cost + COST_LETTER < best.cost:
        best = (places[i][j-1].cost + COST_LETTER, Missing)
      places[i][j] = best

  # Walk back from both ends, and take each step of cheapest way.
  var (i, j) = (heard.len, said.len)
  while i > 0 or j > 0:
    let outcome = places[i][j].outcome
    result.add outcome
    if outcome != Missing: dec i
    if outcome notin {Extra, MarkedExtra}: dec j
  result.reverse


func score*(heard, said: string): Score =
  ## Count each outcome of letters heard beside letters said.
  for outcome in lay(heard.letters, said.letters): inc result[outcome]


func outcomes*(heard, said: string): seq[Outcome] =
  ## Give what became of each letter said, in order of text.
  lay(heard.letters, said.letters).filterIt(it notin {Extra, MarkedExtra})


func guessed*(heard, said: string): int =
  ## Count marks that stand for letter said, and whose guess names that sound.
  ##   Diphthong should name both of its letters, and mark stands for either one.
  let
    (letters, guesses) = heard.read
    said = said.letters
  var i, j = 0  # Count letters heard, and letters said, so far.
  for outcome in lay(letters, said):
    if outcome == Marked and guesses[i].len > 0:
      let places = max(0, j - guesses[i].high)..j
      result += ord(places.anyIt(said.continuesWith(guesses[i], it)))
    if outcome != Missing: inc i
    if outcome notin {Extra, MarkedExtra}: inc j
