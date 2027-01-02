## Hold laws of `di'u`, over texts whose sentences test knows as it writes them.
##   Test writes speech inside speech, and keeps what somebody said before each one.
##     So it finds each answer by what it wrote, and reads no tree.
##   No authority numbers these laws, so suites take names of behaviour.
##     Examples of CLL that hold `di'u` stand in `test_antecedents.nim`.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, options, random, sequtils, strutils, unittest]

import ricysoho

import ../../dependencies/ricysoho/contributor/bangu/ricysoho/tests/suites/corpora
import ../../src/rickuhi
import ../../src/rickuhi/utterances


type  #  Define what test knows of text that it writes.
  Reason {.pure.} = enum  ## Define why `di'u` repeats its sentence.
    Nothing  # Nobody said anything before it.
    Before  # Sentence stands before its own.
    Heard  # Quotation before its own ends with it.
    Broken  # Parenthesis around it breaks sentence off.

  Speech = object  ## Define one run of sentences, i.e. whole text, quotation or parenthesis.
    around: Option[int]  ## Name speech that holds this one, or none for whole text.
    depth: int  ## Count speeches around it.
    count_around: int  ## Count sentences that ended around it before it began.
    heard: Option[int]  ## Name last quotation before it there, where it is quotation too.
    broken: Option[Slice[int]]  ## Hold words of sentence that it breaks off, as parenthesis.
    sentences: seq[Slice[int]]
    quoted: Option[int]  ## Name last quotation inside it that holds sentence.

  Written = object  ## Define text so far, and what each `di'u` of it stands for.
    text: string
    finish: int  ## Hold byte after last word of sentence.
    speeches: seq[Speech]
    references: seq[Reference]
    reasons: seq[Reason]  ## Hold reason of each one.


const  #  List words of random texts, and bounds of what they hold.
  SEED = 918
  MARK_ERROR = "(" & TAG_ERROR  ## Name node that parser writes where grammar stops.
  TEXTS_RANDOM = 500  ## Count random texts.
  SENTENCES = 4  ## Bound sentences of whole text, less one for each speech around.
  DEPTH_MAX = 3  ## Bound speeches inside one another, so that texts stay short.
  COUNTS_LEAST: array[Reason, int] = [420, 2060, 120, 740]
    ## Require as many `di'u` of each reason; run gave 567, 2,758, 160 and 994.
  COUNT_PARTED_LEAST = 230  ## Require as many texts of several parts; run gave 309.
  COUNT_ERRORS_LEAST = 160  ## Require as many texts that no longer read; run gave 221.
  COUNT_CORPORA_LEAST = 1980  ## Require as many sentences in texts of parser; run gave 2,654.
  SUMTI = ["la .alis.", "lo gerku ku", "mi", "do", "di'u", "di'u", "la'e di'u", "la'e di'u"]
  SELBRI = ["klama", "prami gi'e viska", "se nelci", "djica lo nu do klama kei ku"]
  ADDRESSES = ["coi do", "doi la .alis.", "co'o do'u"]
  BREAKS = [".i", "ni'o"]
  BREAKS_JOINING = [".i je", ".i ja bo", ".i ba bo"]  ## List what needs sentence on both sides.
  OPENERS = [".i", ".i je", ".ui", ".i ba bo", "ni'o"]  ## List what can open speech.
  OPENERS_BARE = [".i", ".i je", ".ui"]  ## List what can open it before address or remark alone.



#[ Random Texts ]#

proc addSentences(written: var Written, at: int, is_grouped = false)


proc add(written: var Written, words: string): Slice[int] {.discardable.} =
  ## Write words of sentence, and give their bytes without pause at their end.
  let start = written.text.len
  written.text.add words & " "
  written.finish = start + words.strip(leading = false, chars = {'.'}).len
  start ..< written.finish


func answer(written: Written, at, count: int): (Reason, Option[Slice[int]]) =
  ## Find what `di'u` repeats in speech, after as many sentences of it, and why.
  let speech = written.speeches[at]
  if count > 0: return (Reason.Before, some(speech.sentences[count-1]))
  if speech.heard.isSome:
    return (Reason.Heard, some(written.speeches[speech.heard.get].sentences[^1]))
  if speech.broken.isSome: return (Reason.Broken, speech.broken)
  if speech.around.isSome: return written.answer(speech.around.get, speech.count_around)


proc addSumti(written: var Written, at: int) =
  ## Write sumti, and keep each `di'u` with what it repeats.
  let
    words = SUMTI.sample
    place = written.add(words)
    (reason, antecedent) = written.answer(at, written.speeches[at].sentences.len)
  if not words.endsWith("di'u"): return
  written.reasons.add reason
  written.references.add Reference(
    kind: KindPronoun.Utterance,
    pronoun: place.b - 3 .. place.b,
    antecedent: antecedent,
    is_fact: words.startsWith("la'e")
  )


