## Hold passage that speaker reads aloud, so that one reading tests each pair of sounds.
##   Pair is two sounds that stand beside each other inside one word, since each one changes other.
##     Letter stands for sound here, so `bai` holds pairs `ba` and `ai`.
##     `'` stands only between two vowels (3.5), so it makes one pair with both of them.
##   Passage holds each pair that lojban permits, i.e. 423 (`suites/test_passage.nim`).
##   Its text is tale that lojban projects of `bangu` share, i.e. `TEXT_TALE` of `ricysoho/samples`.
##     So change of tale there reaches here with pin of package.
##       Suite then fails where pair is lost, and build fails until each meaning is read again.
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

  Part = object  ## Define lines of tale that speaker reads at once, with what they mean together.
    count: int  ## Count its lines.
    opening: string  ## Hold its first words, so that reader and build find its place in tale.
    meaning: string


const
  TITLE = Sentence(
    text: "ni'o ni'o ni'o lo cicyractu jo'u lo cakyrespa",
    meaning: "The hare and the tortoise.",
  )
    ## Name story, as speaker reads it before tale.
    ##   Package names tale `cicyractu .e cakyrespa`, which is label and no text that is said.
  LINES = TEXT_TALE.splitLines.mapIt(it.strip).filterIt(it.len > 0)  ## List lines of shared tale.
  PARTS: array[28, Part] = [
    Part(
      count: 1,
      opening: "ni'o ju'i lojbo verba",
      meaning:
        "Listen, O Lojban children: the next is a children's story of how a hare (R) and a " &
        "tortoise (K) ran a race.",
    ),
    Part(
      count: 3,
      opening: ".i ry. noi xabju",
      meaning:
        "R, who lived in a cave with its family, was proud, and said: \"Ha! I am the best runner " &
        "in every country of the world. Nobody denies it. Poor K, you funny, clumsy, slow " &
        "walker, it is not possible that you win!\"",
    ),
    Part(
      count: 3,
      opening: ".i ky. cisma gi'e",
      meaning:
        "K smiled and answered: \"Yes, I am slow. But I believe that I am indeed steady and " &
        "able, that I learn, and that I get better. Patience, and courage: I challenge you.\"",
    ),
    Part(
      count: 1,
      opening: "ni'o lo lorxu goi",
      meaning:
        "A fox (L), a camel, a hen, a bee, a butterfly, a deer (M) and a pink European horse (X) " &
        "stood on the long bridge over the blue river.",
    ),
    Part(
      count: 1,
      opening: ".i lo melbi pavyseljirna",
      meaning: "A beautiful unicorn was the judge, and organised a delicious meal.",
    ),
    Part(
      count: 1,
      opening: ".i le dargu cu",
      meaning:
        "The road went through the hot desert and the wet plain, was near the shallow sea, and " &
        "ended at the big oak far off, on the sloping mountain.",
    ),
    Part(
      count: 2,
      opening: "ni'o ca lo lenku",
      meaning: "On a cold morning L shouted: \"Come on, be ready!\" The contest began.",
    ),
    Part(
      count: 2,
      opening: ".i ry. suksa plipe",
      meaning: "R suddenly leapt, and ran off. K crawled along the hedge.",
    ),
    Part(
      count: 1,
      opening: "ni'o ba zi ku",
      meaning: "Soon R saw a strange windmill with wide wings.",
    ),
    Part(
      count: 1,
      opening: ".i lo nabzba goi",
      meaning: "A baker (N), who wore a cap, was grinding oats and barley.",
    ),
    Part(
      count: 2,
      opening: ".i lo slabu kafpatxu",
      meaning: "The coffee of an old coffee pot was boiling. The smell tempted R.",
    ),
    Part(
      count: 1,
      opening: ".i ny. cusku lu",
      meaning:
        "N said \"Welcome!\" and sold much bread, yellow cream, eggs, liver, soya beans, tomato " &
        "salad, a melon, rose jelly, fresh juice and something sweet, at a chrome table beside " &
        "the door.",
    ),
    Part(
      count: 1,
      opening: ".i ry. citka ro",
      meaning: "R ate all the food, drank bitter beer and well water, and had a pain in the belly.",
    ),
    Part(
      count: 1,
      opening: "ni'o ry. noi lazni",
      meaning:
        "R, who was lazy, became tired and giddy, put on pyjamas, and snored on a dry mattress, " &
        "good for sleep, in a farmer's tent.",
    ),
    Part(
      count: 2,
      opening: ".i ca lo donri",
      meaning:
        "During the day R dreamed of a scary event. A hairy ghost, who wore a black silk sheet, " &
        "chased R, caught R, changed R into a sofa, and kicked it.",
    ),
    Part(
      count: 1,
      opening: ".i ca'o bo ky.",
      meaning:
        "Meanwhile K travelled attentively over the rough rock surface of the harder road, and " &
        "did not wait, in rain or cloud.",
    ),
    Part(
      count: 1,
      opening: ".i lo citno pipybanfi",
      meaning: "A young frog, who was swimming, gave K a boat and an oar.",
    ),
    Part(
      count: 2,
      opening: ".i ca lo ctebixtei",
      meaning: "At twilight K moved across the sea. The boat was what K travelled in.",
    ),
    Part(
      count: 1,
      opening: "ni'o ca lo mijycte",
      meaning: "In the powerful thunder of midnight the farmer woke R.",
    ),
    Part(
      count: 4,
      opening: ".i ry. kafke gi'e",
      meaning: "R coughed, and cursed: \"H... Oh, damn! Help, it is late. I must be quick.\"",
    ),
    Part(
      count: 1,
      opening: ".i ry. terpa gi'e",
      meaning:
        "R was afraid, came running, fell into disgusting mud, and was badly hurt at a knee and " &
        "a toe.",
    ),
    Part(
      count: 1,
      opening: ".i ku'i ky. noi",
      meaning:
        "But K, who was strong, was across the finish line, and shouted: \"Done! Hooray, I " &
        "win!\"",
    ),
    Part(
      count: 1,
      opening: "ni'o le zvati girzu",
      meaning: "The group that was there danced.",
    ),
    Part(
      count: 2,
      opening: ".i my. cupra lo",
      meaning: "M made harmonious, beautiful music with a magic flute. X carried K.",
    ),
    Part(
      count: 2,
      opening: ".i ry. ckeji gi'e",
      meaning: "R was ashamed, and said: \"With respect, you are right. Ah, I understand!\"",
    ),
    Part(
      count: 1,
      opening: ".i ky. fraxu gi'e",
      meaning: "K forgave R, and said: \"Dear one, please let us be friends.\"",
    ),
    Part(
      count: 1,
      opening: ".i ry. spuda fi",
      meaning: "R answered: \"Oh! A logical idea.\"",
    ),
    Part(
      count: 1,
      opening: "ni'o le prosa cu",
      meaning:
        "This prose teaches the community of Lojban that the steady is better than the quick.",
    ),
  ]
    ## List parts of tale in its order.
    ##   Speech that `lu` opens stays whole, so that speaker reads it as one.
  DIGEST_TALE = 0xb45e6eada7a17f03'u64
    ## Hold digest of tale whose meanings stand above, so that no word of it changes unseen.


