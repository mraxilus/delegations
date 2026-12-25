## Count which pairs of sounds come out right in reading of text.
##   Pair is two sounds that stand beside each other inside one word (`passage.nim`).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[sequtils, tables]

import ../../app/teaching/texts
import ./scorer


type PairScore* = object
  ## Define how often pair was said, and how often each sound of it was right.
  right*, said*: int


func placesPair*(word: string): seq[Slice[int]] =
  ## Give where each pair of neighbours stands in word, `'` with both vowels around it.
  for i in 0..<word.high:
    if word[i] != '\'': result.add i..(if word[i+1] == '\'': i + 2 else: i + 1)


func scorePairs*(heard, said: string): OrderedTable[string, PairScore] =
  ## Count for each pair of text said how often each of its sounds was written right.
  let outcomes = heard.outcomes(said)
  var first = 0  # First letter of word, among letters of whole text.
  for word in said.words:
    for place in word.placesPair:
      let is_right = outcomes[first+place.a..first+place.b].allIt(it == Right)
      result.mgetOrPut(word[place], PairScore()).said += 1
      result[word[place]].right += ord(is_right)
    first += word.len
