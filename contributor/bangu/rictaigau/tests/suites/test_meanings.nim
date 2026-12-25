## cipra lo du'u `tools/meanings.nim` tcidu le glico valsi .e le smuni vu'o pe ro valsi pe le liste
##   .i lo mupli linji cu fukpi lo stecmi pe `gismu.txt` .e `cmavo.txt` vu'o poi zvati le stuzi pe
##       vo'a
##   .i ji'a lo mupli linji cu fukpi ro tarmi be lo linji pe `lujvo.txt`
##   .i lo cipra pe le liste poi selpu'i cu na zukte va'o lo nu `lojban-common` na zvati gi'a na
##       mapti le stosni to `Article IX.9` toi
##
## ni'o `CLL` casnu no valsi liste datnyvei
##   .i se ki'u bo lo cmene be le vi cipra cu cfari fi `Internal:`

{.experimental: "strictFuncs".}

import std/[algorithm, options, os, sequtils, sets, strutils, tables, unittest]

import ricysoho/[layers, selmaho]
import ricysoho/lists/[cmavo, gismu]
from ricysoho/lujvo import splitLujvo
from ricysoho/names import namePlace

import ../../dependencies/ricysoho/contributor/bangu/ricysoho/tools/lists
import ../../src/browser/lessons
from ../../src/browser/editor import partsLujvo, placeModal, tense
import ../../tools/meanings


