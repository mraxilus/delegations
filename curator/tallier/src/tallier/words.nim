## Count words of script that ran, from stretches of it that engine counted.
##   Word is name or number, as `length_1` or `16`; signs, strings, patterns and comments hold none.
##     So each statement more, and each turn more of body of loop, adds words that no call shows.
##     Name that got longer adds none, since word counts one whatever its length.
##   Rejected: count of lines, since script that was made small stands on one line whole.
##   Rejected: sum of counts of stretches, which engine joins where neighbours ran alike.
##     Branch that ran less often would then add stretch, and read as more work.
##   Cost: engine counts turns of body alone, so condition and step of loop count once each start.
##     So loop with no body shows no turn, as `for (i = 0; list[i] !== 9; i++);`.
##   Cost: work inside engine shows as one word, as `slice` of long list and `JSON.parse`.
##   Slash divides after value, and else opens pattern, so sign before it is read as compiler does.
##     Rejected: slash that always divides. Pattern can hold quote or `//`, and hid 40 to 90% of
##         words of five scripts that stand on one line (review of #1970, 2026-12-27).
##     Cost: slash after `}` opens pattern, though value can end there, as function that is divided.
##     Cost: `of` is always word of language, though script can name variable so.
##   Places count units of UTF-16, as engine counts them.

{.experimental: "strictFuncs".}

import std/[algorithm, strutils]


const  #  List words after which slash opens pattern.
  WORDS_AWAITING = [
    "await", "case", "default", "delete", "do", "else", "in", "instanceof", "new", "of", "return",
    "throw", "typeof", "void", "yield"
  ]  ## List words that want value after them.
  WORDS_HEAD = ["for", "if", "while", "with"]
    ## List words whose head stands in brackets, and wants statement after it.

type  #  Define what engine tells of script, and what script holds open.
  Stretch* = tuple[start, finish, runs: int]
    ## Define stretch of script that ran so often, but for each shorter one inside it.

  Opened {.pure.} = enum  ## Define what bracket opened.
    Plain  ## Say that its partner ends value, or block.
    Head  ## Say that it holds head of loop or branch.
    Hole  ## Say that it holds value inside template.



#[ Places ]#

func isWordy(sign: char): bool = sign in {'a'..'z', 'A'..'Z', '0'..'9', '_', '$', '\x80'..'\xFF'}
  ## Tell whether sign is part of word, as each sign past ASCII is.


func skipWord(script: string, at: int): int =
  ## Find end of word, or of flags of pattern, that opens there; place itself where none does.
  result = at
  while result < script.len and script[result].isWordy: inc result


func skipQuoted(script: string, at: int): int =
  ## Find end of string that opens there; mark with no partner on its line closes at once.
  ##   String goes on past line that ends in `\`, and end of line can be two signs.
  var place = at + 1
  while place < script.len and script[place] != '\n':
    if script[place] == script[at]: return place + 1
    place += (if script[place] != '\\': 1 elif script.continuesWith("\r\n", place + 1): 3 else: 2)
  at + 1


func skipTemplate(script: string, at: int): tuple[finish: int, is_holed: bool] =
  ## Find end of text of template from there on, and say whether hole opens at it.
  var place = at
  while place < script.len:
    if script[place] == '`': return (place + 1, false)
    if script.continuesWith("${", place): return (place + 2, true)
    place += (if script[place] == '\\': 2 else: 1)
  (script.len, false)


func skipPattern(script: string, at: int): int =
  ## Find end of pattern that opens there, with its flags; slash alone on its line divides.
  ##   Slash inside square brackets ends no pattern.
  var
    place = at + 1
    is_listed = false
  while place < script.len and script[place] != '\n':
    case script[place]
    of '[': is_listed = true
    of ']': is_listed = false
    of '\\': inc place
    of '/':
      if not is_listed: return script.skipWord(place + 1)
    else: discard
    inc place
  at + 1


