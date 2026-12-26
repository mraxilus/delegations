## Hold question that asks what writer meant by each pronoun, and check of its answer.
##   No authority numbers these laws, so suites take names of behaviour.
##   Test plays model, and gives each answer by hand, so no request leaves machine.
##     Not covered: how often model is right, which `PROVENANCE.md` gives as figures.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[json, options, random, sequtils, strutils, unittest]

import ricysoho
import ricysoho/samples

import ../../dependencies/ricysoho/contributor/bangu/ricysoho/tests/suites/corpora
import ../../src/rickuhi


const  #  Fix corpora, and floors under what passes.
  SEED = 918  ## Fix random draws, so each run reads same places.
  TEXTS_JOINED = 40  ## Join as many texts of corpora into one, to fill several passages.
  WORDS_BEFORE = 100  ## Show as many words before `ri`, as module does.
  DRAWS_USE = 3  ## Name words of as many places before each `ri`.
  COUNT_USES_LEAST = 1000  ## Require as many `ri` that take question; run gave 1,495.
  COUNT_PLACES_LEAST = 3000  ## Require as many answers that name place; run gave 4,276.
  WORDS_TURNED = ["da", "do", "ko'a", "mi", "ta"]  ## List words that turn into `ri`.
  WORDS_HIDING = ["fa'o", "sa", "su"]
    ## List words that take text around them out of its sentences, so passage stops there.
  TEXT = "la .dorotis. cu zvati lo zdani .i dy plipe fi lo ri ckana"
    ## Hold `ri` that counts house, where writer meant girl.
  TEXT_LONG = "mi cusku lu lo gerku cu melbi" & " .i mi klama do".repeat(40) &
      " .i ri melbi .i do klama mi .i do zutse li'u"
    ## Hold `ri` whose count stands before passage, in long quotation, with two lines after it.
    ##   Lines of four words before it give count of `WORDS_BEFORE` exactly.
  TEXT_BARE = "la .alis. cusku lu ri melbi li'u"  ## Hold `ri` that counts nothing.
  TEXT_LETTER = "la .dorotis. catlu lo cinfo .i cy. cmila .i cy. viska dy. .i dy pa blabi"
    ## Hold letter words whose rule gives lion, girl and nothing.
  TEXT_ITSELF = "lo denpa cu se sinxa denpa bu .i ku'i lo slaka cu se fendi slaka bu"
    ## Hold letter words that name letters themselves, as text on spelling does (17.10).
  TEXT_PLACES = "la .alis. djica lo nu lo mlatu cu catlu vo'a .i ku'i zukte lo nu ty. klama vo'a" &
      " .i lo mlatu cu lumci vo'a gi'e djica lo nu cusku fi vo'a"
    ## Hold `vo'a` whose rules part, one whose main place is left out, one whose rules agree,
    ##     and one whose nearest place is left out.
  DIGEST_PLACES = 15367959465493579987'u64
    ## Hold questions on `vo'a` of that text, as digests below hold others.
  DIGEST_LETTERS = 560932273547787912'u64
    ## Hold questions on letter words of both texts, as digest below holds those on `ri`.
  DIGEST_QUESTIONS = 7836923148314140872'u64
    ## Hold questions on those texts, for which figures of `PROVENANCE.md` stand.
    ##   New words need new run.


func digest(text: string): uint64 =
  ## Give FNV-1a of text, so change of one byte shows.
  result = 0xcbf29ce484222325'u64
  for letter in text: result = (result xor uint64(letter)) * 0x100000001b3'u64


func bare(text: string): seq[string] = text.splitWhitespace.mapIt(it.strip(chars = {'.'}))
  ## List words of text without pauses at their ends.


func glued(text: string): string = text.multiReplace((" ", ""), ("\n", "")).strip(chars = {'.'})
  ## Write text without spaces, since question can part `ri` from sign that touches it.


func usesText(text: string, kinds: set[KindAsked] = {KindPronoun.Ri}): seq[Use] =
  ## Find each pronoun of written text.
  text.uses(text.readTextMarked.toNif, kinds)


func answered(meant: string, chance = 95): string = $(%*{"meant": meant, "chance": chance})
  ## Write answer as model does.


proc referentText(text, answer: string, chance_least = CHANCE_OTHER_LEAST): Option[Referent] =
  ## Read answer to question on first `ri` of text.
  text.referent(text.usesText[0], answer, chance_least)


func passage(question: string): string =
  ## Get passage that question shows, with its marks.
  for line in question.splitLines:
    if line.startsWith("Passage: "): return line["Passage: ".len..^1]


proc textsTurned(): seq[string] =
  ## List shared texts, and joined texts of corpora whose common pro-sumti turned into `ri`.
  result = SAMPLES.mapIt(it[1])
  var
    words: seq[string]
    count = 0
  for (_, text) in textsCorpora():
    if text.bare.anyIt(it in WORDS_HIDING): continue
    words.add text.splitWhitespace.mapIt(if it in WORDS_TURNED: "ri" else: it)
    inc count
    if count mod TEXTS_JOINED != 0: continue
    result.add words.join(" ")
    words = @[".i"]


