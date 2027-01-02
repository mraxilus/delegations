## Replicate each pronoun of search that CLL 1.1 gives in example or states in text.
##   They are `ri`, letter words, `vo'a`-series, `ke'a` and `di'u`.
##   Suites take names of chapters, and tests names of examples.
##   Text of each example stands in suites of `ricysoho`, read here from clone of its pin.
##     So no example is copied here, and notice of book stays with that copy.
##   Translation that book prints beside each example decides its answer, and never this library.
##     Two examples keep answer of rule against their translation (`PROVENANCE.md`).
##       They are 19.47, with rule of 7.6, and first name of 17.24, with rule of 17.9.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, strutils, unittest]

import ricysoho

import ../../dependencies/ricysoho/contributor/bangu/ricysoho/src/ricysoho/lists/cmavo
import ../../dependencies/ricysoho/contributor/bangu/ricysoho/tests/cll/examples
import ../../src/rickuhi
import ./uses_records


const  #  List examples that tests cover, and count words.
  EXAMPLES_RI = [
    "6.57", "6.58", "6.59", "6.61", "6.85", "7.30", "7.33", "7.34", "7.36", "9.39", "10.95",
    "13.87", "13.88", "14.20", "19.11", "19.12", "19.46", "19.47",
  ]
    ## List each example of CLL 1.1 that holds `ri` as pronoun; tests below cover each one.
  EXAMPLES_LETTER = ["7.28", "17.22", "17.23", "17.24"]
    ## List each example of CLL 1.1 whose letter words repeat sumti; tests below cover each one.
    ##   Letter words of other examples repeat none, as their translations say.
  EXAMPLES_BRIDI = [
    "6.84", "6.89", "7.57", "7.58", "7.59", "7.60", "7.61", "7.62", "7.69", "7.70", "8.2", "8.3",
    "8.4", "8.5", "8.6", "8.19", "8.21", "8.39", "8.42", "8.56", "8.57", "8.67", "8.79", "8.82",
    "8.83", "10.37", "12.23", "12.24", "12.25",
  ]
    ## List each example of CLL 1.1 that holds `vo'a`-series or `ke'a`; tests below cover each one.
  EXAMPLES_UTTERANCE = [
    "2.52", "2.53", "6.88", "7.15", "7.19", "7.20", "10.111", "19.27", "19.28", "19.29",
  ]
    ## List each example of CLL 1.1 that holds `di'u`; tests below cover each one.
  COUNT_KOHA = 44  ## Count cmavo of KOhA but `ri`, in list of parser.


func rows(number: string): seq[string] =
  ## Get rows of example.
  for one in EXAMPLES_CLL:
    if one.number == number: return one.rows
  doAssert false, "Example should stand in CLL 1.1; got `" & number & "`."


func example(number: string): string = number.rows.join(" ")
  ## Get text of example, its rows joined.


func words(references: openArray[Reference], text: string): seq[string] =
  ## Give words of sumti that each `ri` of text repeats, in order; empty where it repeats none.
  for reference in references:
    result.add (
      if reference.antecedent.isSome: text[reference.antecedent.get]
      else: ""
    )


func antecedents(text: string): seq[string] =
  ## Give words of sumti that each `ri` of written text repeats.
  text.readTextMarked.toNif.references.words(text)


func antecedentsLetter(text: string): seq[string] =
  ## Give words of sumti that letter words of written text repeat, for each string of them.
  text.readTextMarked.toNif.references({KindPronoun.Letter}).words(text)


func antecedentsBridi(text: string): seq[string] =
  ## Give words of sumti that each `vo'a` of written text repeats by 7.8, and each `ke'a`.
  for reference in text.readTextMarked.toNif.references(
    {KindPronoun.Reflexive, KindPronoun.Relativized}
  ):
    let bytes = if reference.kind == KindPronoun.Reflexive: reference.antecedent_near
      else: reference.antecedent
    result.add if bytes.isSome: text[bytes.get] else: ""


func antecedentsUtterance(text: string): seq[string] =
  ## Give sentence that each `di'u` of written text repeats, with `la'e` before it where that stands
  ##     before pronoun.
  for reference in text.readTextMarked.toNif.references({KindPronoun.Utterance}):
    let words = [reference].words(text)[0]
    result.add (if reference.is_fact: "la'e " else: "") & words