func digest(text: string): uint64 {.compileTime.} =
  ## Digest text through FNV-1a, which any change of one letter changes.
  result = 0xcbf29ce484222325'u64
  for letter in text: result = (result xor uint64(ord(letter))) * 0x100000001b3'u64

func constructPassage(): seq[Sentence] {.compileTime.} =
  ## Join lines of tale into sentences that speaker reads, after title.
  result.add TITLE
  var first = 0
  for part in PARTS:
    let text = LINES[first ..< min(first + part.count, LINES.len)].join(" ")
    doAssert text.startsWith(part.opening),
      &"Part should open as its line of tale does; got `{part.opening}` for `{text}`."
    result.add Sentence(text: text, meaning: part.meaning)
    first += part.count
  doAssert first == LINES.len,
    &"Parts should cover each line of tale; got `{first}` lines of `{LINES.len}`."


static:
  doAssert TEXT_TALE.digest == DIGEST_TALE,
    "Tale changed, so read each meaning in `PARTS` again, then change `DIGEST_TALE`; got `0x" &
    TEXT_TALE.digest.toHex.toLowerAscii & "`."


const PASSAGE* = constructPassage()
  ## List title, then sentences, in order that speaker reads them.
  ##   `ni'o` opens each paragraph, and three of them open title (19.3).
  ##     Text is written, so single one cancels no letter that `goi` gave; in talk it would.


func text*(sentences: openArray[Sentence]): string = sentences.mapIt(it.text).join(" ")
  ## Join sentences as one text.

func spellPlace*(at: int): string = (if at == 0: "title" else: &"sentence {at}")
  ## Name place in passage as speaker counts, i.e. title, then sentence 1.

func spellSpan*(span: Slice[int]): string =
  ## Name places from first to last, as speaker counts them.
  let first = max(span.a, 1)
  if span.b < first: return span.a.spellPlace
  let sentences =
    if first == 1 and span.b == PASSAGE.high: &"all {span.b} sentences"
    elif first == span.b: first.spellPlace
    else: &"sentences {first} to {span.b}"
  if span.a == 0: &"title and {sentences}" else: sentences


func toPage*(sentences: openArray[Sentence]): string =
  ## Write each sentence under its place, with what it means, so that speaker can read it aloud.
  for at, sentence in sentences:
    if at > 0: result.add "\n"
    result.add &"{at.spellPlace}\n  {sentence.text}\n  {sentence.meaning}\n"