const  # lo klani .e lo mupli smuni
  COUNT_GISMU = 1436  ## lo klani be lo linji be le gimste poi selpu'i ku'o poi vasru lo lerfu
  COUNT_CMAVO = 1091  ## lo klani be lo linji be le ma'oste poi selpu'i ku'o poi vasru lo lerfu
  COUNT_COMPOUND = 493
    ## lo klani be lo linji be le ma'oste poi selpu'i ku'o poi skicu pa ma'orgunma .a pa jufpau
  DEFINITION_BAKFU = "x1 is a bundle/package/cluster/clump/pack [shape/form] containing x2, " &
      "held together by x3"
    ## le smuni be zo bakfu ne'i `gismu.txt` poi selpu'i
  DEFINITION_BACRU = "x1 utters verbally/says/phonates/speaks [vocally makes sound] x2"
    ## le smuni be zo bacru ne'i `gismu.txt`
  DEFINITION_A = "logical connective: sumti afterthought or"
    ## le smuni be zo .a ne'i `cmavo.txt`
  COUNT_LUJVO = 3816
    ## lo klani be lo valsi be le jvoste poi selpu'i ku'o poi se gunma lo lojbo lerfu po'o
  COUNT_GLOSSLESS = 14
    ## lo klani be lo valsi be le jvoste poi selpu'i ku'o poi ponse no glico valsi
  COUNT_PARTS_LOJBAN = 3049
    ## lo klani be lo lujvo pe le jvoste poi selpu'i ku'o poi lo jbovla cu pagbu ke'a
  COUNT_PARTS_SAME = 3023
    ## lo klani be lo lujvo be `COUNT_PARTS_LOJBAN` poi le rafsi cu sinxa le pagbu pe le jvoste
    ##   .i 26 lujvo cu ponse lo pagbu poi le jvoste na ciska ke'a mu'u zo mumcte to `#1415` toi
  COUNT_PARTS_ENGLISH = 767
    ## lo klani be lo lujvo pe le jvoste poi selpu'i ku'o poi lo glikikyvla cu pagbu ke'a
  COUNT_PARTS_ENGLISH_SPLIT = 765
    ## lo klani be lo lujvo be `COUNT_PARTS_ENGLISH` poi ro rafsi be ke'a cu sinxa pa valsi
    ##   .i re lujvo cu se fendi no rafsi mu'u `maicpukai` to `#1415` toi
  TEXT_FREE = "Stands outside the bridi. It calls someone, or adds a remark, an aside or a number."
    ## le glico selci'a pe lo linji pe `free` to `D1 a` pe `#1101` toi
  COUNT_BAI = 65  ## lo klani be lo cmavo be `BAI` ne'i `cmavo.txt`
  COUNT_BAI_NAMED = 63
    ## lo klani be lo cmavo be `BAI` poi le smuni be ke'a cu cmene pa stuzi poi ponse pa cmene
    ##   .i zo do'e cu cmene no brivla
    ##   .i zo tai cu cmene lu tamsmi li'u noi lujvo gi'e ponse no cmene pe `names.nim`
  MODALS_PLACELESS = ["do'e"]  ## lo cmavo be `BAI` poi le smuni be ke'a cu cmene no stuzi
  KINDS_OWN_RULED = ["zifre"]
    ## lo jbocme poi le liste cu vasru ke'a
    ##   .i ku'i le klesi cu pilno lo selci'a pe le papri to `D1 a` pe `#1101` toi
    ##   .i ki'u bo le smuni pe le liste cu skicu le valsi .enai lo linji
  LINES_LUJVO = [
    ("ba'armo'a:barna+morna:pattern of marks:$morna1 $morna2 $=barna1 $morna3 $barna2",
        "ba'armo'a", Meaning(gloss: "pattern of marks", parts: "barna+morna")),
    ("badgai#defend+cover: protective cover/ shield:$bandu1 $=gacri1 $bandu2 $=gacri1 $bandu3",
        "badgai", Meaning(gloss: "protective cover/ shield", parts: "defend+cover",
          is_english: true)),
    ("pevyso'aseltai#[figurative:]+egg+2nd-place-of+shape:egg-shaped:$tarmi2 $tarmi1",
        "pevyso'aseltai", Meaning(gloss: "egg-shaped",
          parts: "[figurative:]+egg+2nd-place-of+shape", is_english: true)),
    ("prulamdeicerni#past+adjacent+full-day+morning:yesterday morning (and not: this morning):" &
        "$cerni1 $=lamji1", "prulamdeicerni", Meaning(
          gloss: "yesterday morning (and not: this morning)",
          parts: "past+adjacent+full-day+morning", is_english: true)),
    ("ci'ersmitai#system+similar+shape:$tarmi1 $=simsa1 $tarmi2 $=simsa2 $ciste1 $=simsa3",
        "ci'ersmitai", Meaning(parts: "system+similar+shape", is_english: true)),
    ("jgeterjo'e#knot+3rd-place-of+joined", "jgeterjo'e",
        Meaning(parts: "knot+3rd-place-of+joined", is_english: true)),
    ("cimnalsra:foldi::cilmo+na'e+srasu foldi marsh", "cimnalsra",
        Meaning(parts: "cilmo+na'e+srasu foldi marsh")),
    ("jairtai:denmi:xance jgari+tarmi denmi xance:fist:$tarmi1 (omit $tarmi2 $=jgari3)",
        "jairtai", Meaning(gloss: "fist", parts: "xance jgari+tarmi denmi xance")),
    ("febjicla#boil+stir:roil:roil:$jicla1 $jicla2 $=febvi1", "febjicla",
        Meaning(gloss: "roil", parts: "boil+stir", is_english: true)),
  ]
    ## lo mupli linji pe ro tarmi pe `lujvo.txt` .e le valsi .e le smuni be ri
    ##   .i ro mupli linji cu fukpi pa linji pe `lujvo.txt` noi selpu'i
    ##   .i `:` poi zvati lo jbini be `[]` .a `()` cu fendi no datnypau
    ##   .i le pagbu cu du le datnypau poi vasru `+` gi'e lidne le glico valsi


func placed(fields: openArray[(int, string)]): string =
  ## pa linji poi ro selci'a cu zvati le stuzi poi le liste cu ciska ke'a
  ##   .i lo namcu pe le pamoi stuzi cu du li 1
  for (column, text) in fields:
    result.add ' '.repeat(column - 1 - result.len)
    result.add text


