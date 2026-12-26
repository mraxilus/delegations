## Hold laws of letter words, over texts whose referents test knows as it writes them.
##   Test draws sumti from list, each beside its name and its initials, and joins them with letters.
##     So it finds each answer by what it wrote, and reads no tree.
##   Its reading of rule is that of library: main word, and not first one (`PROVENANCE.md`).
##     Fault in that reading passes here; `test_antecedents.nim` holds examples of book.
##   Not covered: elided terminators, save in texts of forms.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, random, sequtils, strutils, unittest]

import ricysoho

import ../../dependencies/ricysoho/contributor/bangu/ricysoho/tests/suites/corpora
import ../../src/rickuhi


type  #  Define what test knows of text that it writes.
  Form = tuple[text, name, initials: string]
    ## Define one description: whole text, words that letters repeat, initials with main word last.

  Written = object  ## Define text so far, and what its letter words stand for.
    text: string
    names: seq[tuple[words: Slice[int], initials: string]]  ## Hold names, in order they begin.
    assigned: seq[tuple[letters: string, words: Slice[int]]]
    answers: seq[Option[Slice[int]]]  ## Hold answer to each string of letters, in order of text.
    count_named: int  ## Count answers that initials give.
    count_assigned: int  ## Count answers that `goi` gives.


const  #  List forms of sumti, and bounds of random texts.
  SEED = 918
  TEXTS_RANDOM = 600  ## Count random texts.
  SENTENCES = 8  ## Count sentences of each one.
  COUNT_NAMED_LEAST = 400  ## Require as many letters that initials answer; run gave 530.
  COUNT_ASSIGNED_LEAST = 120  ## Require as many letters that `goi` answers; run gave 164.
  COUNT_NOTHING_LEAST = 2000  ## Require as many letters that stand for nothing; run gave 3,152.
  COUNT_BROKEN_LEAST = 200  ## Require as many texts that no longer read; run gave 279.
  COUNT_CORPORA_LEAST = 70  ## Require as many letters in corpora; run gave 96.
  FORMS: seq[Form] = @[
    ("lo gerku ku", "lo gerku", "g"),
    ("le barda gerku ku", "le barda gerku", "bg"),
    ("la .alis.", "la .alis", "a"),
    ("la .stivn. .mark.", "la .stivn. .mark", "sm"),
    ("la cribe ku", "la cribe", "c"),
    ("ci mlatu ku", "ci mlatu", "m"),
    ("re lo xekri mlatu ku", "lo xekri mlatu", "xm"),
    ("lo ci mlatu ku", "lo ci mlatu", "m"),
    ("lo gerku poi blabi ku'o ku", "lo gerku", "g"),
    ("lo gerku ku poi blabi ku'o", "lo gerku", "g"),
    ("lo mi zdani ku", "lo mi zdani", "z"),
    ("lo mi poi blabi ku'o zdani ku", "lo mi poi blabi ku'o zdani", "z"),
    ("lo nanmu be mi be'o ku", "lo nanmu be mi be'o", "n"),
    ("lo ba'e zdani ku", "lo ba'e zdani", "z"),
    ("lo .ue melbi ui nixli ku", "lo .ue melbi ui nixli", "mn"),
    ("lo se na'e melbi be mi be'o tcadu ku", "lo se na'e melbi be mi be'o tcadu", "mt"),
    ("lo pu klama ku", "lo pu klama", "k"),
    ("lo fi'o cusku xatra ku", "lo fi'o cusku xatra", "x"),
    ("lo xatra co blanu ku", "lo xatra co blanu", "bx"),
    ("lo xatra co blanu barda ku", "lo xatra co blanu barda", "bbx"),
    ("lo blabi je xekri lanzu ku", "lo blabi je xekri lanzu", "bxl"),
    ("lo ke barda gerku ke'e zdani ku", "lo ke barda gerku ke'e zdani", "bgz"),
    ("lo gerku zei zdani ku", "lo gerku zei zdani", "g"),
    ("lo go'i ku", "lo go'i", "g"),
    ("lo gerku cei broda ku", "lo gerku cei broda", "g"),
    ("lo nu mi klama kei ku", "lo nu mi klama kei", "?"),
    ("lo melbi nu mi klama kei ku", "lo melbi nu mi klama kei", "m?"),
    ("lo me mi me'u ku", "lo me mi me'u", "?"),
    ("lo pa moi ku", "lo pa moi", "?"),
  ]
    ## List each shape of description that rules 110 to 152 of 21.1 give, with its name.
    ##   `?` stands for selbri that no letter spells.
  SUMTI_BARE = ["mi", "ko'a", "zo gerku", "li pa lo'o", "la'e di'u lu'u"]
    ## List sumti that letters never repeat, save by `goi`.
  INITIALS = "abcdfgklmnstxz"  ## List letters that random texts draw, some of which nothing bears.



