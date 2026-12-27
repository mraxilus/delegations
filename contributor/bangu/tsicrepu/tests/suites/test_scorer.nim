## Hold that count of sounds heard adds up, and finds each way that two texts can differ.
##   Slow reference tries every way on every short text, and spells each cost again.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[random, unittest]

import ./scorer


const  #  Fix random texts.
  SAMPLES = 2_000  ## Count random pairs of texts.
  LENGTH_MAX = 12  ## Bound letters of each.
  LENGTH_SHORT = 4  ## Bound letters that reference reads, since fifth takes 30 times as long.
  LETTERS_SOME = "aeiklmn'?"  ## List letters that random texts take, few so that many agree.


func textsShort(letters: string): seq[string] =
  ## List every text of these letters, from empty one to longest that reference reads.
  result = @[""]
  var first = 0  # Texts of one length start here, and each letter makes them longer by one.
  for _ in 1..LENGTH_SHORT:
    let last = result.high
    for i in first..last:
      for letter in letters: result.add result[i] & letter
    first = last + 1


func cheapest(heard, said: string): tuple[cost: int, score: Score] =
  ## Lay letters beside each other at least cost, by trying every way from last ones back.
  ##   Reference for `score`: it spells costs again, so change of one there shows here.
  if heard.len == 0 and said.len == 0: return
  result.cost = int.high

  template consider(outcome: Outcome; cost_step: int; heard_rest, said_rest: string) =
    ## Take this last step where whole way costs less than each one before it.
    let rest = cheapest(heard_rest, said_rest)
    if rest.cost + cost_step < result.cost:
      result = (rest.cost + cost_step, rest.score)
      inc result.score[outcome]

  # Try pair first, then letter too many, then missing one, so first of equal ways stays.
  let is_mark = heard.len > 0 and heard[^1] == '?'
  if heard.len > 0 and said.len > 0:
    if is_mark: consider(Marked, 3, heard[0..^2], said[0..^2])
    elif heard[^1] == said[^1]: consider(Right, 0, heard[0..^2], said[0..^2])
    else: consider(Wrong, 10, heard[0..^2], said[0..^2])
  if heard.len > 0:
    if is_mark: consider(MarkedExtra, 6, heard[0..^2], said)
    else: consider(Extra, 10, heard[0..^2], said)
  if said.len > 0: consider(Missing, 10, heard, said[0..^2])



suite "Internal: Scorer":
  setup:
    var state = initRand(0)

    proc textRandom(as_heard: bool): string =
      ## Give random letters, and marks among them where recogniser could have written it.
      for _ in 1..state.rand(LENGTH_MAX):
        result.add LETTERS_SOME[state.rand(LETTERS_SOME.high-ord(not as_heard))]


  test "Guess counts as mark for each sound that it names, and right one is counted apart":
    for (heard, plain, said, count) in [
      ("co¿i?", "co?", "coi", 1),
      ("co¿u?", "co?", "coi", 0),
      ("¿dj?im", "??im", "jim", 1),
      ("¿i?¿a?", "??", "ia", 2),
      ("¿ai?", "?", "ai", 1),
      ("¿ai?", "?", "i", 0),
      ("¿ai?n", "?n", "ain", 1),
      ("co?", "co?", "coi", 0),
    ]:
      checkpoint heard
      check heard.letters == plain
      check score(heard, said) == score(plain, said)
      check guessed(heard, said) == count


  test "Each way that two texts differ is counted as itself":
    for (heard, said, expected) in [
      ("coi", "coi", [Right: 3, 0, 0, 0, 0, 0]),
      ("co?", "coi", [Right: 2, 1, 0, 0, 0, 0]),
      ("cou", "coi", [Right: 2, 0, 1, 0, 0, 0]),
      ("co", "coi", [Right: 2, 0, 0, 1, 0, 0]),
      ("coin", "coi", [Right: 3, 0, 0, 0, 1, 0]),
      ("coi?", "coi", [Right: 3, 0, 0, 0, 0, 1]),
      ("??im", "jim", [Right: 2, 1, 0, 0, 0, 1]),
      ("", "coi", [Right: 0, 0, 0, 3, 0, 0]),
      ("coi", "", [Right: 0, 0, 0, 0, 3, 0]),
    ]:
      checkpoint "`" & heard & "` for `" & said & "`"
      check score(heard, said) == expected


  test "Cheapest way is counted, and pair goes first among equal ones":
    check score("ab", "bc") == [Right: 0, 0, 2, 0, 0, 0]  # Right one would cost 20 too.
    check score("a?", "ba") == [Right: 0, 1, 1, 0, 0, 0]  # Right one would cost 16, and not 13.
    for heard in textsShort("ab?"):
      for said in textsShort("ab"):
        checkpoint "`" & heard & "` for `" & said & "`"
        check score(heard, said) == cheapest(heard, said).score


  test "Case, pauses and edges of syllables count for nothing":
    check score("MI,na,??im,pei.", "mi na jimpe") == score("mina??impei", "minajimpe")
    check score("co'o.", ".co'o").said == 4


  test "Text heard as said is right whole":
    for _ in 1..SAMPLES:
      let
        said = textRandom(as_heard = false)
        score = score(said, said)
      check score[Right] == said.len
      check score.said == said.len and score.written == said.len


  test "Each letter said and each one written is counted once":
    for _ in 1..SAMPLES:
      let
        (heard, said) = (textRandom(as_heard = true), textRandom(as_heard = false))
        score = score(heard, said)
      check score.said == said.len
      check score.written + score[Marked] + score[MarkedExtra] == heard.len


  test "Outcome of each letter said stands in order of text":
    check outcomes("c?u", "coi") == [Right, Marked, Wrong]
    check outcomes("ci", "coi") == [Right, Missing, Right]
    check outcomes("x?coi?", "coi") == [Right, Right, Right]
    check outcomes("cxoin", "coi") == [Right, Right, Right]  # Letter too many shifts none.


  test "Counts of two speeches add up":
    var sum = score("co?", "coi")
    sum += score("coin", "coi")
    check sum == [Right: 5, 1, 0, 0, 1, 0]


  test "Capital counts on vowel of long word alone, by whether rule of 3.9 stresses it":
    for (heard, said, stressed, others) in [
      ("MI,KLA,ma", "mi klama", [1, 1], [0, 1]),  # `mi` is short, so any stress is right.
      ("mi,kla,MA", "mi klama", [0, 1], [1, 1]),
      ("CI,cy,RAC,tu", "cicyractu", [1, 1], [1, 2]),  # Syllable that holds `y` counts for nothing.
      ("XA,¿GRAI?", "xagrai", [1, 1], [1, 1]),  # Capital of guess counts, and diphthong is one.
      ("LOJ,ban.", "lojban", [0, 0], [0, 0]),  # Name takes stress anywhere.
      ("kl,ma", "klama", [0, 1], [0, 1]),  # Vowel that is missing stays without.
    ]:
      checkpoint heard
      let stresses = stresses(heard, said)
      check [stresses.written[true], stresses.said[true]] == stressed
      check [stresses.written[false], stresses.said[false]] == others


  test "Counts of stress of two speeches add up":
    var sum = stresses("KLA,ma", "klama")
    sum += stresses("kla,MA", "klama")
    check sum.said == [2, 2] and sum.written == [1, 1]
