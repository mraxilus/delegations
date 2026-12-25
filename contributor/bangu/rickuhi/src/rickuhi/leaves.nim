## Give tree of speech words that speaker likely said, and keep each syllable as it was heard.
##
##   |-----------|----------------------------------------------------------------------------|
##   | Code      | Meaning                                                                    |
##   |-----------|----------------------------------------------------------------------------|
##   | `guesses` | likeliest words of speech, from its syllables                              |
##   | `mend`    | reading of that text, with each syllable under word that explains it       |
##   |-----------|----------------------------------------------------------------------------|
##
##   `tsicrepu` writes syllables of speech as leaves, and `toLeaves` of parser reads them.
##     Each leaf holds letters, time, chance of stress, and reasons why sound is unclear.
##   Tree of guessed words keeps each leaf as it is, so letters of leaf can differ from its word.
##     So reader sees what was heard beside what was likely said, and no time is made up.
##   Leaf holds bytes of whole word that explains it, since no part of word is known to be its own.
##     Cost: page can light up word while speech plays, but no syllable of it.
##   Word whose sounds were all lost holds no leaf, and tree does not show that.

{.experimental: "strictFuncs".}

import ricysoho

import ./speech


func guesses*(
    habits: Habits, leaves: openArray[LeafSpeech], is_live = false
): seq[Guess] =
  ## Give likeliest row of words for syllables of speech, which goes on where it is live.
  ##   Bytes of each guess count in text that `addLeaves` of parser writes of same leaves.
  ##   Stress and reasons decide nothing; `PROVENANCE.md` gives what each would change.
  var heard = ""
  discard heard.addLeaves(leaves)
  habits.guesses(heard, is_live)


func share(guess: Guess, leaf: LeafSpeech): int =
  ## Count bytes of leaf that guess explains.
  max(0, min(guess.span.b + 1, leaf.finish) - max(guess.span.a, leaf.start))


func mend*(leaves: openArray[LeafSpeech], guesses: openArray[Guess]): ReadingMarked =
  ## Read guessed words in place of syllables, and hang each syllable under word that explains it.
  ##   Syllable that words share goes to one that explains most of it, and to first of equals.
  ##   Pause, and syllable that no word explains, goes to word before it, or else to first word.
  ##   Quotation of `zoi` or `la'o` is one occurrence, so it holds syllables of each word in it.
  ##   Speech without word gives tree without leaf, since no word is there to hold one.
  ##   Take `guesses` of same leaves, since bytes of guess count in their text.
  result = guesses.toText.readTextMarked
  if guesses.len == 0: return
  var
    heard = ""
    at = 0  # Word that holds last leaf.
    start = 0  # Byte where word starts in text of guesses.
  for leaf in heard.addLeaves(leaves):
    var best = at
    for next in at + 1 .. guesses.high:
      if guesses[next].span.a >= leaf.finish: break
      if guesses[next].share(leaf) > guesses[best].share(leaf): best = next
    while at < best:
      start += guesses[at].word.len + 1
      inc at
    var placed = leaf
    (placed.start, placed.finish) = (start, start + guesses[at].word.len)
    result.leaves.add placed