#[ Reading ]#

func letters(initials: string): string =
  ## Write string of letter words that spells initials.
  for initial in initials: result.add (if initial == 'a': ".abu " else: initial & "y ")
  result.strip


func read(text: string): seq[Reference] =
  ## Find letter words of written text, and what they repeat.
  text.readTextMarked.toNif.references({KindPronoun.Letter})


func words(text: string): seq[string] =
  ## Give words that each string of letters repeats, in order; empty where it repeats nothing.
  text.read.mapIt(if it.antecedent.isSome: text[it.antecedent.get] else: "")


func repeated(text, letters: string): string =
  ## Give words that letters repeat right after text; empty where they repeat nothing.
  let
    whole = text & " .i " & letters & " blabi"
    found = whole.read[^1].antecedent
  if found.isSome: whole[found.get] else: ""



#[ Random Texts ]#

proc addName(written: var Written, form: Form) =
  ## Write description, and keep its name.
  let start = written.text.len + form.text.find(form.name)
  written.names.add (start ..< start + form.name.len, form.initials)
  written.text.add form.text


proc addLetters(written: var Written) =
  ## Write letter words, and keep what they stand for by assignment first, then by initials.
  let
    spelled = newSeqWith(1 + ord(rand(5) == 0), INITIALS.sample).join
    shown = spelled.letters
  written.text.add shown & " boi"
  for k in countdown(written.assigned.high, 0):
    if written.assigned[k].letters != shown: continue
    inc written.count_assigned
    written.answers.add some(written.assigned[k].words)
    return
  for k in countdown(written.names.high, 0):
    if not written.names[k].initials.endsWith(spelled): continue
    inc written.count_named
    written.answers.add some(written.names[k].words)
    return
  written.answers.add none(Slice[int])


proc addAssigned(written: var Written) =
  ## Write sumti that `goi` joins with letter word, on either side of it.
  ##   Bytes of name leave out pause after it.
  ##   Sumti that closes with clause takes no second one without `zi'e`, so none stands here.
  let
    letters = $INITIALS.sample
    form = FORMS.filterIt(not it.text.endsWith("ku'o")).sample
    start = written.text.len
  case rand(2)
  of 0:
    written.addName form
    written.text.add " goi " & letters.letters & " ge'u"
    written.assigned.add (letters.letters, start ..< start + form.text.strip(chars = {'.'}).len)
  of 1:
    written.text.add letters.letters & " boi goi "
    let inside = written.text.len
    written.addName form
    written.assigned.add (letters.letters, inside ..< inside + form.text.strip(chars = {'.'}).len)
    written.text.add " ge'u"
  else:
    let bare = SUMTI_BARE.sample
    written.text.add bare & " goi " & letters.letters & " ge'u"
    written.assigned.add (letters.letters, start ..< start + bare.len)
  written.answers.add some(written.assigned[^1].words)


proc addSumti(written: var Written) =
  ## Write random sumti.
  case rand(9)
  of 0..3: written.addName FORMS.sample
  of 4..7: written.addLetters
  of 8: written.addAssigned
  else: written.text.add SUMTI_BARE.sample


proc textRandom(): Written =
  ## Write random text, some of whose sentences stand in quotation.
  for k in 1..SENTENCES:
    let is_quoted = rand(3) == 0
    if k > 1: result.text.add [" .i ", " ni'o "].sample
    if is_quoted: result.text.add "la'e di'u lu'u cu se cusku lu "
    result.addSumti
    result.text.add " cu viska "
    result.addSumti
    result.text.add " vau"
    if is_quoted: result.text.add " li'u"



randomize(SEED)



