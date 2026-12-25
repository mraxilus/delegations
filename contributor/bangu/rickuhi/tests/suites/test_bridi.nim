## Hold laws of `vo'a` and `ke'a`, over bridi whose places test knows as it writes them.
##   Test writes bridi inside bridi, with places filled or left out, and keeps what holds each word.
##     So it finds each answer by what it wrote, and reads no tree.
##   Both rules of CLL for `vo'a` hold here: nearest bridi, and main one of sentence.
##   Not covered: `se`, `fa` and `co`, whose places parser counts, and tests itself.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, random, sequtils, strutils, unittest]

import ricysoho

import ../../dependencies/ricysoho/contributor/bangu/ricysoho/tests/suites/corpora
import ../../src/rickuhi


type  #  Define what test knows of text that it writes.
  Filling = object  ## Define what stands in one place of bridi.
    words: Option[Slice[int]]  ## Hold its bytes, or nothing where writer leaves it out.
    pronoun: Option[int]  ## Name `vo'a` that stands there, among pronouns of text.

  Bridi = object  ## Define places of one bridi, with second one for each tail between `gi'e`.
    first: Filling
    seconds: seq[Filling]

  Step = object  ## Define one bridi around pronoun.
    bridi: int
    tail: Option[int]  ## Name tail that holds pronoun, or none where place 1 does.
    place: int  ## Hold place that holds pronoun.
    described: Option[Slice[int]]
      ## Hold sumti of that place without its clause, where clause holds pronoun.

  Pronoun = object  ## Define one pronoun as written.
    reference: Reference
    position: int  ## Hold place that `vo'a` names.
    steps: seq[Step]  ## Hold each bridi around it, outermost first.

  Written = object  ## Define text so far, and what its pronouns stand for.
    text: string
    bridi: seq[Bridi]
    pronouns: seq[Pronoun]

  Opening {.pure.} = enum  ## Define what opens bridi.
    Sentence
    Event  # `lo nu`, which holds bridi with places of its own.
    Clause  # `poi`, whose first place sumti before it fills.


const  #  List words of random texts, and bounds of what they hold.
  SEED = 918
  TEXTS_RANDOM = 1000  ## Count random texts.
  SENTENCES = 4  ## Count sentences of each one.
  DEPTH_MAX = 3  ## Bound bridi inside one another, so that texts stay short.
  COUNT_SAME_LEAST = 1090  ## Require as many `vo'a` whose two rules agree; run gave 1,460.
  COUNT_PARTED_LEAST = 510  ## Require as many whose two rules part; run gave 550.
  COUNT_LEFT_LEAST = 2070  ## Require as many whose near place is left out; run gave 2,761.
  COUNT_RELATED_LEAST = 350  ## Require as many `ke'a` that clause holds; run gave 475.
  COUNT_LOOSE_LEAST = 210  ## Require as many that none holds; run gave 281.
  COUNT_BROKEN_LEAST = 410  ## Require as many texts that no longer read; run gave 558.
  COUNT_CORPORA_LEAST = 70  ## Require as many pronouns in corpora; run gave 106.
  NAMES = ["la .alis.", "la .djan.", "lo gerku ku", "lo barda mlatu ku", "mi", "do", "ko'a", "ti"]
  DESCRIBED = ["lo nanmu", "la .djan.", "do", "ci prenu", "lo zdani be mi be'o"]
    ## List sumti that relative clause describes.
  SELBRI = ["klama", "prami", "viska", "se nelci"]



#[ Random Texts ]#

proc add(written: var Written, words: string): Slice[int] {.discardable.} =
  ## Write words, and give their bytes without pause at their end.
  let start = written.text.len
  written.text.add words & " "
  start ..< start + words.strip(leading = false, chars = {'.'}).len


proc addBridi(
  written: var Written, steps: seq[Step], clauses: seq[Slice[int]], opening: Opening,
  is_relating: bool
)


