## Hold that count of sounds heard adds up, and finds each way that two texts can differ.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[random, unittest]

import ./scorer


const  #  Fix random texts.
  SAMPLES = 2_000  ## Count random pairs of texts.
  LENGTH_MAX = 12  ## Bound letters of each.
  LETTERS_SOME = "aeiklmn'?"  ## List letters that random texts take, few so that many agree.



suite "Internal: Scorer":
  setup:
    var state = initRand(0)

    proc textRandom(as_heard: bool): string =
      ## Give random letters, and marks among them where recogniser could have written it.
      for _ in 1..state.rand(LENGTH_MAX):
        result.add LETTERS_SOME[state.rand(LETTERS_SOME.high-ord(not as_heard))]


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


  test "Counts of two speeches add up":
    var sum = score("co?", "coi")
    sum += score("coin", "coi")
    check sum == [Right: 5, 1, 0, 0, 1, 0]
