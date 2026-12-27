## Hold answer of each call to one digest, which native code and JavaScript both have to give.
##   Other suites hold that answers are right, natively, over thousands of texts.
##     This one holds that page gets same answers, since JavaScript is 10 to 30 times slower.
##   Texts are shared ones and few of its own, which together reach each public call.
##   Cost: change that means to change answers changes digest too, and its writer puts it here.
##     Digest names call and not text, so suite of that call shows what changed.
##   Cost: text that no list here holds can still part both backends.

{.experimental: "strictFuncs".}

import std/[json, options, sequtils, strutils, unittest]

import ricysoho
import ricysoho/samples

import ../../src/rickuhi


type Part {.pure.} = enum  ## Define calls whose answers share one digest.
  Pronouns, Uses, Repairs, Slips, Speech


const  #  Fix digests, and texts beside shared ones.
  DIGESTS: array[Part, uint64] = [
    14646636919249437562'u64, 574585150669221605'u64, 6118692466226530590'u64,
    17240120002762314270'u64, 3654770288327272404'u64,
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



#[ Answers ]#

func digest(answers: string): uint64 =
  ## Give FNV-1a of answers.
  result = 0xcbf29ce484222325'u64
  for letter in answers: result = (result xor uint64(letter)) * 0x100000001b3'u64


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
        let picked = text.pick(fault, $(%*{"repair": number, "word": word}))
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