func antecedentsMain(text: string): seq[string] =
  ## Give words of sumti that each `vo'a` repeats by list of words, i.e. from main bridi.
  text.readTextMarked.toNif.references({KindPronoun.Reflexive}).words(text)


func antecedentsSpoken(text: string, kind = KindSpeech.Syllable, at = 0): seq[string] =
  ## Give same words of text that comes from speech, where one word at least holds what was heard.
  var reading = text.readTextMarked
  let word = reading.occurrences[at].text
  reading.leaves = @[LeafSpeech(kind: kind, letters: word, start: text.find(word))]
  reading.leaves[0].finish = reading.leaves[0].start + word.len
  reading.toNif.references.words(text)



suite "Chapter 2":
  test "Example 2.50-53":
    const brackets = {"[": "", "]": ""}
    let
      said = "2.50".example.multiReplace(brackets)
      (words, fact) = ("2.52".example.multiReplace(brackets), "2.53".example.multiReplace(brackets))
    check [said, words].join(" .i ").antecedentsUtterance == [said]  # 2.52
    check [said, fact].join(" .i ").antecedentsUtterance == ["la'e " & said]  # 2.53
    check ("lu " & said & " li'u .i lu " & words & " li'u").antecedentsUtterance == [said]  # 2.52



suite "Chapter 6":
  test "Example 6.57-59":
    check "6.57".example.antecedents == ["lo'i ratcu"]  # 6.57
    check "6.58".example.antecedents == ["lo ratcu"]  # 6.58
    check "6.59".example.antecedents == ["mi ce do", "mi ce do"]  # 6.59


  test "Example 6.61":
    let text = "6.61".example
    check text.antecedents == ["loi glare cidja"]  # 6.61
    check text.replace(" ra", " ri").antecedents == ["loi glare cidja", "la djein"]  # 6.10, on 6.61


  test "Example 6.84":
    check "6.84".example.antecedentsBridi == ["le cribe"]  # 6.84


  test "Example 6.85":
    check "6.85".example.antecedents == ["la frankfurt"]  # 6.85


  test "Example 6.88":
    check "6.88".example.antecedentsUtterance == ["la'e li re su'i re du li vo"]  # 6.88


  test "Example 6.89":
    check "6.89".example.antecedentsBridi == ["le mlatu ku"]  # 6.89