func skipComment(script: string, at: int): int =
  ## Find end of comment that opens there; place itself where none does.
  ##   First line names program that runs script, where it opens with `#!`.
  if script.continuesWith("//", at) or (at == 0 and script.startsWith("#!")):
    result = at
    while result < script.len and script[result] != '\n': inc result
  elif script.continuesWith("/*", at):
    result = at + 2
    while result < script.len and not script.continuesWith("*/", result): inc result
    result = min(result + 2, script.len)
  else: result = at


func placesWords*(script: string): seq[int] =
  ## List place of each word of script, in order.
  var
    at = 0
    units = 0
    opened: seq[Opened]
    word = ""  # Holds last word, while no other sign came since; empty after `.` or `#`.
    is_member = false  # Says that such sign stands before next word, so it is none of language.
    is_valued = false  # Says that value ended last, so slash divides.

  template passTo(finish: int) =
    ## Go on to that byte, and count units on way.
    let bound = min(finish, script.len)  # Template would else work it out again at each byte.
    while at < bound:
      if (ord(script[at]) and 0xC0) != 0x80: units += (if ord(script[at]) >= 0xF0: 2 else: 1)
      inc at

  template passTemplate() =
    ## Go on past text of template, up to its end or to value inside it.
    let (finish, is_holed) = script.skipTemplate(at + 1)
    if is_holed: opened.add Opened.Hole
    is_valued = not is_holed
    passTo(finish)

  # Note place of each word, and what each other sign means for slash after it.
  while at < script.len:
    # Pass word, and what stands between signs with no meaning for slash after it.
    let sign = script[at]
    if sign.isWordy:
      result.add units
      let finish = script.skipWord(at)
      word = if is_member: "" else: script[at..<finish]
      is_member = false
      is_valued = word notin WORDS_AWAITING
      passTo(finish)
      continue
    let finish = if sign in Whitespace: at + 1 else: script.skipComment(at)
    if finish > at:
      passTo(finish)
      continue

    # Pass sign, or all that it opens, and see whether value ends there.
    let
      is_head = word in WORDS_HEAD
      is_number = word.len > 0 and word[0] in Digits  # Dot can end it.
    word = ""
    is_member = false
    case sign
    of '"', '\'':
      is_valued = true
      passTo(script.skipQuoted(at))
    of '`': passTemplate()
    of '/':
      if is_valued:
        is_valued = false
        passTo(at + 1)
      else:
        is_valued = true
        passTo(script.skipPattern(at))
    of '(', '{':
      opened.add(if is_head: Opened.Head else: Opened.Plain)
      is_valued = false
      passTo(at + 1)
    of ')':
      is_valued = opened.len == 0 or opened.pop != Opened.Head
      passTo(at + 1)
    of '}':
      if opened.len > 0 and opened.pop == Opened.Hole: passTemplate()
      else:
        is_valued = false
        passTo(at + 1)
    of ']':
      is_valued = true
      passTo(at + 1)
    of '+', '-':  # Doubled sign takes value before it or after it, so what was so stays.
      let is_doubled = at + 1 < script.len and script[at+1] == sign
      if not is_doubled: is_valued = false
      passTo(at + (if is_doubled: 2 else: 1))
    else:
      let is_spread = script.continuesWith("...", at)
      is_member = sign in {'.', '#'} and not is_spread
      is_valued = sign == '.' and is_number
      passTo(at + (if is_spread: 3 else: 1))



#[ Runs ]#

func countWords*(places: seq[int], stretches: seq[Stretch]): int =
  ## Count words that ran, each as often as shortest stretch around it says.
  ##   Stretch of same bounds as one before it stands inside that one, as engine lists them.
  ##   Each stretch adds what it ran more than one around it, over all words in it.
  let sorted = stretches.sortedByIt((it.start, -it.finish))  # Stable, so order of engine stays.
  var around: seq[Stretch]
  for stretch in sorted:
    while around.len > 0 and around[^1].finish <= stretch.start: discard around.pop
    let runs_around = if around.len > 0: around[^1].runs else: 0
    result += (stretch.runs - runs_around) *
        (places.lowerBound(stretch.finish) - places.lowerBound(stretch.start))
    around.add stretch
