## Hold answer of each call to one digest, which native code and JavaScript both have to give.
##   Other suites hold that answers are right, natively, over thousands of texts.
##     This one holds that page gets same answers, since JavaScript is 10 to 30 times slower.
##   Texts are shared ones and few of its own, which together reach each public call.
##   Cost: change that means to change answers changes digest too, and its writer puts it here.
##     Digest names call and not text, so suite of that call shows what changed.
##   Cost: text that no list here holds can still part both backends.
##   Page copies object deep where native code hands over pointer, so this suite counts that too.

{.experimental: "strictFuncs".}

import std/[json, options, sequtils, strutils, unittest]

import ricysoho
import ricysoho/samples

import ../../src/rickuhi
import ./digests


type Part {.pure.} = enum  ## Define calls whose answers share one digest.
  Pronouns, Uses, Repairs, Slips, Speech


const  #  Fix digests, and texts beside shared ones.
  DIGESTS: array[Part, uint64] = [
    3625920150798692480'u64, 7197153685911876638'u64, 550408718740541176'u64,
    17240120002762314270'u64, 10711337419173854582'u64,
  ]
    ## Give FNV-1a of answers of each part, from native run.
  TEXTS_PRONOUN = [
    "la .alis. djica lo nu la .djan. lumci vo'a", "la .alis. djica lo nu vo'a klama",
    "la .alis. noi lo vo'a mamta cu melbi cu prami vo'e soi vo'a", "mi djica lo nu ke'a klama",
    "lo gerku poi mi viska lo mlatu poi ke'a nelci ke'a xi re ku'o cu blabi",
    "mi klama .i do nelci la'e di'u", "la .alis. cusku lu mi klama li'u .i lu di'u jitfa li'u",
    "lo gerku goi dy. ku catlu la .dorotis. .i dy. klama ni'o ni'o dy. klama",
    "mi viska lo mlatu .i do viska lo gerku .i ri xi re cinba ri xi ro ri da'o .i ri melbi",
    "lo mlatu cu blabi .i ri xi pa no no no no no no no no no no no no no no cu klama",
  ]
    ## List texts with pronoun of each kind, one with subscript past 32 bits.
  TEXT_HELD = "lo gerku .e lo mlatu cu blabi to ri klama toi .i lo ri tricu goi cy. ku cu barda"
    ## Hold sumti that `.e` joins, parenthesis and possessor, whose nodes other texts lack.
  TEXTS_BROKEN = [
    "mi klma le zarci", "mi nelci le do", "mi klama .i do nelci le .i la .djan. cu klama",
    "zoi gy. sun .gy mi klama", "mi cusku lu do klama .i mi nelci le .i do sipna li'u",
    "mi cusku le lu coi .i klma .i coi li'u", "lu coi .i coi toi li'u",
    "mi cusku «mi nelci le do»",
  ]
    ## List texts with fault, i.e. misspelled word, lost one, one among others and open quotation.
    ##   Last four hold it inside quotation: alone, beside other one, beside stray word, and beside
    ##     quote marks of several bytes.
  TEXT_SLIP = "mi nelci le mlatu .i do viska le gerku .i ko'a citka lo plise"
  HEARD = [
    "mi,TAV,?a,d¿o?.i,ma,stu,zi,lo,DIN,ju", "mi,KLA,ma,le,ZAR,ci,.i,do,NEL,ci,la,DJAN",
    "sel,kla,?,ma,l?,ZAR,ci.ni'o,lo,'e,¿dj?im", "bcdf,?x,aeiou,¿a?¿i?,.,vim,ku'a",
    "ba'o,??,mi,la,la", "¿dj?im,l?,'?,ma,¿dj?im,ma", "ci,lo,ba,?", "'?,.i",
  ]
    ## List speech with clear and unclear sounds, guesses, pauses and noise.
    ##   Last four rest on last bit of `ln` without grain: three hold rows that tie, one of them by
    ##     words that texts put side by side, and last one holds chance at edge of percent.
  LEAVES = "(.nif27) (.lang \"cll-21.1\")\n" & [
    "(slaka 0 2 \"MI\" 710 1070 (basna 73))", "(slaka 3 5 \"na\" 1070 1530 (basna 50))",
    "(claxu 6 13 \"¿dj?im\" 1530 1970 (basna 53) (jbini 91) (fange 9))",
    "(slaka 14 17 \"pei\" 1970 2240 (basna 45))", "(denpa 17 18 \".\" 2240 2240)",
  ].join("\n")
    ## Write syllables of `mi na jimpe` as `tsicrepu` does, with one unclear sound.