suite "Chapter 7":
  test "Example 7.15":
    check "7.15".example.antecedentsUtterance == ["do na nelci loi mlatu"]  # 7.15


  test "Example 7.19-20, where la'e alone tells fact from words":
    check "7.19".example.antecedentsUtterance == ["la'e mi prami la djein"]  # 7.19
    check "7.20".example.antecedentsUtterance == ["mi prami la djein"]  # 7.20


  test "Example 7.30":
    check "7.30".example.antecedents == ["la .alis"]  # 7.30


  test "Example 7.28":
    check "7.28".example.antecedentsLetter == ["le gerku"]  # 7.28


  test "Example 7.32":
    check "mi prami ri".antecedents == [""]  # 7.6, on 7.32
    check "la .alis. cu viska mi .i ri melbi".antecedents == ["la .alis"]  # 7.6, on 7.32


  test "Letter words are ignored as KOhA words are":
    check "la .alis. viska .abu .i ri melbi".antecedents == ["la .alis"]  # 7.6
    check "la .alis. viska xy. boi ro .i ri melbi".antecedents == ["la .alis"]  # 7.6
    check "la .alis. viska me'o .abu .i ri lerfu".antecedents == ["me'o .abu"]  # 7.6


  test "Each other word of KOhA is ignored, save three of ti-series":
    var count = 0
    for entry in LIST_CMAVO:
      if entry.selmaho != Selmaho.Koha or entry.word == "ri": continue
      let kept = (if entry.word in ["ta", "ti", "tu"]: entry.word else: "la .alis")
      check ("la .alis. viska " & entry.word & " .i ri melbi").antecedents == [kept]  # 7.6
      inc count
    check count == COUNT_KOHA


  test "Word that ri ignores counts once quantifier or relative clause extends it":
    # 7.6 names words alone, and says nothing of sumti that holds more than such word.
    for sumti in ["re do", "mi noi melbi", "xy. noi melbi"]:
      check ("la .alis. viska " & sumti & " .i ri klama").antecedents == [sumti]  # 7.6


  test "Example 7.33":
    check "7.33".example.antecedents == ["le tricu", "le tricu"]  # 7.33


  test "Example 7.34":
    check "7.34".example.antecedents == ["lo forca", "lo smuci"]  # 7.34


  test "Subscript takes digits as words or numerals, and nothing else":
    let text = "lo smuci .i lo forca .i la rik. pilno ri xi "
    for (subscript, repeated) in [("pa", "la rik"), ("re", "lo forca"), ("ci", "lo smuci"),
        ("no pa", "la rik"), ("2", "lo forca"), ("vo", ""), ("pa no", ""), ("no", ""), ("ro", ""),
        ("9".repeat(30), ""),
        ("xy.", ""), ("re xi ci", "lo forca"), ("vei re ve'o", "")]:
      check (text & subscript).antecedents == [repeated]  # 7.6, on 7.34


  test "Example 7.36":
    check "7.36".example.antecedents == ["le zarci"]  # 7.36
    check ("7.36".example & " .i ri melbi").antecedents == ["le zarci", "ri goi ko'a"]  # 7.6


  test "Example 7.48, where search declines earlier quotation that book allows":
    # Book lets `ri` here repeat `le zarci`, since both quotations are close (`PROVENANCE.md`).
    let text = "7.48".example.replace("mi go'i", "ri klama")
    check text.antecedents == [""]  # 7.6, on 7.48


  test "Example 7.69-70":
    check "mi catlu lo mlatu poi zbasu ri lei slasi".antecedents == [""]  # 7.10, on 7.69
    check "la .alis. catlu lo mlatu poi ri zbasu lei slasi".antecedents == ["la .alis"]  # 7.10
    check "la .alis. catlu la mlatu. noi ri zbasu lei slasi".antecedents == ["la .alis"]  # 7.10
    # Book puts word that speaker can leave out in brackets, and parser reads those as `to'i`.
    check "7.69".example.antecedentsBridi == ["lo mlatu"]  # 7.69
    check "7.69".example.replace("[zo'e] ", "").antecedentsBridi == ["lo mlatu"]  # 7.69
    check "7.70".example.antecedentsBridi == ["lo mlatu"]  # 7.70
    check "7.70".example.multiReplace({"[": "", "]": ""}).antecedentsBridi == ["lo mlatu"]  # 7.70


  test "Example 7.57-62":
    # Each holds one bridi, so both rules give same words.
    check "7.57".example.antecedentsBridi == ["mi"]  # 7.57
    check "7.57".example.antecedentsMain == ["mi"]  # 7.57
    check "7.58".example.antecedentsBridi == ["le zarci"]  # 7.58
    check "7.58".example.antecedentsMain == ["le zarci"]  # 7.58
    check "7.59".example.antecedentsBridi == ["mi", "do"]  # 7.59
    check "7.59".example.antecedentsMain == ["mi", "do"]  # 7.59
    check "7.60".example.antecedentsBridi == ["mi"]  # 7.60
    check "7.60".example.antecedentsMain == ["mi"]  # 7.60
    check "7.61".rows[0].strip(chars = {' ', '-'}).antecedentsBridi == ["ti"]  # 7.61
    check "7.61".rows[0].strip(chars = {' ', '-'}).antecedentsMain == ["ti"]  # 7.61
    check "7.61".rows[1].antecedentsBridi == ["ti", "ta"]  # 7.61
    check "7.61".rows[1].antecedentsMain == ["ti", "ta"]  # 7.61
    check "7.61".rows[2].antecedentsBridi == ["ti", "ta"]  # 7.61
    check "7.61".rows[2].antecedentsMain == ["ti", "ta"]  # 7.61
    check "7.62".example.antecedentsBridi == ["ta"]  # 7.62
    check "7.62".example.antecedentsMain == ["ta"]  # 7.62


  test "Places of same bridi are those of nearest one, and list of words names main one":
    # List closes book, and says `vo'a` repeats 1st place of main bridi of its sentence.
    let text = "la .alis. djica lo nu la .djan. prami vo'a"
    check text.antecedentsBridi == ["la .djan"]  # 7.8
    check text.antecedentsMain == ["la .alis"]  # List of words, on `vo'a`.
    check text.replace("vo'a", "do vo'e").antecedentsBridi == ["do"]  # 7.8
    check "la .alis. djica lo nu mi prami vo'e".antecedentsMain == [""]  # Each place holds it.
    check "la .alis. djica lo nu mi dunda ti vo'e".antecedentsMain == ["ti"]  # Next one inward.


  test "Ke'a stands for sumti in relative clause alone, and in no event or description":
    check "mi djica lo nu ke'a klama".antecedentsBridi == [""]  # 7.10
    check "mi nelci lo mamta be ke'a".antecedentsBridi == [""]  # 7.10


  test "Possessor counts once its relative clause ends, and with that clause":
    for (sumti, relative) in [("la .alis.", "noi prami ri ku'o"), ("la .alis.", "pe ri ge'u"),
        ("ti", "poi ri melbi ku'o"), ("ri", "noi prami ri ku'o"), ("mi", "noi prami ri ku'o")]:
      let
        text = "la .djan. cu viska le " & sumti & " " & relative & " gerku"
        inside = (if sumti == "ri": @["la .djan", "la .djan"] else: @["la .djan"])
      check text.antecedents == inside  # 7.10
      check (text & " ku .i ri xi re klama").antecedents ==
        inside & (sumti & " " & relative)  # 7.6, 7.10
    check "mi viska le la .alis. noi prami ri ku'o gerku".antecedents == [""]  # 7.10


  test "Cancel leaves no pro-sumti with known referent":
    check "la .alis. klama .i da'o ri melbi".antecedents == [""]  # 7.13
    check "la .alis. da'o klama .i ri melbi".antecedents == [""]  # 7.13
    check "la .alis. klama da'o le zarci .i ri melbi".antecedents == ["le zarci"]  # 7.13
    check "la .alis. klama .i zo da'o valsi .i ri melbi".antecedents == ["zo da'o"]  # 7.13
    check "la .alis. klama .i zo mi da'o valsi .i ri melbi".antecedents == [""]  # 7.13
    for quoting in ["lo'u da'o le'u", "zoi gy. da'o .gy", "la'o gy. da'o .gy"]:
      check ("la .alis. klama .i mi cusku " & quoting & " .i ri melbi").antecedents ==
        [quoting]  # 7.13
    check "la .alis. da'o zei klama .i ri melbi".antecedents == ["la .alis"]  # 7.13
    check "la .alis. da'o zei klama da'o .i ri melbi".antecedents == [""]  # 7.13
    check "la .alis. cusku lu mi klama li'u da'o .i ri melbi".antecedents == [""]  # 7.13
    check "la .alis. cusku lu da'o ri klama li'u .i mi melbi ri".antecedents == ["", ""]  # 7.13
    check "la .alis. cusku lu da'o mi klama li'u .i ri melbi".antecedents ==
      ["lu da'o mi klama li'u"]  # 7.13
    check "la .alis. klama da'o si .i ri melbi".antecedents == ["la .alis"]  # 19.13