proc addRemark(written: var Written, at: int) =
  ## Write remark, which is no sentence.
  written.add "sei"
  written.addSumti(at)
  written.add "cusku se'u"


proc addParenthesis(written: var Written, at: int, broken: Option[Slice[int]]) =
  ## Write parenthesis, which is no part of sentence that it ends.
  if written.speeches[at].depth == DEPTH_MAX: return
  let finish = written.finish
  written.speeches.add Speech(
    around: some(at), depth: written.speeches[at].depth + 1,
    count_around: written.speeches[at].sentences.len, broken: broken
  )
  written.add "to"
  written.addSentences(written.speeches.high)
  written.add "toi"
  written.finish = finish


proc addQuotation(written: var Written, at: int) =
  ## Write quotation, which later one answers.
  if written.speeches[at].depth == DEPTH_MAX: return
  let quotation = written.speeches.len
  written.speeches.add Speech(
    around: some(at), depth: written.speeches[at].depth + 1,
    count_around: written.speeches[at].sentences.len, heard: written.speeches[at].quoted
  )
  written.add "lu"
  written.addSentences(quotation)
  written.add "li'u"
  if written.speeches[quotation].sentences.len > 0: written.speeches[at].quoted = some(quotation)


proc addSentence(written: var Written, at: int, is_joining: bool) =
  ## Write sentence, with address, remark or parenthesis before it, in it and after it.
  ##   One that joins to sentence before it opens with no prenex.
  case rand(7)
  of 0: written.add ADDRESSES.sample
  of 1: written.addRemark(at)
  else: discard
  if rand(9) == 0: written.addParenthesis(at, none(Slice[int]))
  let
    start = written.text.len
    is_paired = rand(7) == 0
  if is_paired: written.add "ge"
  written.addSumti(at)
  if not is_joining and rand(9) == 0: written.add "zo'u mi"
  if rand(7) == 0: written.addParenthesis(at, some(start ..< written.finish))
  if rand(3) == 0:
    written.add "cusku"
    written.addQuotation(at)
  else: written.add SELBRI.sample
  if rand(1) == 0: written.addSumti(at)
  if is_paired: written.add "vau gi do klama"
  case rand(7)
  of 0: written.add ADDRESSES.sample
  of 1: written.addRemark(at)
  of 2: written.addParenthesis(at, some(start ..< written.finish))
  else: discard
  written.speeches[at].sentences.add start ..< written.finish


proc addSentences(written: var Written, at: int, is_grouped = false) =
  ## Write sentences of speech, some in group, and some that are address or remark alone.
  ##   Those two stand beside `.i` alone, since `ni'o` and `tu'e` open sentence.
  var is_after_bare = false  # Tell that last one was address or remark alone.
  for k in 1..rand(1 .. max(2, SENTENCES - written.speeches[at].depth)):
    let
      is_bare = (k > 1 or not is_grouped) and rand(5) == 0
      is_beside_bare = is_bare or is_after_bare
      is_joining = k > 1 and not is_beside_bare and rand(1) == 0
    if is_joining: written.add BREAKS_JOINING.sample
    elif k > 1: written.add (if is_beside_bare: BREAKS[0] else: BREAKS.sample)
    elif not is_grouped and rand(3) == 0:
      written.add (if is_bare: OPENERS_BARE.sample else: OPENERS.sample)
    is_after_bare = is_bare
    if is_bare and rand(1) == 0: written.addRemark(at)
    elif is_bare: written.speeches[at].sentences.add written.add(ADDRESSES.sample)
    elif rand(7) == 0:
      written.add "tu'e"
      written.addSentences(at, is_grouped = true)
      written.add "tu'u"
    else: written.addSentence(at, is_joining)


proc textRandom(): Written =
  ## Write random text.
  result.speeches.add Speech()
  result.addSentences(0)


func read(text: string): seq[Reference] =
  ## Find each `di'u` of written text, and what it repeats.
  text.readTextMarked.toNif.references({KindPronoun.Utterance})


func words(text: string): seq[string] =
  ## Give words that each of them repeats, in order; empty where it repeats none.
  text.read.mapIt(if it.antecedent.isSome: text[it.antecedent.get] else: "")


func shown(text: string): seq[string] = text.readTextMarked.toNif.sentences.mapIt(text[it])
  ## Give words of each sentence of written text.



randomize(SEED)