let  #  Hold texts and their uses once, since parser reads each text whole.
  TEXTS = textsTurned()
  USES = TEXTS.mapIt(it.usesText)



suite "Internal: Question of Referent":
  test "Each ri takes one question, in order, with sumti that count gives":
    var count = 0
    for at, text in TEXTS:
      check USES[at].mapIt(it.reference) == text.readTextMarked.toNif.references
      count += USES[at].len
    check count >= COUNT_USES_LEAST


  test "Question marks its own ri, in passage that stands so in text":
    for at, text in TEXTS:
      for use in USES[at]:
        let
          passage = text.question(use).passage
          before = passage[0..<passage.find(">>")]
          before_text = text[0..<use.reference.pronoun.a].glued
        check passage.count(">>ri<<") == 1
        check passage.replace(">>ri<<", "ri").glued in text.glued
        check before_text.endsWith(before.glued)
        check before.splitWhitespace.len >= WORDS_BEFORE or before_text.len == before.glued.len


  test "Question gives words of count, or says that it finds none":
    check TEXT.question(TEXT.usesText[0]).endsWith("\n\nThe rule gives: lo zdani\n")
    for text in ["ri melbi", TEXT_BARE, "la .alis. klama ni'o ni'o ri melbi"]:
      let question = text.question(text.usesText[0])
      check question.splitLines[^2].startsWith("The rule gives nothing here")


  test "Question on speech follows count of speech":
    let text = "la .alis. klama ni'o ri melbi"
    var reading = text.readTextMarked
    reading.leaves = @[
      LeafSpeech(kind: KindSpeech.Syllable, letters: "la", start: 0, finish: 2)
    ]
    let use = text.uses(reading.toNif)[0]
    check use.reference.antecedent.isNone  # 19.3
    check text.usesText[0].reference.antecedent.isSome  # 19.3


  test "Question, form of answer and least chance are those that figures stand for":
    let questions = [TEXT, TEXT_LONG, TEXT_BARE].mapIt(it.question(it.usesText[0]))
    check questions.join.digest == DIGEST_QUESTIONS
    check SCHEMA_REFERENT.parseJson == %*{
      "type": "object",
      "properties": {"meant": {"type": "string"}, "chance": {"type": "integer"}},
      "required": ["meant", "chance"], "additionalProperties": false,
    }
    check CHANCE_OTHER_LEAST == 50


  test "Question on letter words gives what their rule finds, and tells of them alone":
    let uses = TEXT_LETTER.usesText({KindPronoun.Letter})
    check uses.mapIt(TEXT_LETTER[it.reference.pronoun]) == ["cy", "cy", "dy", "dy pa"]
    for k, line in ["The rule gives: lo cinfo", "The rule gives: lo cinfo",
        "The rule gives: la .dorotis", "The rule gives nothing here."]:
      let question = TEXT_LETTER.question(uses[k])
      check question.splitLines[^2] == line
      check question.startsWith("In Lojban, a letter word")
      check question.passage.count(">>") == 1
    check TEXT_LETTER.question(uses[2]).passage ==
      "la .dorotis. catlu lo cinfo .i cy. cmila .i cy. viska >>dy<< . .i dy pa blabi"


  test "Text gives questions on ri alone, unless caller asks for letter words":
    let text = TEXT & " .i dy melbi"
    check text.usesText.mapIt(text[it.reference.pronoun]) == ["ri"]
    check text.usesText({KindPronoun.Ri, KindPronoun.Letter}).mapIt(text[it.reference.pronoun]) ==
      ["dy", "ri", "dy"]


  test "Questions on letter words are those that figures stand for":
    var questions: seq[string]
    for text in [TEXT_LETTER, TEXT_ITSELF]:
      for use in text.usesText({KindPronoun.Letter}): questions.add text.question(use)
    check questions.len == 6
    check questions.join.digest == DIGEST_LETTERS


  test "Question on vo'a gives words of both rules, and none stands where they agree":
    let uses = TEXT_PLACES.usesText({KindPronoun.Reflexive})
    check uses.len == 3
    for k, lines in [["The first rule gives: lo mlatu", "The second rule gives: la .alis"],
        ["The first rule gives: ty", "The second rule gives a place that the writer left out."],
        ["The first rule gives a place that the writer left out.",
          "The second rule gives: lo mlatu"]]:
      let question = TEXT_PLACES.question(uses[k])
      check question.splitLines[^3..^2] == lines
      check question.startsWith("In Lojban, the word `vo'a`")
      check question.passage.count(">>vo'a<<") == 1
    check "klama lo vo'a zdani".usesText({KindPronoun.Reflexive}).len == 1


  test "Question on vo'a gives sumti of second rule as one line, even where it holds vo'a":
    const text = "jdima fa lo nu la .alis.\nprami lo vo'a\nmamta"
    let uses = text.usesText({KindPronoun.Reflexive})
    check uses.len == 1
    check text.question(uses[0]).splitLines[^3..^2] == [
      "The first rule gives: la .alis", "The second rule gives: lo nu la .alis. prami lo vo'a mamta"
    ]


  test "Questions on vo'a are those that figures stand for":
    let questions = TEXT_PLACES.usesText({KindPronoun.Reflexive}).mapIt(TEXT_PLACES.question(it))
    check questions.join.digest == DIGEST_PLACES