proc addPronoun(
  written: var Written, steps: seq[Step], clauses: seq[Slice[int]], is_relating: bool
): Filling =
  ## Write `vo'a`, `vo'e` or `ke'a`, and keep what holds it.
  if is_relating and rand(2) == 0 and (clauses.len > 0 or rand(5) == 0):
    let
      count = if rand(3) == 0: rand(1..3) else: 0
      words = written.add("ke'a")
    if count > 0: written.add "xi " & ["pa", "re", "ci"][count - 1]
    let
      back = max(count, 1)
      described = if back <= clauses.len: some(clauses[^back]) else: none(Slice[int])
    written.pronouns.add Pronoun(reference: Reference(
      kind: KindPronoun.Relativized, pronoun: words, antecedent: described
    ))
    if count == 0 and described.isSome: return Filling(words: described)
    return Filling(words: some(words.a ..< written.text.len - 1))
  let
    position = rand(1..2)
    words = written.add(["vo'a", "vo'e"][position - 1])
  result = Filling(words: some(words), pronoun: some(written.pronouns.len))
  written.pronouns.add Pronoun(
    reference: Reference(kind: KindPronoun.Reflexive, pronoun: words),
    position: position,
    steps: steps
  )


proc addSumti(
  written: var Written, steps: seq[Step], clauses: seq[Slice[int]], is_relating: bool,
  is_whole = true
): Filling =
  ## Write random sumti, some of which hold bridi of their own.
  ##   `is_whole` marks sumti that fills place of nearest bridi, and is no part of other one.
  let start = written.text.len
  var steps = steps
  case (if steps.len < DEPTH_MAX: rand(9) else: rand(5))
  of 0..2: return Filling(words: some(written.add(NAMES.sample)))
  of 3..5: return written.addPronoun(steps, clauses, is_relating)
  of 6, 7:
    written.add "lo nu"
    written.addBridi(steps, clauses, Opening.Event, is_relating)
    written.add "kei ku"
  of 8:
    let described = written.add(DESCRIBED.sample)
    written.add "poi"
    if is_whole: steps[^1].described = some(described)
    written.addBridi(steps, clauses & described, Opening.Clause, is_relating = true)
    written.add "ku'o"
  else:
    written.add "lo mamta be"
    discard written.addSumti(steps, clauses, is_relating, is_whole = false)
    written.add "be'o ku"
  Filling(words: some(start ..< written.text.len - 1))


proc addBridi(
  written: var Written, steps: seq[Step], clauses: seq[Slice[int]], opening: Opening,
  is_relating: bool
) =
  ## Write random bridi, and keep what fills its places.
  ##   Clause with no `ke'a` gives its first place to sumti before it (8.1).
  ##     So such clause holds none, but clause inside it can hold its own (8.10).
  let at = written.bridi.len
  written.bridi.add Bridi()
  let is_presumed = opening == Opening.Clause and rand(1) == 0
  if is_presumed: written.bridi[at].first = Filling(words: some(clauses[^1]))
  elif opening == Opening.Clause and is_relating and rand(1) == 0:
    let words = written.add("ke'a")
    written.pronouns.add Pronoun(reference: Reference(
      kind: KindPronoun.Relativized, pronoun: words, antecedent: some(clauses[^1])
    ))
    written.add "cu"
    written.bridi[at].first = Filling(words: some(clauses[^1]))
  elif opening == Opening.Clause or rand(4) > 0:
    let first = written.addSumti(steps & Step(bridi: at, place: 1), clauses, is_relating)
    written.bridi[at].first = first
    written.add "cu"

  # Write one tail or two, each with second place of its own.
  for tail in 0..ord(rand(4) == 0):
    if tail > 0: written.add "gi'e"
    written.add SELBRI.sample
    written.bridi[at].seconds.add Filling()
    if rand(3) == 0: continue
    let
      step = Step(bridi: at, tail: some(tail), place: 2)
      second = written.addSumti(steps & step, clauses, is_relating and not is_presumed)
    written.bridi[at].seconds[tail] = second