suite "Internal: Sentences Before":
  test "Random texts hold sentences, and give each di'u one, as they were written":
    var
      counts: array[Reason, int]
      count_parted = 0
    for _ in 1..TEXTS_RANDOM:
      let written = textRandom()
      checkpoint written.text
      let
        nif = written.text.readTextMarked.toNif
        sentences = written.speeches.mapIt(it.sentences).concat.sortedByIt(it.a)
      check MARK_ERROR notin nif
      check nif.sentences == sentences
      check nif.references({KindPronoun.Utterance}) == written.references
      let
        parts = written.text.readTextParts.reading
        parts_nif = parts.toNifParts
      check parts_nif.sentences == sentences
      check parts_nif.references({KindPronoun.Utterance}) == written.references
      if parts.tree.children.len > 1: inc count_parted
      for reason in written.reasons: inc counts[reason]
    checkpoint $counts & " " & $count_parted
    check count_parted >= COUNT_PARTED_LEAST
    for reason in Reason: check counts[reason] >= COUNTS_LEAST[reason]


  test "Text that breaks, and text of parser, give sentences that nest and stand before di'u":
    var
      count_errors, count_corpora = 0
      texts = textsCorpora().mapIt(it[1])
    for _ in 1..TEXTS_RANDOM:
      var words = textRandom().text.splitWhitespace
      words.delete rand(words.high)
      texts.add words.join(" ")
    for k, text in texts:
      checkpoint text
      let
        nif = text.readTextMarked.toNif
        sentences = nif.sentences
        found = nif.references({KindPronoun.Utterance})
      for at, sentence in sentences:
        check sentence.a <= sentence.b
        for later in sentences[at + 1..^1]:
          if later.a > sentence.b: break
          check later.a > sentence.a and later.b <= sentence.b
      check found.len <= text.count("di'u")
      for reference in found:
        if reference.antecedent.isNone: continue
        check reference.antecedent.get.b < reference.pronoun.a
        check sentences.anyIt(it.a == reference.antecedent.get.a)
      if k < texts.len - TEXTS_RANDOM: count_corpora += sentences.len
      elif MARK_ERROR in nif: inc count_errors
    checkpoint $(count_errors, count_corpora)
    check count_errors >= COUNT_ERRORS_LEAST
    check count_corpora >= COUNT_CORPORA_LEAST


  test "Sentence begins past address and remark that open it, and holds those after them":
    for (text, sentences) in {
      "coi do .i mi klama": @["coi do", "mi klama"],
      "doi la .alis. mi klama": @["mi klama"],
      "mi klama doi la .alis.": @["mi klama doi la .alis"],
      "mi klama .i sei mi cusku se'u do cliva": @["mi klama", "do cliva"],
      "mi klama .i sei mi cusku se'u .i do cliva": @["mi klama", "do cliva"],
      "mi klama .i sei mi cusku": @["mi klama"],
      "mi klama .i .ui do cliva": @["mi klama", "do cliva"],
      ".ui .i mi klama": @["mi klama"],
      ".ui nai mi klama .ui .i nai": @["mi klama .ui"],
      ".djan. mi klama": @["mi klama"],
      ".djan. .i mi klama": @["djan", "mi klama"],
      ".i ba'e mi klama ba'e do": @["ba'e mi klama ba'e do"],
      "mi klama to do cliva toi": @["mi klama", "do cliva"],
      "mi klama to do cliva toi .i ti melbi": @["mi klama", "do cliva", "ti melbi"],
      "mi to do cliva toi klama": @["mi to do cliva toi klama", "do cliva"],
      "mi klama .i je ba bo tu'e do cliva .i ti melbi tu'u": @["mi klama", "do cliva", "ti melbi"],
      "lo gerku zo'u mi klama": @["lo gerku zo'u mi klama"],
      "mi cusku lu do cliva li'u .i ti melbi":
        @["mi cusku lu do cliva li'u", "do cliva", "ti melbi"],
    }:
      checkpoint text
      check text.shown == sentences


  test "Speech that text leaves open, and words that parser marks, give their sentences too":
    for (text, sentences) in {
      "mi cusku lu do cliva": @["mi cusku lu do cliva", "do cliva"],
      "mi klama to do cliva": @["mi klama", "do cliva"],
      "mi cusku lu do cliva je ti melbi .i sei mi cusku se'u li'u":
        @["mi cusku lu do cliva je ti melbi .i sei mi cusku se'u li'u", "do cliva je ti melbi"],
      # Fault of one sentence ends neither quotation nor sentence around it.
      "mi cusku lu do cliva .i mi nelci le do .i ti melbi li'u .i do sipna":
        @["mi cusku lu do cliva .i mi nelci le do .i ti melbi li'u", "do cliva", "mi nelci le do",
          "ti melbi", "do sipna"],
      "mi klama .i ba bo do cliva sei mi se'u .i ti melbi":
        @["mi klama", "do cliva sei mi se'u", "ti melbi"],
      # Words that grammar joins to nothing are sentence too, and `li'u` alone is none.
      "mi klama .i vau gi pe do cpacu .i ti melbi": @["mi klama", "vau gi pe do cpacu", "ti melbi"],
      "mi klama .i li'u .i ti melbi": @["mi klama", "ti melbi"],
    }:
      checkpoint text
      check text.shown == sentences


  test "Quotation answers last one that holds sentence, whatever stands between them":
    const said = "la .alis. cusku lu mi klama .i do cliva li'u"
    for between in ["", ".i la .djan. cmila", ".i la .djan. cusku lu li'u", ".i zo coi cmavo",
        ".i la .djan. cusku lu sei mi cusku li'u", ".i la .djan. cusku lo'u di'u le'u",
        ".i la .djan. cusku zoi gy. What? .gy.", "to lu ti melbi li'u toi", "ni'o ni'o ti melbi"]:
      checkpoint between
      check [said, between, ".i la .djan. cusku lu di'u xamgu li'u"].join(" ").words == ["do cliva"]
    check "do cliva sei lu ti melbi li'u cusku .i lu di'u xamgu li'u".words == ["ti melbi"]
    check "la .alis. klama .i la .djan. cusku lu di'u xamgu li'u".words == ["la .alis. klama"]
    check "la .djan. cusku lu di'u xamgu li'u".words == [""]


  test "Parenthesis repeats words before it, and sentence before it where it opens its own":
    for (text, sentence) in {
      "mi klama .i do cliva to di'u xamgu toi": "do cliva",
      "mi klama .i do to di'u xamgu toi cliva": "do",
      "mi klama .i to di'u xamgu toi do cliva": "mi klama",
      "mi klama .i coi do to di'u xamgu toi": "mi klama",
      "mi klama .i je to di'u xamgu toi do cliva": "mi klama",
      "mi klama .i do cliva to ti melbi .i di'u xamgu toi": "ti melbi",
      "to di'u xamgu toi do cliva": "",
    }:
      checkpoint text
      check text.words == [sentence]


  test "La'e reaches each di'u of its sumti, and none past it or inside it":
    for (text, facts) in {
      "la'e di'u xamgu": @[true],
      "la'edi'u xamgu": @[true],
      "la'e .ui di'u xamgu": @[true],
      "la'e sei mi cusku se'u di'u xamgu": @[true],
      "la'e to di'u xamgu toi di'u xamgu": @[false, true],
      "la'e di'u .e di'u xamgu": @[true, true],
      "la'e di'u lu'u .e di'u xamgu": @[true, false],
      "la'e lo nu di'u xamgu ku se djica": @[false],
      "la'e di'u poi di'u srana ke'a cu xamgu": @[true, false],
      "la'e lu di'u xamgu li'u se djica": @[false],
      "la'e ba'e di'u xamgu": @[true],
      "ba'e la'e di'u xamgu": @[true],
      "ba'e di'u xamgu": @[false],
      "la'e lu'a di'u xamgu": @[true],
      "la'e lu'e di'u xamgu": @[false],
      "lu'e la'e di'u xamgu": @[true],
      "lu'e di'u xamgu": @[false],
      "di'u xamgu": @[false],
    }:
      checkpoint text
      check text.read.mapIt(it.is_fact) == facts


  test "Su erases each sentence before it, and quoted word is no pronoun":
    check "mi klama .i do cliva su di'u xamgu".words == [""]  # 19.13
    check "mi klama .i di'u xamgu su di'u xamgu".words == [""]  # 19.13
    check "mi klama .i do cliva su ti melbi .i di'u xamgu".words == ["ti melbi"]  # 19.13
    check "mi klama .i do cliva su ti melbi".shown == ["ti melbi"]  # 19.13
    check "mi klama .i zo di'u xamgu .i lo'u di'u le'u xamgu".words.len == 0


  test "Search joins di'u to pronouns of other kinds in order of text":
    const text = "mi klama vo'a .i di'u xamgu vo'a ri .i dy melbi"
    let nif = text.readTextMarked.toNif
    for (kinds, shown) in [
      ({KindPronoun.Utterance}, @["di'u"]),
      ({KindPronoun.Ri, KindPronoun.Utterance}, @["di'u", "ri"]),
      ({KindPronoun.Ri .. KindPronoun.Relativized}, @["vo'a", "di'u", "vo'a", "ri", "dy"]),
    ]:
      check nif.references(kinds).mapIt(text[it.pronoun]) == shown


  test "Capital letters change neither di'u nor la'e":
    let found = "mi klama .i LA'e di'U xamgu".read
    check found.len == 1 and found[0].is_fact and found[0].antecedent == some(0..7)