suite "Internal: Name That Letters Spell":
  test "Last words of each form give letters, and no other words do":
    for form in FORMS:
      checkpoint form.text
      check (form.text & " blabi").readText.is_read
      for count in 1..form.initials.len:
        let spelled = form.initials[^count..^1]
        if '?' in spelled: continue
        check (form.text & " blabi").repeated(spelled.letters) == form.name
      for initial in INITIALS:
        if form.initials.endsWith(initial): continue
        check (form.text & " blabi").repeated(letters($initial)) == ""


  test "Description of event and of number bears no letter":
    for (text, letters) in [("lo nu mi klama cu xamgu", "ny"), ("lo me mi moi cu blabi", "my"),
        ("lo pa moi cu blabi", "py"), ("lo nu mi klama cu xamgu", "ky")]:
      check text.repeated(letters) == ""


  test "Name counts from its last word on, and free modifier adds no letter to it":
    check "lo mlatu my. nelci".words == ["lo mlatu"]
    check "lo gerku lo mlatu my. dunda".words == ["lo mlatu"]
    check "lo barda sei la .alis. cusku se'u gerku cu blabi .i bygy. melbi".words ==
      ["lo barda sei la .alis. cusku se'u gerku"]


  test "Name that begins last wins, outer one before its possessor or its argument":
    check "lo mlatu be lo barda mlatu be'o ku blabi".repeated("my") == "lo barda mlatu"
    check "lo lo mlatu ku mlatu cu blabi".repeated("my") == "lo mlatu"
    check "lo lo mlatu ku gerku cu blabi".repeated("gy") == "lo lo mlatu ku gerku"


  test "Clause can use name that it describes, and argument of name cannot":
    for (text, repeated) in [("lo mlatu poi my. blabi", "lo mlatu"),
        ("la .mark. noi my. blabi", "la .mark"), ("lo mlatu be my. be'o blabi", ""),
        ("lo my. mlatu cu blabi", ""), ("ci mlatu poi my. blabi", "ci mlatu")]:
      let found = text.read[0].antecedent
      checkpoint text
      check (if found.isSome: text[found.get] else: "") == repeated


  test "Letter word that spells no initial repeats nothing":
    const text = "lo denpa cu lidne lo slabu .i la .abu. cu xamgu .i lo ractu cu blabi"
    for letters in ["denpa bu", "slaka bu", "ry pa", "ry boi xi re", "ga'e ry", "tau ry",
        "tei ry foi", ".y'y", ".ubu"]:
      checkpoint letters
      check text.repeated(letters) == ""


  test "Emphasis, pause and indicator change nothing, and pronoun holds letter words alone":
    const text = "la .alis. cu tavla lo ractu .i "
    for (letters, shown, repeated) in [("ry", "ry", "lo ractu"), ("ba'e ry", "ry", "lo ractu"),
        ("ry ui nai", "ry", "lo ractu"), (".abu", "abu", "la .alis"), (".A bu", "A bu", "la .alis"),
        (".abu ui", "abu", "la .alis")]:
      let
        whole = text & letters & " cu cmila"
        found = whole.read
      checkpoint letters
      check found.mapIt(whole[it.pronoun]) == [shown]
      check found.mapIt(whole[it.antecedent.get]) == [repeated]