func answer(
  written: Written, at: int, is_main: bool, origins: seq[int] = @[]
): Option[Slice[int]] =
  ## Find sumti that `vo'a` stands for, by nearest bridi or by main one.
  ##   Pass over place that holds `vo'a` itself, inward from main bridi or outward from nearest one.
  ##   See through each `vo'a` that fills place, and give nothing where they come back to first.
  if at in origins: return
  let pronoun = written.pronouns[at]
  for k in 0..pronoun.steps.high:
    let step = pronoun.steps[if is_main: k else: pronoun.steps.high - k]
    var filling = written.bridi[step.bridi].first
    if pronoun.position == 2:
      let seconds = written.bridi[step.bridi].seconds
      filling = if step.tail.isSome: seconds[step.tail.get]
        else: (seconds.filterIt(it.words.isSome) & Filling())[0]
    if step.place == pronoun.position:
      if step.described.isSome: filling = Filling(words: step.described)
      else: continue
    if filling.pronoun.isSome:
      return written.answer(filling.pronoun.get, is_main, origins & at)
    if origins.len > 0 and filling.words.isSome and
        written.pronouns[origins[0]].reference.pronoun.a in filling.words.get:
      return
    return filling.words


proc textRandom(): Written =
  ## Write random text, some of whose sentences join two bridi with `ge ... gi`.
  for k in 1..SENTENCES:
    if k > 1: result.add ".i"
    let is_joined = rand(4) == 0
    if is_joined: result.add "ge"
    result.addBridi(@[], @[], Opening.Sentence, is_relating = true)
    if is_joined:
      result.add "gi"
      result.addBridi(@[], @[], Opening.Sentence, is_relating = true)
    result.add "vau"
  for k in 0 ..< result.pronouns.len:
    if result.pronouns[k].reference.kind != KindPronoun.Reflexive: continue
    result.pronouns[k].reference.antecedent = result.answer(k, is_main = true)
    result.pronouns[k].reference.antecedent_near = result.answer(k, is_main = false)


func read(text: string): seq[Reference] =
  ## Find each `vo'a` and `ke'a` of written text, and what it repeats.
  text.readTextMarked.toNif.references({KindPronoun.Reflexive, KindPronoun.Relativized})


func words(text: string): seq[string] =
  ## Give words that each of them repeats, in order; empty where it repeats none.
  ##   Read `vo'a` by nearest bridi, since that rule shows which bridi search finds around it.
  for reference in text.read:
    let bytes = if reference.kind == KindPronoun.Reflexive: reference.antecedent_near
      else: reference.antecedent
    result.add if bytes.isSome: text[bytes.get] else: ""


func wordsMain(text: string): seq[string] =
  ## Give words that each of them repeats by main bridi, in order; empty where it repeats none.
  text.read.mapIt(if it.antecedent.isSome: text[it.antecedent.get] else: "")



randomize(SEED)



