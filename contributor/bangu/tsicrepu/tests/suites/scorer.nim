## Count how many sounds of known speech come back right, as unclear, as other ones or not at all.
##   Text heard is laid beside text said, so that fewest letters differ (`PROVENANCE.md`, Figures).
##     Mark beside letter costs least, since it claims sound and names none.
##     Wrong letter costs half of missing one beside one too many, so such pair counts as wrong.
##   Pause, stress and edges of syllables are left out, so count speaks of sounds alone.
##   It lives in suites, since library hears speech and never knows what was said (Article IX.11).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, sequtils, strutils]

import ../../src/tsicrepu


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


func letters*(text: string): string =
  ## Keep letters and marks of text, without case, pauses and edges of syllables.
  for letter in text.toLowerAscii:
    if letter in {'a'..'z', '\'', MARK_UNCLEAR}: result.add letter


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
