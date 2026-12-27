## Test count of words of script, over texts and stretches written by hand and drawn at random.

{.experimental: "strictFuncs".}

import std/[random, sequtils, strutils, unittest]

import ../../src/tallier/words


const  #  Fix scripts that are drawn at random.
  SEED = 1951  ## Fix random stretches, so each run draws same ones.
  COUNT_SCRIPTS = 400  ## Count scripts drawn at random.
  LENGTH_SCRIPT = 60  ## Bound signs of each of them.
  SIGNS = ["a", "b1", "_", "$", " ", " ", ".", "(", ")", "\n", "é", "𝐦", "7"]
    ## List signs of such script: parts of words, breaks, and signs of one and two units.


func unitsWords(script: string): seq[bool] =
  ## Say of each unit of UTF-16 whether word starts there, by plain walk over signs.
  var is_inside = false
  for index in 0..<script.len:
    let code = ord(script[index])
    if (code and 0xC0) == 0x80: continue
    let is_wordy = script[index] in IdentChars + {'$'} or code >= 0x80
    result.add is_wordy and not is_inside
    if code >= 0xF0: result.add false
    is_inside = is_wordy


proc drawStretches(random: var Rand; start, finish, depth: int): seq[Stretch] =
  ## Draw stretch, then shorter ones inside it, in order in which engine lists them.
  result.add (start, finish, random.rand(5))
  var at = start
  while depth > 0 and at < finish:
    let
      opened = random.rand(at..finish)
      closed = random.rand(opened..finish)
    if opened < closed: result.add random.drawStretches(opened, closed, depth - 1)
    at = if opened < closed: closed else: closed + 1  # Next one can stand right beside it.



suite "Internal: Words":
  test "word is name or number of any length, and signs around it are none":
    check "sum_1 += items[index]*2;".placesWords == @[0, 9, 15, 22]
    check "$a.b$1(c)".placesWords == @[0, 3, 7]
    check "".placesWords.len == 0 and " + () ".placesWords.len == 0


  test "place counts units of UTF-16, as engine does":
    check "é a 𝐦 b".placesWords == @[0, 2, 4, 7]


  test "string and comment hold no word, and code after them does":
    for (script, words) in [
      ("""f("a b", 'c d') + g""", @[0, 18]),
      ("""f("a \" b") + g""", @[0, 14]),
      ("a // b c\nd", @[0, 9]),
      ("a /* b\n c */ d", @[0, 13]),
      ("a /* b", @[0]),
      ("a / b / c", @[0, 4, 8]),
      ("a \"b\nc", @[0, 3, 5]),  # mark with no partner on its line opens nothing
      ("a \"b\\", @[0, 3]),
      ("a \"b\nc\" d", @[0, 3, 5, 8]),  # nor does one whose partner stands on next line
    ]:
      checkpoint script
      check script.placesWords == words


  test "each word counts as often as shortest stretch around it ran":
    # Function runs once, its loop five times, and branch in loop twice.
    let places = "f a b c d".placesWords
    check places.countWords(@[(0, 9, 1)]) == 5
    check places.countWords(@[(0, 9, 1), (2, 7, 5), (4, 5, 2)]) == 1 + 5 + 2 + 5 + 1
    check places.countWords(@[(0, 9, 1), (2, 7, 0)]) == 2
    check places.countWords(@[]) == 0
    # Two functions, second one never called, then stretch of same bounds as one around it.
    check places.countWords(@[(0, 3, 4), (4, 7, 0), (8, 9, 3)]) == 2 * 4 + 3
    check places.countWords(@[(0, 9, 1), (0, 9, 3)]) == 15


  test "count over nested stretches agrees with one sign by sign, whatever their shape":
    var
      random = initRand(SEED)
      count_moved = 0
    for _ in 0..<COUNT_SCRIPTS:
      let
        script = newSeqWith(random.rand(LENGTH_SCRIPT), random.sample(SIGNS)).join
        units = script.unitsWords
        stretches = random.drawStretches(0, units.len, 3)
      var runs = newSeq[int](units.len)
      for (start, finish, count) in stretches:
        for at in start..<finish: runs[at] = count
      var expected = 0
      for at, is_word in units:
        if is_word: expected += runs[at]
      check script.placesWords.countWords(stretches) == expected
      if expected > 0: inc count_moved
    check count_moved > COUNT_SCRIPTS div 2
