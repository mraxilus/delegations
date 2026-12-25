## Hold passage that speaker reads aloud, so that one reading tests each pair of sounds.
##   Pair is two sounds that stand beside each other inside one word, since each one changes other.
##     Letter stands for sound here, so `bai` holds pairs `ba` and `ai`.
##     `'` stands only between two vowels (3.5), so it makes one pair with both of them.
##   Passage holds each pair that lojban permits, i.e. 423 (`suites/test_passage.nim`).
##   Its text is tale that lojban projects of `bangu` share, i.e. `TEXT_TALE` of `ricysoho/samples`.
##     So change of tale there reaches here with pin of package, and suite fails where pair is lost.
##     Cost: other projects need other things of tale, so its words are not free to change here.
##   It is story, since speaker reads story as people talk, and reads list as list.
##     Hare and tortoise come from fable of Aesop, which no licence binds.
##     Cost: it takes 582 words, where 124 bare words can hold same pairs but `dl`.
##   Letters name most characters again, as `ry.` for `cicyractu`, since each holds pair with `y`.
##     `.y'y.` is name of `'` itself, and is cough here.
##   What it leaves out, so speech that it scores well can still fail there:
##     Run of three consonants or more, of which it holds few.
##     Pairs that only names hold: `iy`, `uy`, and `'` between `y` and other vowel (3.4, 3.5).
##     Pair across two words, since speaker may pause there or not (4.9).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[sequtils, strformat, strutils]

import ricysoho/samples


type  #  Define what speaker reads.
  Sentence* = object  ## Define one sentence with what it means.
    text*, meaning*: string


const
  TITLE = Sentence(
    text: "ni'o ni'o ni'o lo cicyractu jo'u lo cakyrespa",
    meaning: "The hare and the tortoise.",
  )
    ## Name story, as speaker reads it before tale, which holds no title of its own.
  LINES = TEXT_TALE.splitLines.mapIt(it.strip).filterIt(it.len > 0)  ## List lines of shared tale.
  MEANINGS = [
    (
      1,
      "Listen, O Lojban children: the next is a children's story of how a hare (R) and a " &
      "tortoise (K) ran a race.",
    ),
    (
      3,
      "R, who lived in a cave with its family, was proud, and said: \"Ha! I am the best " &
      "runner in every country of the world. Nobody denies it. Poor K, you funny, clumsy, " &
      "slow walker, it is not possible that you win!\"",
    ),
    (
      3,
      "K smiled and answered: \"Yes, I am slow. But I believe that I am indeed steady and " &
      "able, that I learn, and that I get better. Patience, and courage: I challenge you.\"",
    ),
    (
      1,
      "A fox (L), a camel, a hen, a bee, a butterfly, a deer (M) and a pink European horse " &
      "(X) stood on the long bridge over the blue river.",
    ),
    (1, "A beautiful unicorn was the judge, and organised a delicious meal."),
    (
      1,
      "The road went through the hot desert and the wet plain, was near the shallow sea, and " &
      "ended at the big oak far off, on the sloping mountain.",
    ),
    (2, "On a cold morning L shouted: \"Come on, be ready!\" The contest began."),
    (2, "R suddenly leapt, and ran off. K crawled along the hedge."),
    (1, "Soon R saw a strange windmill with wide wings."),
    (1, "A baker (N), who wore a cap, was grinding oats and barley."),
    (2, "The coffee of an old coffee pot was boiling. The smell tempted R."),
    (
      1,
      "N said \"Welcome!\" and sold much bread, yellow cream, eggs, liver, soya beans, tomato " &
      "salad, a melon, rose jelly, fresh juice and something sweet, at a chrome table beside " &
      "the door.",
    ),
    (1, "R ate all the food, drank bitter beer and well water, and had a pain in the belly."),
    (
      1,
      "R, who was lazy, became tired and giddy, put on pyjamas, and snored on a dry mattress, " &
      "good for sleep, in a farmer's tent.",
    ),
    (
      2,
      "During the day R dreamed of a scary event. A hairy ghost, who wore a black silk sheet, " &
      "chased R, caught R, changed R into a sofa, and kicked it.",
    ),
    (
      1,
      "Meanwhile K travelled attentively over the rough rock surface of the harder road, and " &
      "did not wait, in rain or cloud.",
    ),
    (1, "A young frog, who was swimming, gave K a boat and an oar."),
    (2, "At twilight K moved across the sea. The boat was what K travelled in."),
    (1, "In the powerful thunder of midnight the farmer woke R."),
    (4, "R coughed, and cursed: \"H... Oh, damn! Help, it is late. I must be quick.\""),
    (
      1,
      "R was afraid, came running, fell into disgusting mud, and was badly hurt at a knee and " &
      "a toe.",
    ),
    (1, "But K, who was strong, was across the finish line, and shouted: \"Done! Hooray, I win!\""),
    (1, "The group that was there danced."),
    (2, "M made harmonious, beautiful music with a magic flute. X carried K."),
    (2, "R was ashamed, and said: \"With respect, you are right. Ah, I understand!\""),
    (1, "K forgave R, and said: \"Dear one, please let us be friends.\""),
    (1, "R answered: \"Oh! A logical idea.\""),
    (1, "This prose teaches the community of Lojban that the steady is better than the quick."),
  ]
    ## List what speaker reads at once: count of lines of tale, and what they mean together.
    ##   Speech that `lu` opens stays whole, so that speaker reads it as one.

static:
  let lines_read = MEANINGS.foldl(a + b[0], 0)
  doAssert lines_read == LINES.len,
    &"Meanings should cover each line of tale; got `{lines_read}` lines of `{LINES.len}`."


func constructPassage(): seq[Sentence] {.compileTime.} =
  ## Join lines of tale into sentences that speaker reads, after title.
  result.add TITLE
  var first = 0
  for (count, meaning) in MEANINGS:
    result.add Sentence(text: LINES[first ..< first+count].join(" "), meaning: meaning)
    first += count


const PASSAGE* = constructPassage()
  ## List title, then sentences, in order that speaker reads them.
  ##   `ni'o` opens each paragraph, and three of them open title (19.3).
  ##     Text is written, so single one cancels no letter that `goi` gave; in talk it would.


func text*(sentences: openArray[Sentence]): string = sentences.mapIt(it.text).join(" ")
  ## Join sentences as one text.