suite "Chapter 8":
  test "Example 8.2-6":
    for number in ["8.2", "8.3", "8.4"]:
      check number.example.antecedentsBridi == ["ti"]  # 8.2, 8.3, 8.4
    check "8.5".example.antecedentsBridi == ["tu"]  # 8.5
    check "8.6".example.multiReplace(("[", ""), ("]", "")).antecedentsBridi == ["ta"]  # 8.6


  test "Example 8.19 and 8.21":
    check "8.19".example.antecedentsBridi == ["le stizu"]  # 8.19
    check "8.21".example.antecedentsBridi == ["le stizu"]  # 8.21


  test "Example 8.39 and 8.42, whose clauses zi'e joins":
    check "8.39".example.antecedentsBridi == ["le gerku"]  # 8.39
    check "8.42".example.antecedentsBridi == ["le dembi"]  # 8.42


  test "Example 8.56-57, where ku closes name before clause or not":
    check "8.56".example.replace(" [ku]", "").antecedentsBridi == ["la nanmu"]  # 8.56
    check "8.57".example.antecedentsBridi == ["la nanmu ku"]  # 8.57


  test "Example 8.67":
    check "8.67".example.antecedentsBridi == ["lu mi klama le zarci li'u"]  # 8.67


  test "Example 8.79, whose clause stands before name in vocative":
    check "8.79".example.antecedentsBridi == ["poi mi zvati ke'a ku'o xirma"]  # 8.79


  test "Example 8.82-83":
    check "8.82".example.antecedentsBridi == ["le prenu", "le kumfa"]  # 8.82
    check "8.82".example.replace("xire", "xipa").antecedentsBridi ==
      ["le kumfa", "le kumfa"]  # 8.10, on 8.82
    check "8.83".example.antecedentsBridi == ["le prenu", "le kumfa"]  # 8.83



