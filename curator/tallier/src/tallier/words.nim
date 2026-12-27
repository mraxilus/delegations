## Count words of script that ran, from stretches of it that engine counted.
##   Word is name or number, as `length_1` or `16`; signs, strings and comments hold none.
##     So each statement more, and each turn more of loop, adds words, where no call shows it.
##     Name that got longer adds none, since word counts one whatever its length.
##   Rejected: count of lines, since script that was made small stands on one line whole.
##   Rejected: sum of counts of stretches, which engine joins where neighbours ran alike.
##     Branch that ran less often would then add stretch, and read as more work.
##   Cost: work inside engine shows as one word, as `slice` of long list and `JSON.parse`.
##   Cost: string or comment is told by its marks alone, and pattern can hold such mark.
##     Words after it on its line then count as others do, or not at all, but alike in each run.
##   Places count units of UTF-16, as engine counts them.

{.experimental: "strictFuncs".}

import std/[algorithm, strutils]


type  #  Define what engine tells of script.
  Stretch* = tuple[start, finish, runs: int]
    ## Define stretch of script that ran so often, but for each shorter one inside it.



#[ Places ]#

func isWordy(sign: char): bool = sign in {'a'..'z', 'A'..'Z', '0'..'9', '_', '$', '\x80'..'\xFF'}
  ## Tell whether sign is part of word, as each sign past ASCII is.


func skipQuoted(script: string, at: int): int =
  ## Find end of string that opens there; mark with no partner on its line closes at once.
  var place = at + 1
  while place < script.len and script[place] != '\n':
    if script[place] == script[at]: return place + 1
    place += (if script[place] == '\\': 2 else: 1)
  at + 1


func skipComment(script: string, at: int): int =
  ## Find end of comment that opens there; place itself where none does.
  if script.continuesWith("//", at):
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
    is_inside = false

  template passTo(finish: int) =
    ## Go on to that byte, and count units on way.
    let bound = finish  # Template would else work it out again at each byte.
    while at < bound:
      if (ord(script[at]) and 0xC0) != 0x80: units += (if ord(script[at]) >= 0xF0: 2 else: 1)
      inc at

  while at < script.len:
    let sign = script[at]
    if sign.isWordy:
      if not is_inside: result.add units
      is_inside = true
      passTo(at + 1)
      continue
    is_inside = false
    let finish =
      if sign in {'"', '\''}: script.skipQuoted(at)
      elif sign == '/': script.skipComment(at)
      else: at
    passTo(max(finish, at + 1))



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