func separators(columns: openArray[(int, int)]): seq[int] =
  ## ro stuzi poi zvati lo jbini be re datnypau
  for (first, last) in columns[1 .. ^1]: result.add [first - 1, last + 1]


proc isInstalled(name, pin: string): bool =
  ## jdice lo du'u `lojban-common` cu zvati gi'e ponse lo liste poi mapti le stosni
  fileExists(getEnv(KEY_LISTS, DIRECTORY_LISTS) / name) and readSource(name).digest == pin


suite "Internal: Meanings of the wordlists":

  test "reader keeps gloss and definition of each line from their columns, header skipped":
    let
      gismu = "header\n" & placed([(2, "bacru"), (16, "ba'u"), (21, "utter"), (42, "'speak'"),
          (63, DEFINITION_BACRU), (161, "1h")])
      cmavo = "header\n" & placed([(1, ".a"), (12, "A"), (21, "sumti or"), (63, DEFINITION_A),
          (160, "(cf. ja, je)")])
      found = toMeanings(gismu, cmavo, "")
    check found.len == 2  # le sedli'i cu na se tcidu
    check found["bacru"] == Meaning(gloss: "utter", definition: DEFINITION_BACRU)
    # lo lerfu po'u denpa bu cu selvi'u
    check found["a"] == Meaning(gloss: "sumti or", definition: DEFINITION_A)


  test "line of compound of cmavo list gives no meaning, since parser reads each cmavo of it":
    let
      cmavo = "header\n" & placed([(1, ".a'anai"), (12, "UI*1"), (21, "disinterested"),
          (63, "attitudinal: interest - disinterest")]) & "\n" & placed([(1, "ca ma"),
          (12, "PU*"), (21, "when"), (63, "time question")]) & "\n" & placed([(1, ".a"),
          (12, "A"), (21, "sumti or"), (63, DEFINITION_A)])
      found = toMeanings("header\n", cmavo, "")
    check found.len == 1
    check "a'anai" notin found
    check "ca ma" notin found


  test "word in both lists takes meaning of cmavo list":
    let
      gismu = "header\n" & placed([(2, "ba"), (21, "gismu gloss"), (63, "gismu definition")])
      cmavo = "header\n" & placed([(1, "ba"), (12, "PU"), (21, "after"), (63, "after time")])
    check toMeanings(gismu, cmavo, "")["ba"] == Meaning(gloss: "after", definition: "after time")


  test "lujvo reader keeps word, gloss and parts of each shape of line, and skips line of phrase":
    for (line, word, meaning) in LINES_LUJVO:
      checkpoint line
      check line.toMeaningLujvo == some((word, meaning))
    check "datkypi'u gairki'e:datka+pimlu gacri+kicne:eiderdown [quilt]".toMeaningLujvo.isNone
    check ":barna+morna:pattern of marks:".toMeaningLujvo.isNone  # le valsi cu kunti


  test "lujvo takes first line that names it, and never meaning of gismu or cmavo list":
    let
      gismu = "header\n" & placed([(2, "barna"), (21, "mark"), (63, "x1 is a mark")])
      lujvo = ["xirno'i:xirma+nobli:knight, horse-riding noble:$nobli1 $nobli2",
          "xirno'i:xirma+nobli:knight:$nobli1 $nobli2", "barna:bar+na:not a lujvo:"].join("\n")
      found = toMeanings(gismu, "header\n", lujvo)
    check found["xirno'i"].gloss == "knight, horse-riding noble"
    check found["barna"] == Meaning(gloss: "mark", definition: "x1 is a mark")


  test "no character of any installed line falls between two fields that reader reads":
    for (name, pin, columns) in [("gismu.txt", DIGEST_GISMU, COLUMNS_GISMU),
        ("cmavo.txt", DIGEST_CMAVO, COLUMNS_CMAVO)]:
      if not isInstalled(name, pin):
        # `lojban-common` na zvati gi'a na ponse lo liste poi mapti le stosni
        #   .i lo minde po'u `head` cusku le nu na mapti
        skip()
        continue
      let lines = readSource(name).text.splitLines[1 .. ^1]
      for line in lines:
        for column in columns.separators:
          check line.len < column or line[column - 1] == ' '  # le stuzi cu kunti


  test "each gismu and each cmavo of parser lists takes gloss and definition":
    if not (isInstalled("gismu.txt", DIGEST_GISMU) and isInstalled("cmavo.txt", DIGEST_CMAVO)):
      # `lojban-common` na zvati gi'a na ponse lo liste poi mapti le stosni
      skip()
    else:
      let
        gismu = readSource("gismu.txt").text
        cmavo = readSource("cmavo.txt").text
        found = toMeanings(gismu, cmavo, "")
      check gismu.splitLines[1 .. ^1].countIt(it.strip.len > 0) == COUNT_GISMU
      check cmavo.splitLines[1 .. ^1].countIt(it.strip.len > 0) == COUNT_CMAVO
      check cmavo.splitLines[1 .. ^1].countIt('*' in it.field(12, 20)) == COUNT_COMPOUND
      check found["bakfu"] == Meaning(gloss: "bundle", definition: DEFINITION_BAKFU)
      for entry in LIST_GISMU:
        check found.hasKey(entry.word)  # ro gismu ponse lo smuni
        check found.getOrDefault(entry.word).gloss.len > 0
        check found.getOrDefault(entry.word).definition.len > 0
      for entry in LIST_CMAVO:
        check found.hasKey(entry.word)  # ro cmavo ponse lo smuni
        check found.getOrDefault(entry.word).gloss.len > 0
        check found.getOrDefault(entry.word).definition.len > 0


  test "kind named from lists takes name they hold, and own text one they lack or one ruled":
    if not (isInstalled("gismu.txt", DIGEST_GISMU) and isInstalled("cmavo.txt", DIGEST_CMAVO)):
      # `lojban-common` na zvati gi'a na ponse lo liste poi mapti le stosni
      skip()
    else:
      let found = toMeanings(readSource("gismu.txt").text, readSource("cmavo.txt").text, "")
      for lesson in LESSON_KIND:
        checkpoint lesson.lojban
        case lesson.basis
        of Basis.Name: check lesson.lojban in found  # le liste cu vasru le cmene
        of Basis.Own:
          # le liste cu vasru no cmene
          #   .ija `Architect` jdice lo nu le klesi cu pilno le selci'a pe le papri
          check lesson.lojban notin found or lesson.lojban in KINDS_OWN_RULED
          check lesson.english.len > 0 and lesson.text.len > 0
        of Basis.Marker: check lesson.english.len > 0


  test "only pu, ca and ba name a tense, and each BAI but do'e names a place of a brivla":
    if not isInstalled("cmavo.txt", DIGEST_CMAVO):
      # `lojban-common` na zvati gi'a na ponse lo liste poi mapti le stosni
      skip()
    else:
      let found = toMeanings("header\n", readSource("cmavo.txt").text, "")
      var tenses: seq[(string, string)]
      for word, meaning in found:
        let named = tense(meaning.definition)
        if named.isSome: tenses.add (word, named.get)
      check tenses.sorted == @[("ba", "future"), ("ca", "present"), ("pu", "past")]
      var (modals, named) = (0, 0)
      for entry in LIST_CMAVO:
        if entry.selmaho != Selmaho.Bai: continue
        let place = placeModal(found.getOrDefault(entry.word).definition)
        checkpoint entry.word
        check place.isSome == (entry.word notin MODALS_PLACELESS)
        inc modals
        if place.isSome and namePlace(place.get[0], place.get[1]).isSome: inc named
      check modals == COUNT_BAI
      check named == COUNT_BAI_NAMED


  test "each lujvo of installed list takes gloss from field after its parts, or none":
    if not isInstalled("lujvo.txt", DIGEST_LUJVO):
      # `lojban-common` na zvati gi'a na ponse lo liste poi mapti le stosni
      skip()
    else:
      var (words, glossless) = (0, 0)
      let found = toMeanings("header\n", "header\n", readSource("lujvo.txt").text)
      for line in readSource("lujvo.txt").text.splitLines:
        let read = line.toMeaningLujvo
        if read.isNone: continue
        let (word, meaning) = read.get
        checkpoint line
        check meaning.gloss.len == 0 or meaning.gloss in line.fieldsLujvo.mapIt(it.strip)
        check not meaning.gloss.startsWith('$')  # le stuzi be le datnypau cu na glico valsi
        check meaning.parts.len > 0
        # ro linji pe lo jbovla cu vasru pa datnypau poi vasru `+` gi'e ciska le pagbu
        check meaning.is_english or '+' in meaning.parts
        check found.hasKey(word)
      for meaning in found.values:
        inc words
        if meaning.gloss.len == 0: inc glossless
      check words == COUNT_LUJVO
      check glossless == COUNT_GLOSSLESS
      check found["prulamdei"] == Meaning(
          gloss: "yesterday, the immediately preceding day, the previous day",
          parts: "purci+lamji+djedi")


  test "each lujvo of installed list splits one way at most, into words that named counts give":
    if not isInstalled("lujvo.txt", DIGEST_LUJVO):
      # `lojban-common` na zvati gi'a na ponse lo liste poi mapti le stosni
      skip()
    else:
      var
        owners = initHashSet[string]()
        (lojban, same, english, split, ambiguous) = (0, 0, 0, 0, 0)
      for entry in LIST_GISMU: owners.incl entry.word  # ro valsi poi ponse lo rafsi
      for word, meaning in toMeanings("header\n", "header\n", readSource("lujvo.txt").text):
        let parts = partsLujvo(word)
        if splitLujvo(word).len > 1: inc ambiguous
        if meaning.is_english:
          inc english
          if parts.len > 0 and parts.allIt(it in owners): inc split
        else:
          inc lojban
          if parts == meaning.parts.split('+'): inc same
      checkpoint $lojban & " " & $same & " " & $english & " " & $split
      check ambiguous == 0  # `#1415`
      check lojban == COUNT_PARTS_LOJBAN  # `#1415`
      check same == COUNT_PARTS_SAME  # `#1415`
      check english == COUNT_PARTS_ENGLISH  # `#1415`
      check split == COUNT_PARTS_ENGLISH_SPLIT  # `#1415`


  test "each word that rafsi stands for takes gloss of one sense, which no bracket cuts":
    if not (isInstalled("gismu.txt", DIGEST_GISMU) and isInstalled("cmavo.txt", DIGEST_CMAVO)):
      # `lojban-common` na zvati gi'a na ponse lo liste poi mapti le stosni
      skip()
    else:
      # le selci'a be pa lujvo poi le liste na vasru ke'a cu jorne lo selci'a be lo pagbu
      #   .i `glossFirst` .e `cleaned` cu katna le jorne to `#1415D1 b` toi
      let found = toMeanings(readSource("gismu.txt").text, readSource("cmavo.txt").text, "")
      for entry in LIST_GISMU:
        checkpoint entry.word
        check not found.getOrDefault(entry.word).gloss.anyIt(it in {',', ';', '(', ')', '[', ']'})


  test "free bar keeps text of page in place of definition of zifre, as D1 a of #1101 rules":
    # le smuni be zo zifre pe le liste cu skicu le valsi gi'e skicu no linji
    check LESSON_KIND[Category.Free] ==
        Lesson(lojban: "zifre", english: "free", basis: Basis.Own, text: TEXT_FREE)