suite "Chapter 9":
  test "Example 9.39":
    check "9.39".example.antecedents == ["le spati"]  # 9.39



suite "Chapter 10":
  test "Example 10.37":
    check "10.37".example.antecedentsBridi == ["le verba"]  # 10.37


  test "Example 10.94-95":
    check "10.95".example.antecedents == [""]  # 10.95, alone
    check ("10.94".example & " " & "10.95".example).antecedents == ["loi kanba rectu"]  # 10.95


  test "Example 10.111":
    check "10.111".example.antecedentsUtterance == ["la'e le nanmu cu batci le gerku"]  # 10.111



suite "Chapter 12":
  test "Example 12.23-25":
    for number in ["12.23", "12.24", "12.25"]:
      check number.example.antecedentsBridi == ["la spat"]  # 12.23, 12.24, 12.25



suite "Chapter 13":
  test "Example 13.87-88":
    check "13.87".example.antecedents == ["le mi citno mensi"]  # 13.87
    check "13.88".example.antecedents == ["le mi citno mensi"]  # 13.88



suite "Chapter 14":
  test "Example 14.20":
    check "14.20".example.antecedents == ["le xarju"]  # 14.20



suite "Chapter 17":
  test "Example 17.21":
    check "17.21".example.antecedentsLetter == ["", ""]  # 17.21


  test "Example 17.22-23":
    check "17.22".example.antecedentsLetter == ["le gerku", "le gerku"]  # 17.22
    check "17.23".example.antecedentsLetter == ["le gerku"]  # 17.23


  test "Example 17.24, whose first letters take initial of English name and not of lojban one":
    let text = "17.24".example
    check text.antecedentsLetter == ["", "la .aleksandr. paliitc. kuzNIETsyf"]  # 17.24
    check text.replace("symyjy", "symydy").antecedentsLetter ==
      ["la stivn. mark. djonz", "la .aleksandr. paliitc. kuzNIETsyf"]  # 17.9, on 17.24


  test "Example 17.25-27":
    let named = "la .alis. la .bab. la .bil. la .tcarl. se cmene .i "
    check (named & "17.25".example).antecedentsLetter == ["la .alis", ""]  # 17.25
    check (named & "17.26".example.multiReplace(("[", ""), ("]", ""))).antecedentsLetter ==
      ["la .alis", "la .bil", ""]  # 17.26
    check "17.27".example.multiReplace(("[", ""), ("]", "")).antecedentsLetter == [""]  # 17.27


  test "Example 17.28-30, where me'o keeps letter word from being pronoun":
    check ("la .alis. klama .i " & "17.28".example).antecedentsLetter == ["la .alis"]  # 17.28
    check "17.29".example.antecedentsLetter.len == 0  # 17.29
    check "17.30".example.antecedentsLetter.len == 0  # 17.30



