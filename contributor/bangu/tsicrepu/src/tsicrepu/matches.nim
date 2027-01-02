## Find which of few known lines speaker said, so that voice can work program.
##   Collector writes any sounds at all, and here each line is known before, so near one is enough.
##   Line is as far from speech as sounds that must change, go or come (Levenshtein distance).
##     Unclear sound counts half, since guess of it is often wrong.
##   Stress, pauses and commas count nothing: speaker moves first two, and last one is no sound.
##   Caller judges match by what of line went wrong, and by `lead`, which says how alone it stands.
##     `PROVENANCE.md`, Lines by voice, gives what synthetic voices and plain speech came to.
##   Rejected: voiced and unvoiced letter at half distance, as `k` and `g`, which gained nothing.
##   Cost: work grows with sounds of speech times those of all lines, so caller keeps both short.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, sequtils, strutils]

import ./leaves


type  #  Define what was heard, and which line stands nearest to it.
  Letter = tuple[letter: char, cost: float]
    ## Define one letter heard, with what it costs where line has other one or none.

  Match* = object  ## Define nearest line.
    at*: int  ## Give place of line in list.
    letters*: float  ## Count letters that went wrong, unclear ones half.
    share*: float  ## Give same for each letter of line.
    lead*: float  ## Give how much further next line stands, in letters.

const  #  Fix what sounds cost.
  COST_CLEAR = 1.0  ## Fix cost of letter that line lacks or has otherwise.
  COST_UNCLEAR = 0.5  ## Fix cost of letter that listener guessed.
  LETTERS_LINE = {'a'..'z', '\''}  ## List what is letter of line; all else is space or mark.


func toLetters(leaves: openArray[Leaf]): seq[Letter] =
  ## Give each letter heard, without marks; `MARK_GUESS` opens unclear ones.
  ##   Unclear sound with no guess is letter of no line.
  for leaf in leaves:
    if leaf.kind == KindLeaf.Pause: continue
    var cost = COST_CLEAR
    for letter in leaf.letters.replace(MARK_GUESS, "(").toLowerAscii:
      case letter
      of '(': cost = COST_UNCLEAR
      of MARK_UNCLEAR:
        if cost == COST_CLEAR: result.add (letter, COST_UNCLEAR)
        cost = COST_CLEAR
      else: result.add (letter, cost)


func distance(heard: openArray[Letter], line: string): float =
  ## Count what parts letters heard from those of line, by row of table for each letter heard.
  var row = toSeq(0..line.len).mapIt(float(it))
  for (letter, cost) in heard:
    var before = row[0]  # Hold distance before this letter, up to letter of line before.
    row[0] += cost
    for i in 1..line.len:
      let changed = before + (if letter == line[i-1]: 0.0 else: cost)
      before = row[i]
      row[i] = min([changed, row[i] + cost, row[i-1] + COST_CLEAR])
  row[^1]


func findMatch*(leaves: openArray[Leaf], lines: openArray[string]): Option[Match] =
  ## Find line whose letters stand nearest to speech; `none` where it holds no letter.
  ##   First of two that stand alike is given, with lead of 0.
  let heard = leaves.toLetters
  if heard.len == 0 or lines.len == 0: return
  var match = Match(at: -1, letters: Inf, share: Inf, lead: Inf)
  for at, line in lines:
    let
      letters = line.toLowerAscii.filterIt(it in LETTERS_LINE).join
      distance = heard.distance(letters)
    if distance < match.letters:
      match = Match(
        at: at, letters: distance, share: distance / float(letters.len),
        lead: match.letters - distance
      )
    else: match.lead = min(match.lead, distance - match.letters)
  some(match)
