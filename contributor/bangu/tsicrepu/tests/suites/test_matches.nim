## Hold which known line stands nearest to speech, against plain count of changes.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[math, options, sequtils, strutils, unittest]

import ../../src/tsicrepu
import ./speaker


const  #  Fix lines, and how many small words stand against each other.
  LINES = ["ko sisti", "ko vimcu", "ko jarco lo lidne", "ko jarco lo se lidne", "go'i", "na go'i"]
  LETTERS = "ae'"  ## List letters of small words.
  LETTERS_MOST = 4  ## Bound letters of each small word.
  COUNT_WORDS = (3^(LETTERS_MOST+1) - 3) div 2  ## Count words of 1 to 4 letters, out of three.


func toLeaf(letters: string): Leaf = Leaf(kind: KindLeaf.Syllable, letters: letters)
  ## Make leaf that holds letters as they stand.


func countChanged(letters, line: string): float =
  ## Give letters that part speech from line, as module counts them.
  [letters.toLeaf].findMatch([line]).get.share * float(line.len)


func countReference(heard, line: string): int =
  ## Count letters to change, drop or add by trying each way, as definition says.
  if heard.len == 0: return line.len
  if line.len == 0: return heard.len
  if heard[0] == line[0]: return countReference(heard[1..^1], line[1..^1])
  1 + min([
    countReference(heard[1..^1], line[1..^1]),
    countReference(heard[1..^1], line),
    countReference(heard, line[1..^1]),
  ])


func enumerateWords(): seq[string] =
  ## List each word of `LETTERS`, from one letter to `LETTERS_MOST`.
  var words = @[""]
  for _ in 1..LETTERS_MOST:
    words = words.mapIt(block:
      let word = it
      LETTERS.mapIt(word & it)
    ).concat
    result.add words



suite "Internal: Matches":
  test "line that is said clear stands at no distance, whatever its stress and its pauses":
    for at, line in LINES:
      for said in [line, line.replace(" ", "."), line.toUpperAscii, line & "."]:
        let match = said.toHeards.toLeaves.findMatch(LINES).get
        check match.at == at and match.share == 0 and match.lead > 0


  test "clear letters stand as far as fewest changes, over each pair of small words":
    let words = enumerateWords()
    check words.len == COUNT_WORDS
    for heard in words:
      for line in words:
        check almostEqual(countChanged(heard, line), float(countReference(heard, line)))


  test "letter that is not clear counts half, with guess or without one":
    check countChanged("kosisti", "kosisti") == 0
    check almostEqual(countChanged("ko¿z?isti", "kosisti"), 0.5)
    check almostEqual(countChanged("ko?isti", "kosisti"), 0.5)
    check countChanged("ko¿s?isti", "kosisti") == 0  # Right guess costs nothing.
    check almostEqual(countChanged("kosisti¿n?", "kosisti"), 0.5)
    check almostEqual(countChanged("ko¿z?izti", "kosisti"), 1.5)  # Letter after mark is clear.


  test "nearest line wins, and lead tells how alone it stands":
    let match = ["nago'i".toLeaf].findMatch(LINES).get
    check match.at == 5 and match.share == 0 and match.lead == 2  # Of `go'i`.
    let even = ["a".toLeaf].findMatch(["e", "'"]).get
    check even.at == 0 and even.lead == 0  # First of two that stand alike.
    check ["a".toLeaf].findMatch(["a"]).get.lead == Inf  # No other line stands there.


  test "speech that holds no letter matches no line":
    check [Leaf(kind: KindLeaf.Pause, letters: ".")].findMatch(LINES).isNone
    check newSeq[Leaf]().findMatch(LINES).isNone
    check ["ko".toLeaf].findMatch([]).isNone
