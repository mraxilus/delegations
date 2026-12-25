## Replicate each `ri` and letter word that CLL 1.1 gives in example or states in text.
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
  COUNT_KOHA = 44  ## Count cmavo of KOhA but `ri`, in list of parser.


func example(number: string): string =
  ## Get text of example, its rows joined.
  for one in EXAMPLES_CLL:
    if one.number == number: return one.rows.join(" ")
  doAssert false, "Example should stand in CLL 1.1; got `" & number & "`."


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


func antecedentsSpoken(text: string, kind = KindSpeech.Syllable, at = 0): seq[string] =
  ## Give same words of text that comes from speech, where one word at least holds what was heard.
  var reading = text.readTextMarked
  let word = reading.occurrences[at].text
  reading.leaves = @[LeafSpeech(kind: kind, letters: word, start: text.find(word))]
  reading.leaves[0].finish = reading.leaves[0].start + word.len
  reading.toNif.references.words(text)



suite "Chapter 6":
  test "Example 6.57-59":
    check "6.57".example.antecedents == ["lo'i ratcu"]  # 6.57
    check "6.58".example.antecedents == ["lo ratcu"]  # 6.58
    check "6.59".example.antecedents == ["mi ce do", "mi ce do"]  # 6.59


  test "Example 6.61":
    let text = "6.61".example
    check text.antecedents == ["loi glare cidja"]  # 6.61
    check text.replace(" ra", " ri").antecedents == ["loi glare cidja", "la djein"]  # 6.10, on 6.61


  test "Example 6.85":
    check "6.85".example.antecedents == ["la frankfurt"]  # 6.85



suite "Chapter 7":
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



suite "Chapter 9":
  test "Example 9.39":
    check "9.39".example.antecedents == ["le spati"]  # 9.39



suite "Chapter 10":
  test "Example 10.94-95":
    check "10.95".example.antecedents == [""]  # 10.95, alone
    check ("10.94".example & " " & "10.95".example).antecedents == ["loi kanba rectu"]  # 10.95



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



suite "Internal: Uses in Records":
  test "Each ri of records of parser repeats sumti that count gives":
    var count = 0
    for use in USES:
      checkpoint use.place
      check use.text.readText.is_read
      check use.text.antecedents == use.antecedents
      count += use.antecedents.len
    check count == COUNT_USES