suite "Internal: Places of Bridi":
  test "Random texts give each pronoun what they were written to give":
    var count_same, count_parted, count_left, count_related, count_loose = 0
    for _ in 1..TEXTS_RANDOM:
      let
        written = textRandom()
        found = written.text.read
      checkpoint written.text
      check written.text.readText.is_read
      check found == written.pronouns.mapIt(it.reference)
      for reference in found:
        if reference.kind == KindPronoun.Relativized:
          if reference.antecedent.isSome: inc count_related else: inc count_loose
        elif reference.antecedent_near.isNone: inc count_left
        elif reference.antecedent == reference.antecedent_near: inc count_same
        else: inc count_parted
    checkpoint $(count_same, count_parted, count_left, count_related, count_loose)
    check count_same >= COUNT_SAME_LEAST
    check count_parted >= COUNT_PARTED_LEAST
    check count_left >= COUNT_LEFT_LEAST
    check count_related >= COUNT_RELATED_LEAST
    check count_loose >= COUNT_LOOSE_LEAST


  test "Text that breaks, and text of corpora, give answers that do not hold their pronoun":
    # Clause right after gadri alone stands inside sumti that it describes.
    var
      count_broken, count_corpora = 0
      texts = textsCorpora().mapIt(it[1])
    for _ in 1..TEXTS_RANDOM:
      var words = textRandom().text.splitWhitespace
      words.delete rand(words.high)
      texts.add words.join(" ")
      if not texts[^1].readText.is_read: inc count_broken
    for k, text in texts:
      let found = text.read
      checkpoint text
      for reference in found:
        if reference.kind != KindPronoun.Reflexive: continue
        for bytes in [reference.antecedent, reference.antecedent_near]:
          if bytes.isNone: continue
          let antecedent = bytes.get
          if text[antecedent].splitWhitespace.anyIt(it in ["poi", "noi"]) and
              text[antecedent].splitWhitespace[1] in ["poi", "noi"]:
            continue
          check reference.pronoun.b < antecedent.a or reference.pronoun.a > antecedent.b
      check (1..found.high).allIt(found[it-1].pronoun.b < found[it].pronoun.a)
      if k < texts.len - TEXTS_RANDOM: count_corpora += found.len
    checkpoint $(count_broken, count_corpora)
    check count_broken >= COUNT_BROKEN_LEAST
    check count_corpora >= COUNT_CORPORA_LEAST


  test "Bridi between ge and gi takes sumti before and after both, and none of other one":
    for (text, near) in [
      ("la .alis. ge klama gi citka lo vo'a plise", "la .alis"),
      ("la .alis. ge klama gi citka vau lo vo'a plise", "la .alis"),
      ("la .alis. lo vo'a plise ge citka gi prami", "la .alis"),
      ("la .alis. ge klama gi ge la .djan. cliva gi citka lo vo'a plise", "la .alis"),
      ("ge la .alis. klama gi la .djan. citka lo vo'a plise", "la .djan"),
      ("ge la .alis. klama gi citka lo vo'a plise", ""),
      ("ge la .alis. klama gi vo'a citka", ""),
      ("la .alis. djica lo nu ge la .djan. klama gi vo'a citka", "la .alis"),
      ("lo mamta be vo'e ge citka ti gi prami ta", "ti"),  # First of both that has place.
      ("la .alis. noi ge klama gi prami lo vo'a mamta cu melbi", "la .alis"),
    ]:
      checkpoint text
      check text.words == [near]


  test "Place counts past se, fa and be of description, and be of main selbri fills none":
    check "la .alis. se prami lo vo'a mamta".words == ["la .alis"]
    check "la .alis. viska la .djan. noi se nelci lo vo'a mamta".words == ["la .djan"]
    check "prami fe la .alis. fa la .djan. fi lo vo'a zdani".words == ["la .djan"]
    check "la .alis. viska lo mamta be vo'a".words == ["la .alis"]
    check "la .alis. nelci be la .djan. be'o vo'e".words == [""]


  test "Quotation hides bridi and clause around it, and parenthesis and remark hide neither":
    check "la .alis. cusku lu klama lo vo'a zdani li'u".words == [""]
    check "la .alis. cusku lu vo'a klama li'u".words == [""]
    check "la .alis. cusku lu do klama lo vo'a zdani li'u".wordsMain == ["do"]
    check "la .alis. cusku lu klama lo vo'a zdani li'u".wordsMain == [""]
    check "la .alis. viska lo gerku poi mi cusku lu mi nelci ke'a li'u".words == [""]
    check "la .alis. klama to lo vo'a zdani toi".words == ["la .alis"]
    check "la .alis. klama sei vo'a cusku".words == ["la .alis"]


  test "Sumti counts without soi that hangs from it, and pronoun in soi reads next bridi too":
    check "mi prami do soi vo'e".words == ["do"]
    check "mi prami lo gerku ku soi vo'e soi vo'a".words == ["lo gerku ku", "mi"]
    check "soi vo'a vo'e la .alis. prami la .djan.".words == ["la .alis", "la .djan"]
    check "mi klama .i soi vo'a se'u la .alis. prami la .djan.".words == ["la .alis"]
    check "mi klama soi vo'a".words == ["mi"]
    check "coi do soi vo'a".words == [""]
    check "mi klama do ti ta tu soi vo'o vo'u".words == ["ta", "tu"]  # Each of five places.


  test "Pronoun outside each bridi repeats nothing, save where soi holds it":
    check "vo'a .i la .alis. klama".words == [""]
    check "mi klama soi do .i vo'a .i la .alis. klama".words == [""]
    check "mi klama soi lu vo'a li'u .i do klama".words == [""]


  test "Search gives pronouns that caller asks for, in order of text, and none that su erases":
    const text = "la .alis. viska lo gerku poi vo'a nelci ke'a .i ri cu klama lo vo'a zdani"
    let nif = text.readTextMarked.toNif
    for (kinds, shown) in [
      ({KindPronoun.Reflexive}, @["vo'a", "vo'a"]), ({KindPronoun.Relativized}, @["ke'a"]),
      ({KindPronoun.Ri, KindPronoun.Reflexive}, @["vo'a", "ri", "vo'a"]),
      ({KindPronoun.Ri .. KindPronoun.Relativized}, @["vo'a", "ke'a", "ri", "vo'a"]),
    ]:
      check nif.references(kinds).mapIt(text[it.pronoun]) == shown
    check "la .alis. melbi vo'a su la .djan. prami vo'a".words == ["la .djan"]  # 19.13


  test "Clause is no part of sumti that it describes, so vo'a in it can repeat that sumti":
    for (text, near) in [
      ("la .alis. noi lo vo'a mamta cu melbi cu klama", "la .alis"),
      ("la .alis. .e la .djan. vu'o noi lo vo'a mamta cu melbi cu klama", "la .alis. .e la .djan"),
      ("la .alis. noi mi djica lo nu lo vo'a mamta cu melbi cu klama", "mi"),
      ("la .alis. noi lo vo'a mamta cu melbi zi'e noi lo vo'a bruna cu clani cu klama", "la .alis"),
      ("la .alis. djica lo nu lo poi lo vo'a mamta cu melbi ku'o gerku cu klama", "la .alis"),
      ("do viska lo mamta be la .alis. noi lo vo'a bruna cu melbi", "do"),
      ("ci lo gerku poi lo vo'a mamta cu melbi cu klama", ""),  # Quantifier holds more than sumti.
    ]:
      checkpoint text
      check text.words.deduplicate == [near]


  test "Main bridi gives its place, and next one inward does where that place holds pronoun":
    for (text, main, near) in [
      ("la .alis. djica lo nu la .djan. jinvi lo du'u mi prami vo'a", "la .alis", "mi"),
      ("jdima fa lo nu la .alis. prami lo vo'a mamta", "la .alis", "la .alis"),
      ("jdima fa lo nu la .alis. djica lo nu mi prami vo'a", "la .alis", "mi"),
      ("jdima fa lo nu djica lo nu mi prami vo'a", "", "mi"),  # Place that writer left out ends it.
      ("djica lo nu mi prami vo'a", "", "mi"),
      ("lo mamta be vo'a cu klama", "", ""),
      ("vo'a klama", "", ""),
    ]:
      checkpoint text
      check text.wordsMain == [main]
      check text.words == [near]


  test "Sumti counts without remark or parenthesis that hangs from it and holds pronoun":
    for text in ["la .alis. sei vo'a cusku se'u cu klama", "la .alis. to vo'a melbi toi cu klama",
        "la .alis. to mi klama soi vo'a toi cu klama"]:
      checkpoint text
      check text.wordsMain == ["la .alis"]
    check "lo gerku sei vo'a cusku se'u ku cu klama".wordsMain == ["lo gerku"]
    check "sei vo'a cusku se'u la .alis. klama".wordsMain == [""]  # Only `soi` reads next bridi.
    check "soi vo'a sei vo'a cusku se'u vo'e se'u la .alis. prami la .djan.".wordsMain ==
      ["la .alis", "", "la .djan"]


  test "Place that holds other vo'a is seen through, and two in circle name nothing":
    check "la .alis. djica lo nu vo'a prami vo'a".words == ["la .alis", "la .alis"]
    check "la .alis. djica lo nu vo'a .ui prami vo'a".words == ["la .alis", "la .alis"]
    check "la .alis. djica lo nu ba'e vo'a prami vo'a".words == ["la .alis", "la .alis"]
    check "lo gerku poi ke'a .ui prami vo'a cu melbi".words == ["lo gerku", "lo gerku"]
    check "lo prenu poi viska lo zdani poi ke'a xi re zbasu vo'a cu masno".words ==
      ["lo prenu", "lo prenu"]
    check "la .alis. nelci vo'a noi lo vo'a mamta cu melbi".words == ["la .alis", "la .alis"]
    check ("la .alis. " & "djica lo nu vo'a ".repeat(5) & "klama").words ==
      newSeqWith(5, "la .alis")
    check "vo'e prami vo'a".words == ["", ""]
    check "la .alis. djica lo nu lo mamta be vo'e cu prami vo'a".words == ["", "lo mamta be vo'e"]


  test "Clause gives whole sumti before it, or name around it":
    for (text, described) in [
      ("ci gerku ku poi mi viska ke'a cu blabi", "ci gerku ku"),
      ("ci lo gerku poi mi viska ke'a cu blabi", "lo gerku"),
      ("ci lo gerku ku poi mi viska ke'a cu blabi", "ci lo gerku ku"),
      ("la .alis. .e la .djan. vu'o poi mi viska ke'a cu blabi", "la .alis. .e la .djan"),
      ("mi .e la .djan. vu'o sei mi cusku poi mi viska ke'a cu blabi", "mi .e la .djan"),
      ("la .alis. .e la .djan. poi mi viska ke'a cu blabi", "la .djan"),
      ("lo mi poi mi viska ke'a ku'o zdani cu blabi", "mi"),
      ("lo mi gerku poi mi viska ke'a cu blabi", "lo mi gerku"),
      ("lo gerku pe mi zi'e poi mi viska ke'a cu blabi", "lo gerku"),
      ("lo ui gerku ui poi mi viska ke'a cu blabi", "lo ui gerku ui"),
      ("lo poi mi viska ke'a ku'o gerku cu blabi", "lo poi mi viska ke'a ku'o gerku"),
      ("la poi mi viska ke'a ku'o .alis. cu blabi", "la poi mi viska ke'a ku'o .alis"),
      ("doi .alis. poi mi viska ke'a ko klama", "alis"),
      ("doi poi mi viska ke'a ku'o .alis. ko klama", "poi mi viska ke'a ku'o .alis"),
      ("doi la .alis. poi mi viska ke'a ko klama", "la .alis"),
    ]:
      checkpoint text
      check text.words == [described]


  test "Ke'a counts clauses outward by its subscript, and past them gives nothing":
    const text = "lo gerku poi do viska lo mlatu poi mi dunda ke'a"
    for (subscript, described) in [("", "lo mlatu"), (" xi pa", "lo mlatu"), (" xi re", "lo gerku"),
        (" xi ci", ""), (" xi no", ""), (" xi ny", ""), (" xi re ro", "")]:
      checkpoint subscript
      check (text & subscript & " cu blabi").words == [described]
    check "lo gerku pe ke'a cu blabi".words == [""]
    check "lo gerku poi mi viska lo zdani be ke'a pe ke'a cu blabi".words ==
      ["lo gerku", "lo gerku"]