suite "Internal: Answer on Referent":
  test "Answer gives nearest place before ri that holds its words":
    var
      random = initRand(SEED)
      count = 0
    for at, text in TEXTS:
      for use in USES[at]:
        # Draw words of passage before `ri`, and leave out those that count gives.
        let
          pronoun = use.reference.pronoun
          passage = text.question(use).passage
          words = passage[0..<passage.find(">>")].bare
          counted =
            if use.reference.antecedent.isSome: text[use.reference.antecedent.get].bare
            else: @[]
        for _ in 1..DRAWS_USE:
          if words.len == 0: continue
          let
            first = random.rand(words.high)
            meant = words[first..min(words.high, first + random.rand(2))]
          if meant == counted or meant == @["ri"] or meant.join.len == 0: continue

          # Find same words again, and see that none of them stands nearer.
          let referent = text.referent(use, meant.join(" ").answered)
          check referent.isSome and referent.get.meant.isSome
          if referent.isNone or referent.get.meant.isNone: continue
          let
            place = referent.get.meant.get
            later = text[place.a + 1 ..< pronoun.a].bare
          check text[place].bare == meant
          check place.b < pronoun.a and referent.get.pronoun == pronoun
          check (1 .. later.len - meant.len).allIt(later[it ..< it + meant.len] != meant)
          inc count
    check count >= COUNT_PLACES_LEAST


  test "Answer names letter word that count skips":
    let referent = TEXT.referentText("dy".answered)
    check referent.isSome
    if referent.isSome: check TEXT[referent.get.meant.get] == "dy" and referent.get.chance == 95


  test "Answer counts from least chance, which caller can set":
    check TEXT.referentText("dy".answered(CHANCE_OTHER_LEAST)).isSome
    check TEXT.referentText("dy".answered(CHANCE_OTHER_LEAST - 1)).isNone
    check TEXT.referentText("dy".answered(85), chance_least = 90).isNone
    check TEXT.referentText("dy".answered(10), chance_least = 10).isSome


  test "Answer that names words of count gives nothing, whatever its chance":
    check TEXT.referentText("lo zdani".answered).isNone
    check TEXT.referentText(" lo  zdani. ".answered).isNone


  test "Answer whose words passage lacks says that count misses, and gives no place":
    for meant in ["la .alis.", "ri", "", "dy plipe lo"]:
      let referent = TEXT.referentText(meant.answered)
      checkpoint meant
      check referent.isSome and referent.get.meant.isNone


  test "Answer that names ri itself, or no word, gives no place":
    let text = "la .alis. viska lo gerku .i ri melbi . .i RI blabi .i ri barda"
    for meant in ["ri", "ri.", "RI", ".", " . "]:
      let referent = text.referent(text.usesText[^1], meant.answered)
      checkpoint meant
      check referent.isSome and referent.get.meant.isNone


  test "Answer that names letter word itself says that writer means letter":
    for use in TEXT_ITSELF.usesText({KindPronoun.Letter}):
      let shown = TEXT_ITSELF[use.reference.pronoun]
      for meant in [shown, shown & ".", " " & shown.toUpperAscii]:
        let referent = TEXT_ITSELF.referent(use, meant.answered)
        check referent.isSome and referent.get.meant == some(use.reference.pronoun)


  test "Answer on letter word names person by name, and words of rule give nothing":
    let
      use = TEXT_LETTER.usesText({KindPronoun.Letter})[1]
      referent = TEXT_LETTER.referent(use, "la .dorotis.".answered)
    check referent.isSome and TEXT_LETTER[referent.get.meant.get] == "la .dorotis"
    check TEXT_LETTER.referent(use, "lo cinfo".answered).isNone


  test "Answer on vo'a names main place, and words of nearest one give nothing":
    let
      use = TEXT_PLACES.usesText({KindPronoun.Reflexive})[0]
      referent = TEXT_PLACES.referent(use, "la .alis.".answered)
    check referent.isSome and TEXT_PLACES[referent.get.meant.get] == "la .alis"
    check TEXT_PLACES.referent(use, "lo mlatu".answered).isNone
    check TEXT_PLACES.referent(use, "vo'a".answered).get.meant.isNone


  test "Answer finds no place before passage that question shows":
    let referent = TEXT_LONG.referentText("gerku cu melbi".answered)
    check TEXT_LONG.question(TEXT_LONG.usesText[0]).endsWith("The rule gives: lo gerku\n")
    check referent.isSome and referent.get.meant.isNone


  test "Answer of other form than schema gives nothing":
    for answer in ["", "{", "[]", "{}", """{"chance": 95}""", """{"meant": 7, "chance": 95}""",
        """{"meant": "dy"}""", """{"meant": "dy", "chance": "95"}""",
        """{"meant": "dy", "chance": 101}""", """{"meant": "dy", "chance": -5}"""]:
      checkpoint answer
      check TEXT.referentText(answer).isNone