suite "Internal: Assignment to Letters":
  test "Random texts give each letter what they were written to give":
    var count_named, count_assigned, count_nothing = 0
    for _ in 1..TEXTS_RANDOM:
      let
        written = textRandom()
        found = written.text.read
      checkpoint written.text
      check written.text.readText.is_read
      check found.mapIt(it.antecedent) == written.answers
      count_named += written.count_named
      count_assigned += written.count_assigned
      count_nothing += written.answers.countIt(it.isNone)
    checkpoint $(count_named, count_assigned, count_nothing)
    check count_named >= COUNT_NAMED_LEAST
    check count_assigned >= COUNT_ASSIGNED_LEAST
    check count_nothing >= COUNT_NOTHING_LEAST


  test "Text that breaks, and text of corpora, give answers that stand before their letters":
    # Letters right before `goi` alone can stand before sumti that they repeat.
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
        let after = text[reference.pronoun.b + 1 .. ^1].multiReplace((".", " "), (" boi ", " "))
        if reference.antecedent.isNone or after.strip.startsWith("goi"): continue
        check reference.antecedent.get.b < reference.pronoun.a
      check (1..found.high).allIt(found[it-1].pronoun.b < found[it].pronoun.a)
      if k < texts.len - TEXTS_RANDOM: count_corpora += found.len
    checkpoint $(count_broken, count_corpora)
    check count_broken >= COUNT_BROKEN_LEAST
    check count_corpora >= COUNT_CORPORA_LEAST


  test "Assignment holds over nearer name, until later assignment":
    const text = "lo gerku goi my. ku cu viska lo mlatu"
    check text.repeated("my") == "lo gerku"
    check (text & " .i ko'a goi my. blabi").repeated("my") == "ko'a"
    check (text & " .i my. goi lo mlatu cu blabi").repeated("my") == "lo mlatu"


  test "Assignment reaches possessor, joined sumti and name in vocative":
    for (text, repeated) in [
      ("lo la .alis. goi dy. zdani cu blabi .i dy. melbi", "la .alis"),
      ("lo dy. goi la .alis. zdani cu blabi .i dy. melbi", "la .alis"),
      ("lo lo gerku ku goi dy. zdani cu blabi .i dy. melbi", "lo gerku ku"),
      ("lo gerku .e lo mlatu vu'o goi dy. cu blabi .i dy. melbi", "lo gerku .e lo mlatu"),
      ("coi la .alis. goi dy. .i dy. melbi", "la .alis"),
      ("lo gerku poi blabi zi'e goi dy. cu barda .i dy. melbi", "lo gerku"),
      ("lo gerku goi dy. zi'e poi blabi cu barda .i dy. melbi", "lo gerku"),
    ]:
      checkpoint text
      check text.words == [repeated, repeated]


  test "Assignment counts from its goi, and not from start of its sumti":
    check "la .djan. goi dy. cu klama .i lo dy. mensi goi dy. cu blabi .i dy. melbi".words ==
      ["la .djan", "la .djan", "lo dy. mensi", "lo dy. mensi"]
    check "la .djan. goi dy. cu klama .i lo dy. mensi ku goi dy. cu blabi".words ==
      ["la .djan", "la .djan", "lo dy. mensi ku"]
    check "lo gerku be lo mlatu goi dy. be'o goi dy. cu blabi .i dy. melbi".words ==
      ["lo mlatu", "lo gerku be lo mlatu goi dy. be'o", "lo gerku be lo mlatu goi dy. be'o"]
    check "la .alis. da'o goi dy. cu klama .i dy. melbi".words ==
      ["la .alis. da'o", "la .alis. da'o"]  # 19.3


  test "Pronoun beside goi gives sumti that it repeats, and none where it repeats nothing":
    const text = "la .alis. viska lo gerku .i "
    check (text & "gy. goi ny. blabi .i ny. cmila").words == ["lo gerku", "lo gerku", "lo gerku"]
    check (text & "ny. goi gy. blabi .i ny. cmila").words == ["lo gerku", "lo gerku", "lo gerku"]
    check (text & "ri goi ny. blabi .i ny. cmila").words == ["lo gerku", "lo gerku"]
    check (text & "ri xi re goi ny. blabi .i ny. cmila").words == ["la .alis", "la .alis"]
    check (text & "ny. goi ri blabi .i ny. cmila").words == ["lo gerku", "lo gerku"]
    check "ny. goi my. blabi .i ny. cmila".words == ["", "", ""]
    check "ri goi dy. melbi .i dy. cmila".words == ["", ""]


  test "Assignment takes digits, subscript and any other letter word":
    for letters in ["denpa bu", "my pa", "my boi xi re", "ga'e my"]:
      checkpoint letters
      let text = "lo gerku goi " & letters & " ge'u ku cu viska lo mlatu"
      check text.repeated(letters) == "lo gerku"
      check text.repeated("my") == "lo mlatu"


  test "Cancel ends assignment and keeps names, and no'i takes cancel back":
    # Rules are those of `ri`, whose suite holds each one (7.13, 19.3).
    const text = "lo gerku goi my. ku cu viska lo mlatu "
    for (mark, repeated) in [("ni'o", "lo gerku"), ("ni'o ni'o", "lo mlatu"),
        (".i da'o", "lo mlatu"), ("ni'o ni'o mi klama no'i no'i", "lo gerku"),
        (".i lu da'o mi klama li'u xamgu .i", "lo mlatu")]:
      checkpoint mark
      check (text & mark & " mi klama").repeated("my") == repeated
    check (text & "su mi klama").repeated("my") == ""  # 19.13
    check (text & "da'o su mi goi my. klama").repeated("my") == "mi"  # 19.13


  test "One ni'o cancels assignment in speech, and one no'i takes that back":
    for (mark, repeated) in [("ni'o", "lo mlatu"), (".i", "lo gerku"),
        ("ni'o mi klama no'i", "lo gerku")]:
      let text = "lo gerku goi my. ku cu viska lo mlatu " & mark & " mi klama .i my. blabi"
      var reading = text.readTextMarked
      reading.leaves = @[
        LeafSpeech(kind: KindSpeech.Syllable, letters: "lo", start: 0, finish: 2)
      ]
      checkpoint mark
      let found = reading.toNif.references({KindPronoun.Letter})[^1].antecedent
      check found.isSome and text[found.get] == repeated  # 19.3


  test "Other words of goi class assign nothing":
    for word in ["pe", "ne", "po", "po'e", "po'u", "no'u"]:
      check ("lo gerku " & word & " my. ku cu viska lo mlatu").repeated("my") == "lo mlatu"



suite "Internal: Kinds of Pronoun":
  test "Search gives ri alone by default, and both kinds in order of text":
    const text = "la .alis. viska lo mlatu .i my. klama ri .i .abu klama ri"
    let
      nif = text.readTextMarked.toNif
      both = nif.references({KindPronoun.Ri, KindPronoun.Letter})
    check nif.references.mapIt(it.kind) == [KindPronoun.Ri, KindPronoun.Ri]
    check both.mapIt(text[it.pronoun]) == ["my", "ri", "abu", "ri"]
    check both.filterIt(it.kind == KindPronoun.Ri) == nif.references
    check both.filterIt(it.kind == KindPronoun.Letter) == nif.references({KindPronoun.Letter})
    check nif.references({}).len == 0