suite "Chapter 19":
  test "One ni'o keeps pro-sumti in writing, and two cancel them":
    check "la .alis. klama ni'o ri melbi".antecedents == ["la .alis"]  # 19.3
    check "la .alis. klama ni'o ni'o ri melbi".antecedents == [""]  # 19.3
    check "la .alis. klama ni'oni'oni'o ri melbi".antecedents == [""]  # 19.3


  test "One ni'o cancels pro-sumti in speech":
    const text = "la .alis. klama ni'o ri melbi"
    for kind in KindSpeech:
      for at in 0..5: check text.antecedentsSpoken(kind, at) == [""]  # 19.3
    check text.replace("ni'o", ".i").antecedentsSpoken == ["la .alis"]  # 19.3
    check "la .alis. klama ni'o ti melbi .i ri klama".antecedentsSpoken == ["ti"]  # 19.3
    check "la .alis. klama ni'o mi klama no'i ri melbi".antecedentsSpoken == ["la .alis"]  # 19.3
    check "ni'o la .alis. klama .i ri melbi".antecedentsSpoken == ["la .alis"]  # 19.3


  test "Each no'i resumes pro-sumti that ni'o dropped, one ni'o further back":
    for (topics, repeated) in [
      ("no'i", "la .alis"), ("no'i no'i", "la .alis"), ("ni'o no'i", "la .alis"),
      ("ni'o ni'o mi klama no'i", "la .alis"), ("ni'o ni'o mi klama no'i no'i", "la .alis"),
      ("ni'o ni'o ti klama no'i", "ti"), ("no'i ni'o ni'o", ""), ("ni'o ni'o no'i ni'o ni'o", ""),
      ("ni'o ni'o mi klama ni'o mi klama no'i", ""),
      ("ni'o ni'o mi klama ni'o mi klama no'i no'i", "la .alis"),
      ("ni'o ni'o ni'o mi klama no'i", ""), ("ni'o ni'o ni'o mi klama no'i no'i", "la .alis"),
      ("ni'o ni'o mi klama .i da'o mi klama no'i", ""),
    ]:
      checkpoint topics
      check ("la .alis. klama " & topics & " ri melbi").antecedents == [repeated]  # 19.3
    check "la .alis. klama ni'o ni'o mi cusku lu no'i ri melbi li'u".antecedents == [""]  # 7.6


  test "Example 19.11-12":
    check "19.11".example.antecedents == ["loi jdini"]  # 19.11
    check "19.12".example.antecedents == ["loi jdini"]  # 19.12


  test "Example 19.26-29":
    let said = "19.26".example
    for number in ["19.27", "19.28", "19.29"]:
      check number.example.antecedentsUtterance == ["la'e "]  # 19.27-29, alone
      check [said, number.example].join(" .i ").antecedentsUtterance == ["la'e " & said]  # 19.27-29


  test "Example 19.46":
    check "19.46".example.antecedents == ["le ninmu"]  # 19.46


  test "Example 19.47":
    # Book translates `ri` as Charlie, and 19.9 states it in prose, against count of 7.6.
    #   Search follows 7.6, as unapproved entry on errata page of CLL does (`PROVENANCE.md`).
    check "19.47".example.antecedents == ["lo'u le ninmu cu morsi le'u"]  # 7.6, on 19.47


  test "Erasure of whole text leaves no sumti before it":
    check "la .alis. klama su ri melbi".antecedents == [""]  # 19.13
    check "la .alis. klama ri su la djan. melbi .i ri klama".antecedents == ["la djan"]  # 19.13



suite "Internal: Spelling and Errors":
  test "Capital letters and commas change neither ri nor word that it skips":
    check "la .alis. viska MI .i RI melbi".antecedents == ["la .alis"]
    check "la .alis. viska m,i .i r,i melbi".antecedents == ["la .alis"]


  test "Sumti that text breaks off is no antecedent, and sumti around it are":
    check "mi viska le .i ri melbi".antecedents == [""]
    check "la .alis. viska le .i ri melbi".antecedents == ["la .alis"]
    check "la .alis. viska le ri".antecedents == ["la .alis"]


  test "Quotation whose text breaks some rule takes no name from words inside it":
    check "la .cmac. klama .i lu na tai mi cpacu li'u .i cy sipna".antecedentsLetter ==
      ["la .cmac"]
    check "la .cmac. klama .i lu cpacu pa pu cu li'u .i cy sipna".antecedentsLetter ==
      ["la .cmac"]



suite "Internal: Coverage of CLL":
  test "Each example of CLL 1.1 that holds ri as pronoun is replicated above":
    var numbers: seq[string]
    for one in EXAMPLES_CLL:
      if one.rows.join(" ").antecedents.len > 0: numbers.add one.number
    check numbers == EXAMPLES_RI


  test "Each example of CLL 1.1 whose letter words repeat sumti is replicated above":
    var numbers: seq[string]
    for one in EXAMPLES_CLL:
      if one.rows.join(" ").antecedentsLetter.join.len > 0: numbers.add one.number
    check numbers == EXAMPLES_LETTER


  test "Each example of CLL 1.1 that holds vo'a-series or ke'a is replicated above":
    var numbers: seq[string]
    for one in EXAMPLES_CLL:
      if one.rows.join(" ").antecedentsBridi.len > 0: numbers.add one.number
    check numbers == EXAMPLES_BRIDI


  test "Each example of CLL 1.1 that holds di'u is replicated above":
    var numbers: seq[string]
    for one in EXAMPLES_CLL:
      if one.rows.join(" ").antecedentsUtterance.len > 0: numbers.add one.number
    check numbers == EXAMPLES_UTTERANCE



suite "Internal: Uses in Records":
  test "Each ri of records of parser repeats sumti that count gives":
    var count = 0
    for use in USES:
      checkpoint use.place
      check use.text.readText.is_read
      check use.text.antecedents == use.antecedents
      count += use.antecedents.len
    check count == COUNT_USES