#[ Copies ]#

when defined(js):
  proc watchCopies() {.importjs: "(function() { const copy = nimCopy; " &
    "globalThis.nodesCopied = 0; globalThis.copyUnwatched = copy; " &
    "nimCopy = function(target, source, type) { " &
    "if (source?.is_terminal !== undefined) globalThis.nodesCopied += 1; " &
    "return copy(target, source, type); }; })()".}
    ## Count each node of tree that script copies from here on, with nodes that it holds.
    ##   Node is object that names itself leaf or none, which no other object of script does.

  proc countCopied(): int {.importjs: "(nimCopy = copyUnwatched, nodesCopied)@".}
    ## Give that count, and stop.



#[ Answers ]#

func nif(text: string): string = text.readTextMarked.toNif
  ## Read text as each search takes it.


proc answersUses(text: string): string =
  ## Ask on each pronoun of text, and answer with first word of text, and with pronoun itself.
  for use in text.uses(text.nif, {low(KindAsked)..high(KindAsked)}):
    result.add text.question(use)
    for meant in [text.splitWhitespace[0], text[use.reference.pronoun]]:
      result.add $text.referent(use, $(%*{"meant": meant, "chance": 90}))


proc answersRepairs(text: string): string =
  ## Find faults of text, ask on each, and pick each number of its list.
  for fault in text.faults(text.nif):
    result.add $fault
    result.add text.question(fault)
    for number in 1..fault.repairs.len:
      for word in ["", "klama", "lo"]:
        let picked = text.pick(fault, $(%*{"repair": number, "word": word, "chance": 97}))
        if picked.isSome: result.add text.mend(picked.get.repair, picked.get.word)


proc answersSlips(text: string): string =
  ## Ask on each passage of text, and flag each word of its sentences as slip for `mlatu`.
  var flags = newJArray()
  for at, sentence in text.split(" .i ").toSeq:
    for word in sentence.splitWhitespace:
      flags.add %*{"sentence": at + 1, "written": word, "meant": "mlatu", "chance": 80 + at}
  for passage in text.passages:
    result.add text.question(passage)
    for slip in text.slips(passage, $(%*{"slips": flags})): result.add $slip & text.mend(slip)


proc answers(part: Part): string =
  ## Write each answer of part as text.
  case part
  of Part.Pronouns:
    for text in SAMPLES.mapIt(it[1]) & @TEXTS_PRONOUN:
      result.add $text.nif.references({low(KindPronoun)..high(KindPronoun)})
  of Part.Uses:
    for text in @[SAMPLES[^1][1]] & @TEXTS_PRONOUN: result.add text.answersUses
  of Part.Repairs:
    for text in TEXTS_BROKEN: result.add text.answersRepairs
  of Part.Slips: result = TEXT_SLIP.answersSlips
  of Part.Speech:
    let leaves = LEAVES.toLeaves
    for habits in [initHabits(SAMPLES.mapIt(it[1])), initHabits([])]:
      for is_live in [false, true]:
        for heard in HEARD: result.add $habits.guesses(heard, is_live)
        result.add leaves.mend(habits.guesses(leaves, is_live)).toNif



suite "Internal: Backends":
  test "Each backend gives answers of native code":
    for part in Part:
      let digest = part.answers.digest
      checkpoint $part
      check digest == DIGESTS[part]


  test "Search for pronouns copies no node of tree in page":
    when defined(js):
      for text in SAMPLES.mapIt(it[1]) & @TEXTS_PRONOUN & TEXT_HELD:
        checkpoint text
        let reading = text.readTextMarked
        watchCopies()
        var tree = reading.tree
        tree.children.setLen 0  # Change makes script copy tree, so count shows that it counts.
        check countCopied() > 1
        for nif in [reading.toNif, text.readTextParts.reading.toNifParts]:
          watchCopies()
          discard nif.references({low(KindPronoun)..high(KindPronoun)})
          check countCopied() == 0
    else: skip()  # Native code hands over pointer, and `tests/probes.nim` counts its work.
