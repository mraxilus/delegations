## Replicate tag reading of CLL chapters 3 and 4 against `tags.nim`, and hold laws CLL implies.
##   Spellings, tanru and scores are copied from CLL text, never from library output.
##   So suite checks reading rather than repeating it.
##   4.13 misstates V of `gerzda` as 3; total 5878 is right, and is what suite holds.
##   CLL lujvo given without rafsi split are marked split inferred.
##   Word no source holds is marked constructed.
##   Folding capitals and stripping commas are project's choice (`tags.nim` header).
##   Refusing rafsi of cmavo is Architect's brief.
##   So `Internal: ReadingTag` holds them.
##   CLL there is only source of word.
##   Tags form unbounded domain, so laws run two ways (Article IX.3).
##     They run over seeded random tags of one to four gismu, drawn from every gismu of list.
##     They run too over each entry of list exhaustively.
##   `tagger show` and `tagger find` print every tag through `$`.
##   So round trip runs again over seeded tags of one to six words, cmavo among them.
##   Reference for lowest score enumerates every rafsi 4.11 steps 1 and 2 allow, shared `brod`
##       included.
##   It keeps spellings that read back.
##   Rendering is held to their minimum.
##     Cost: at most `4^n` joins and readings per tag of `n` gismu.
##       Whole suite runs in 0.72 s to 0.74 s with `SAMPLES` and `SAMPLES_CMAVO` tags, debug build.
##       Those times are measured, five runs on Nim 2.4.4, 2026-12-26.
##   Longer tags, and tags holding cmavo, are held through each lujvo of list instead.
##     Form shown scores there no higher than listed one, which is no proof of lowest score.
##   Corpus does not cover yet: tags of seven words or more.
##   Nor does it yet cover lowest score of tags of five words or more or holding cmavo.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, random, sequtils, strutils, unittest]
from std/unicode import Rune, toUTF8, validateUtf8

import ricysoho

import ../../src/rictadni/[commands, tags]
import ../../src/rictadni/lists/gismu
from ../../src/rictadni/lists/lujvo as list_lujvo import LIST_LUJVO  # Parser has module `lujvo`.


const  #  Fix sample counts, floors and fixtures of laws of tags.
  SAMPLES = 1000  ## Count random tags laws draw, seeded.
  FLOOR_ROUND = 950
    ## Bound from below samples free of `brodi`, `brodo` and `brodu` before last gismu.
    ##   997 read at seed `0`; about one sample in three hundred holds one.
  FLOOR_LOWEST = 650
    ## Bound from below samples of two gismu or more, free of those, that lowest score law reads:
    ##   719 read at seed `0`; three quarters expected.
  FLOOR_LISTED = 3_700
    ## Bound from below lujvo of list that read as tag, which law of listed lujvo reads: 3797 of
    ##   3846.
  FLOOR_FINAL_CMAVO = 25
    ## Bound from below CVV and CCV rafsi of cmavo, which could end word, that final law reads: 30
    ##   of list.
  SAMPLES_CMAVO = 500
    ## Count random tags of one to `COUNT_WORDS_CMAVO_MAX` words, cmavo among them, that second
    ##   round trip law draws, seeded.
  COUNT_WORDS_CMAVO_MAX = 6
    ## Bound words of such tag, at which floors below were read.
    ##   Cost: law reaches no longer tag, though render grows linearly with its words
    ##     (PROVENANCE of `ricysoho`).
    ##   TODO: Widen past six words, and read floors below again.
  FLOOR_ROUND_CMAVO = 450
    ## Bound from below count of them free of `brodi`, `brodo` and `brodu` before last word: 473
    ##   read at seed `0`.
  FLOOR_CMAVO = 220  ## Bound from below count of them holding cmavo: 254 read at seed `0`.
  FLOOR_SHARED = 20
    ## Bound from below count of them holding `brodi`, `brodo` or `brodu` before last word: 27 read
    ##   at seed `0`.
  GISMU_STEM_SHARED = ["brodi", "brodo", "brodu"]
    ## Hold gismu holding no short rafsi, so only non-final rafsi is `brod`, which `broda` and
    ##   `brode` share.
  SPELLINGS_CLL = [
    "brivla", "brivalsi", "bridyvla", "bridyvalsi", "mampa'u", "soirsai", "sampli", "bralo'i",
    "zunlyjamfu", "zunlyjma", "zuljamfu", "zuljma", "mamtypatfu", "lerfyliste", "nancyprali",
    "prunyplipe", "vancysanmi", "cumfri", "klezba", "kixta'a", "sniju'o", "lerste", "patyta'a",
    "mudysiclu", "ro'inre'o", "rokre'o", "labmau", "gerzda", "gerzdani", "ge'uzda",
    "ge'urzdani", "gerkyzda", "gerkyzdani", "lotkle", "blokle", "lo'ikle", "lotlei", "blolei",
    "lo'irlei", "lojbangri", "lojbaugri", "lojbangygri", "logjybangri", "logjybaugri",
    "logjybangygri", "lojbangirzu", "lojbaugirzu", "lojbangygirzu", "logjybangirzu",
    "logjybaugirzu", "logjybangygirzu", "zbasai", "sairzbata'u", "zbazbasysarji",
  ]
    ## Hold every chapter 4 spelling suite quotes that reads as tag.
  SPELLINGS_CLL_REFUSED = [
    "patta'a", "mudsiclu", "ro'ire'o", "ro'irre'o", "nunynau", "nakykemcinctu",
  ]
    ## Hold every chapter 4 spelling suite quotes that reader refuses.
    ##   I.e. hyphens 4.6 forbids, or rafsi of cmavo, which brief forbids.

  #  Hold every gismu of list, by index; cmavo carrying rafsi left out.
  WORDS_GISMU = block:
    var words: seq[Word]
    for i, entry in LIST_GISMU:
      if entry.word.isGismu: words.add Word(i)
    words

  #  Hold every cmavo of list carrying rafsi, by index.
  WORDS_CMAVO = block:
    var words: seq[Word]
    for i, entry in LIST_GISMU:
      if not entry.word.isGismu: words.add Word(i)
    words
  CHARACTERS_FOREIGN = [
    "\u0080", "é", "ĉ", "ʼ", "߿", "ࠀ", "’", "日", "�",
    "￿", "\u{10000}", "\u{1D44E}", "\u{1F600}", "\u{10FFFF}",
  ]
    ## Hold characters outside letters, by bytes of UTF-8 each takes, Table 3-6 of Unicode Standard.
    ##   Two bytes: `é`, `ĉ`, modifier apostrophe, both ends of range.
    ##   Three bytes: curly apostrophe, ideograph, U+FFFD, both ends.
    ##   Four bytes: mathematical italic, emoji, both ends.
    ##   Structured corpus alone, never whole domain: `SAMPLES_FOREIGN` seeded draws read rest.
  SAMPLES_FOREIGN = 1000
    ## Count random draws past ASCII Letter law reads, seeded.
    ##   Bytes of UTF-8 are drawn first, two to four, then code point of that length.
    ##   So each row of Table 3-6 is read often.
  FLOOR_FOREIGN = 950
    ## Bound from below random draws that are scalar values, surrogates aside; 986 read at seed `0`.


func tanru(text: string): Tag =
  ## Read gismu joined by `+` as tag; suite writes listed gismu alone.
  text.readTanru.get


func tagRead(text: string): Option[Tag] =
  ## Read text as tag; `none` where refused.
  let reading = text.readTag
  if reading.is_tag: some(reading.tag) else: none(Tag)


func refusalRead(text: string): Option[(RefusalTag, string)] =
  ## Read refusal of text with its detail; `none` where text is tag.
  let reading = text.readTag
  if reading.is_tag: none((RefusalTag, string)) else: some((reading.refusal, reading.detail))


func scoreRead(text: string): Option[int] =
  ## Compute score of rafsi of text as reader splits them (4.12); `none` where refused.
  let reading = text.readTag
  if reading.is_tag: some(reading.pieces.score) else: none(int)


func spelled(pieces: openArray[Piece]): string =
  ## Write pieces back as letters, each hyphen after its rafsi.
  for piece in pieces: result.add piece.rafsi & LUT_LETTER_BY_HYPHEN[piece.hyphen]


func isOutcomeSame(a, b: ReadingTag): bool =
  ## Test readings agree in tag and pieces, or in refusal and detail; text aside.
  if a.is_tag != b.is_tag: return false
  if a.is_tag: a.tag == b.tag and a.pieces == b.pieces
  else: a.refusal == b.refusal and a.detail == b.detail


func isReadingSame(a, b: ReadingTag): bool =
  ## Test readings agree in text, and in outcome.
  a.text == b.text and isOutcomeSame(a, b)


func isStemShared(tag: Tag): bool =
  ## Test `$` must write shared `brod`: tag holds `brodi`, `brodo` or `brodu` before last gismu.
  for i in 0..<tag.words.high:
    if $tag.words[i] in GISMU_STEM_SHARED: return true
  false


func spellings(tag: Tag): seq[seq[string]] =
  ## List every rafsi sequence 4.11 steps 1 and 2 allow for tag of two gismu or more.
  ##   Candidates are short rafsi, 4-letter rafsi and gismu itself, each where its form stands.
  result = @[newSeq[string]()]
  for i, w in tag.words:
    let
      entry = w.entry
      forms_allowed = (if i == tag.words.high: FORMS_FINAL else: FORMS_SHORT + FORMS_UNREDUCED)
    var extended: seq[seq[string]]
    for chosen in result:
      for one in entry.rafsi & @[entry.word[0..3], entry.word]:
        if one.form.get in forms_allowed: extended.add chosen & one
    result = extended


proc drawTags(): seq[Tag] =
  ## Draw `SAMPLES` tags of one to four gismu, seeded, each gismu from every gismu of list.
  randomize(0)
  for _ in 1..SAMPLES:
    result.add Tag(words: newSeqWith(rand(1..4), WORDS_GISMU[rand(WORDS_GISMU.high)]))

let TAGS = drawTags()  ## Hold random tags every law reads, drawn once.


iterator tagsRandom(): lent Tag =
  ## Serve each random tag of pool, with no copy.
  for i in 0..<TAGS.len: yield TAGS[i]


proc drawTagsCmavo(): seq[Tag] =
  ## Draw `SAMPLES_CMAVO` tags of one to `COUNT_WORDS_CMAVO_MAX` words, seeded.
  ##   Last word is gismu.
  ##   Each word before it is cmavo one time in three.
  ##   Else it is `brodi`, `brodo` or `brodu` one time in twenty-five, else gismu.
  ##   Each is drawn from every word of its kind in list.
  randomize(0)
  for _ in 1..SAMPLES_CMAVO:
    let count = rand(1..COUNT_WORDS_CMAVO_MAX)
    var words = newSeqOfCap[Word](count)
    for i in 1..count:
      words.add(
        if i == count: WORDS_GISMU[rand(WORDS_GISMU.high)]
        elif rand(2) == 0: WORDS_CMAVO[rand(WORDS_CMAVO.high)]
        elif rand(24) == 0: GISMU_STEM_SHARED[rand(GISMU_STEM_SHARED.high)].word.get
        else: WORDS_GISMU[rand(WORDS_GISMU.high)]
      )
    result.add Tag(words: words)

let TAGS_CMAVO = drawTagsCmavo()  ## Hold random tags second round trip law reads, drawn once.


iterator tagsCmavo(): lent Tag =
  ## Serve each random tag of second pool, cmavo among its words, with no copy.
  for i in 0..<TAGS_CMAVO.len: yield TAGS_CMAVO[i]



suite "Chapter 3":
  test "Section 3.1":
    for c in char.low..char.high:  # 256 bytes; inner comma in 3.3, ends and capitals internal
      if c in ricysoho.LETTERS or c in {',', 'A'..'Z'}: continue
      check ("bri" & c & "vla").refusalRead == some((RefusalTag.Letter, $c))  # 3.1, alphabet


  test "Section 3.3":
    check "rohinreho".refusalRead ==
        some((RefusalTag.Letter, "h"))  # 3.3, no "h" for `'`; constructed
    check "kixtaha".refusalRead ==
        some((RefusalTag.Letter, "h"))  # 3.3, no "h" for `'`; constructed
    check "ro'i,n,re'o".tagRead == some(tanru("rokci+renro"))  # 3.3, comma never required
    check "bri.vla".refusalRead == some((RefusalTag.Letter, "."))  # 3.3, period makes two words
    for spelling in concat(@SPELLINGS_CLL, @SPELLINGS_CLL_REFUSED):  # each CLL spelling quoted
      let plain = spelling.readTag
      for i in 1..<spelling.len:  # every position inside word
        let (head, tail) = (spelling[0..<i], spelling[i .. ^1])
        check isReadingSame((head & "," & tail).readTag, plain)  # 3.3, never differ by comma alone
        check (head & "." & tail).refusalRead ==
            some((RefusalTag.Letter, "."))  # 3.3, period embedded in word makes two words



suite "Chapter 4":
  test "Section 4.5":
    for spelling in ["brivla", "brivalsi", "bridyvla", "bridyvalsi"]:
      check spelling.tagRead == some(tanru("bridi+valsi"))  # 4.5, four spellings, one lujvo
    check "mampa'u".tagRead == some(tanru("mamta+patfu"))  # 4.5, Example 5.7 from 5.4
    check "mampa'u".readTag.pieces.mapIt(it.rafsi) == @["mam", "pa'u"]  # 4.5, "mam-", "-pa'u"
    check "soirsai".tagRead == some(tanru("sonci+sanmi"))  # 4.5, Example 5.8
    check "soirsai".readTag.pieces.spelled == "soirsai"  # 4.5, Example 5.8, "r" between rafsi
    check "soirsai".readTag.pieces[0].hyphen == Hyphen.R  # 4.5, Example 5.8, additional "r"
    check "sampli".tagRead == some(tanru("skami+pilno"))  # 4.5, Example 5.5 from 5.1
    check "bralo'i".tagRead == some(tanru("barda+bloti"))  # 4.5, Example 5.6 from 5.2
    let (paternal, maternal) = (tanru("patfu+mamta"), tanru("mamta+patfu"))
    check ($paternal).tagRead == some(paternal)  # 4.5, rafsi attached in order of tanru
    check ($maternal).tagRead == some(maternal)  # 4.5, rafsi attached in order of tanru
    check $paternal != $maternal  # 4.5, first modifies second, so order is kept


  test "Section 4.6":
    for spelling in ["zunlyjamfu", "zunlyjma", "zuljamfu", "zuljma"]:
      check spelling.tagRead == some(tanru("zunle+jamfu"))  # 4.6, "legitimate and equivalent"
    check $tanru("zunle+jamfu") == "zuljma"  # 4.6, "zuljma" is preferred one
    for (spelling, text_tanru) in [
      ("mamtypatfu", "mamta+patfu"), ("lerfyliste", "lerfu+liste"),
      ("nancyprali", "nanca+prali"), ("prunyplipe", "pruni+plipe"),
      ("vancysanmi", "vanci+sanmi"),
    ]:
      let pieces = spelling.readTag.pieces
      check spelling.tagRead == some(tanru(text_tanru))  # 4.6, Example 6.1-5, unreduced
      check pieces.allIt(it.form in FORMS_UNREDUCED + FORMS_GISMU)  # 4.6, long rafsi alone
    for (spelling, text_tanru) in [
      ("cumfri", "cumki+lifri"), ("klezba", "klesi+zbasu"), ("kixta'a", "krixa+tavla"),
      ("sniju'o", "sinxa+djuno"), ("mampa'u", "mamta+patfu"), ("lerste", "lerfu+liste"),
    ]:
      let pieces = spelling.readTag.pieces
      check spelling.tagRead == some(tanru(text_tanru))  # 4.6, Example 6.6-11, fully reduced
      check pieces.allIt(it.form in FORMS_SHORT)  # 4.6, "made up solely of short rafsi"
    check "mamtypatfu".tagRead == "mampa'u".tagRead  # 4.6, Example 6.10 reduces 6.1
    check "lerfyliste".tagRead == "lerste".tagRead  # 4.6, Example 6.11 reduces 6.2
    check "patyta'a".tagRead == some(tanru("pante+tavla"))  # 4.6, "must be patyta'a"
    check "patta'a".refusalRead == some((RefusalTag.Hyphen, "patyta'a"))  # 4.6, "tt" impermissible
    check "mudysiclu".tagRead == some(tanru("mudri+siclu"))  # 4.6, "mudysiclu must be used"
    check "mudsiclu".refusalRead == some((RefusalTag.Hyphen, "mudysiclu"))  # 4.6, cannot form
    check "ro'inre'o".tagRead == some(tanru("rokci+renro"))  # 4.6, "n"-hyphen required
    check "rokre'o".tagRead == some(tanru("rokci+renro"))  # 4.6, same lujvo, no hyphen
    check "ro'ire'o".refusalRead == some((RefusalTag.Hyphen, "ro'inre'o"))  # 4.6, two cmavo
    check "ro'irre'o".refusalRead == some((RefusalTag.Hyphen, "ro'inre'o"))  # 4.6, "rr" double
    check "labmau".tagRead == some(tanru("blabi+zmadu"))  # 4.6, "whiter"; split inferred


  test "Section 4.12-13":
    for (spelling, value) in [
      ("gerzda", 5878), ("gerzdani", 7917), ("ge'uzda", 6367), ("ge'urzdani", 9506),
      ("gerkyzda", 8008), ("gerkyzdani", 10047),
    ]:
      check spelling.tagRead == some(tanru("gerku+zdani"))  # 4.13, six forms of one lujvo
      check spelling.scoreRead == some(value)  # 4.13, scores; V of `gerzda` misstated, 5878 kept
    check $tanru("gerku+zdani") == "gerzda"  # 4.13, "would probably appear ... gerzda"
    for (spelling, value) in [
      ("lotkle", 5878), ("blokle", 5858), ("lo'ikle", 6367), ("lotlei", 5867),
      ("blolei", 5847), ("lo'irlei", 7456),
    ]:
      let is_hyphenated = spelling.readTag.pieces.anyIt(it.hyphen != Hyphen.None)
      check spelling.tagRead == some(tanru("bloti+klesi"))  # 4.13, "all six forms are valid"
      check spelling.scoreRead == some(value)  # 4.13, scoring table of `bloti klesi`
      check is_hyphenated == (spelling == "lo'irlei")  # 4.13, "only lo'irlei requires hyphenation"
    check $tanru("bloti+klesi") == "blolei"  # 4.13, "blolei is preferred"
    for spelling in [
      "lojbangri", "lojbaugri", "lojbangygri", "logjybangri", "logjybaugri", "logjybangygri",
      "lojbangirzu", "lojbaugirzu", "lojbangygirzu", "logjybangirzu", "logjybaugirzu",
      "logjybangygirzu",
    ]:
      check spelling.tagRead == some(tanru("logji+bangu+girzu"))  # 4.13, 12 possibilities
      check spelling.readTag.pieces.allIt(it.form in FORMS_SHORT) ==
          (spelling in ["lojbangri", "lojbaugri"])  # 4.13, "only fully reduced lujvo forms"
    check "lojbangri".scoreRead == some(8827)  # 4.13, "8827 versus 8796"
    check "lojbaugri".scoreRead == some(8796)  # 4.13, "8827 versus 8796"
    check $tanru("logji+bangu+girzu") == "lojbaugri"  # 4.13, latter has lower score
    check "zbasai".scoreRead == some(5847)  # 4.12, Example 12.1
    check ["nun", "nau"].toPieces.spelled == "nunynau"  # 4.12, Example 12.2, "nun + y + nau"
    check lujvo.score(["nun", "nau"].toPieces) == 6967  # 4.12, Example 12.2
    check "sairzbata'u".scoreRead == some(10385)  # 4.12, Example 12.3
    check "zbazbasysarji".scoreRead == some(12976)  # 4.12, Example 12.4



suite "Internal: ReadingTag":
  test "Text holding nothing but spaces or commas is refused as Empty":
    for text in ["", "   ", "\t\n", ",", " , "]:
      check text.refusalRead == some((RefusalTag.Empty, ""))  # degenerate input, no detail
      check text.readTag.text == ""  # text as read, trimmed and stripped


  test "Character outside letters is refused as Letter, naming character":
    check "hello".refusalRead == some((RefusalTag.Letter, "h"))  # first offending; constructed
    check "bri vla".refusalRead == some((RefusalTag.Letter, " "))  # inner space never trimmed
    check "bwa".refusalRead == some((RefusalTag.Letter, "w"))  # `w` outside letters; constructed
    check "datni+vreji".refusalRead == some((RefusalTag.Letter, "+"))  # tanru is no spelling


  test "Character outside letters is named whole, so report of UTF-8 stays UTF-8":
    check "café".refusalRead ==
        some((RefusalTag.Letter, "é"))  # review finding logic-6, 2026-10-29: named byte `C3`
    check "ci’a".refusalRead ==
        some((RefusalTag.Letter, "’"))  # review finding logic-6, 2026-10-29: named byte `E2`
    for character in CHARACTERS_FOREIGN:  # 14 characters, both ends of each byte length
      for text in [character & "brivla", "bri" & character & "vla", "brivla" & character]:
        check text.refusalRead == some((RefusalTag.Letter, character))  # lead and continuation
        check text.readTag.explain.validateUtf8 == -1  # report well-formed, at each position
    randomize(0)
    var count_scalar = 0
    for _ in 1..SAMPLES_FOREIGN:  # `SAMPLES_FOREIGN` draws, seeded
      let code =
        case rand(2..4)
        of 2: rand(0x80..0x7FF)
        of 3: rand(0x800..0xFFFF)
        else: rand(0x10000..0x10FFFF)
      if code in 0xD800..0xDFFF: continue  # Surrogate is no scalar value.
      inc count_scalar
      let character = Rune(code).toUTF8
      for text in [character & "brivla", "bri" & character & "vla", "brivla" & character]:
        check text.refusalRead == some((RefusalTag.Letter, character))  # whole, at any plane
        check text.readTag.explain.validateUtf8 == -1  # report well-formed, at each position
    check count_scalar >= FLOOR_FOREIGN  # guard keeps most draws


  test "Cmavo alone, or lujvo ending in cmavo, is refused as Cmavo, naming it":
    check "se".refusalRead == some((RefusalTag.Cmavo, "se"))  # cmavo of list is no brivla
    check "zbadoi".refusalRead ==
        some((RefusalTag.Cmavo, "doi (do)"))  # 4.11 step 2, tanru ends in gismu; constructed
    check "zbadu'o".refusalRead ==
        some((RefusalTag.Cmavo, "du'o (du)"))  # 4.11 step 2, tanru ends in gismu; constructed


  test "Lujvo holding rafsi of cmavo is tag keeping cmavo, matched by its gismu":
    let
      se = "se".word.get
      ciska = "ciska".word.get
      selcia = "selci'a".tagRead
    check selcia == some(Tag(words: @[se, ciska]))  # Architect's ruling: `selci'a` tags
    check selcia.get.gismu == @[ciska]  # ruling: acts as `ciska` in search
    check not selcia.get.isGismuAlone  # tag keeps cmavo it converts with
    check selcia.get != Tag(words: @[ciska])  # `selci'a` and `ciska` are two tags
    check $selcia.get == "selci'a"  # 4.12, `sel` and `ci'a` score lowest; constructed word
    check "nunkla".tagRead.get.toTanru == "nu+klama"  # ruling; word of CLL 12.12
    check "nunynau".tagRead.get.toTanru == "nu+nanmu"  # ruling; CLL 4.12, Example 12.2
    let kem = "nakykemcinctu".tagRead
    check kem.get.toTanru == "nakni+ke+cinse+ctuca"  # 4.13, tanru `nakni ke cinse ctuca`
    check $kem.get == "nakykemcinctu"  # 4.13, shortest form, preferred by scoring


  test "Gismu shape outside list is refused as Unlisted, naming word":
    check "kukta".refusalRead == some((RefusalTag.Unlisted, "kukta"))  # unlisted; constructed
    check "gerkukta".refusalRead == some((RefusalTag.Unlisted, "kukta"))  # final; constructed


  test "Rafsi no list assigns is refused as Rafsi, naming rafsi":
    check "clozba".refusalRead == some((RefusalTag.Rafsi, "clo"))  # CCV of none; constructed
    check "kukfyzba".refusalRead ==
        some((RefusalTag.Rafsi, "kukf"))  # 4-letter of none; constructed


  test "Shared 4-letter rafsi is refused as Ambiguous, naming rafsi":
    check "brodyzba".refusalRead == some((RefusalTag.Ambiguous, "brod"))  # five share; constructed
    check "brodyprenu".refusalRead ==
        some((RefusalTag.Ambiguous, "brod"))  # five share; constructed
    check "rodzba".tagRead == some(tanru("broda+zbasu"))  # `rod` unshared; constructed


  test "Hyphen 4.11 does not give is refused as Hyphen, naming form 4.11 gives":
    check "patta'a".refusalRead == some((RefusalTag.Hyphen, "patyta'a"))  # missing `y`; CLL 4.6
    check "kitymatci".refusalRead ==
        some((RefusalTag.Hyphen, "kitmatci"))  # surplus `y`; constructed
    check "kicmatci".refusalRead ==
        some((RefusalTag.Hyphen, "kicymatci"))  # tosmabru `y`; constructed
    check "ro'ire'o".refusalRead == some((RefusalTag.Hyphen, "ro'inre'o"))  # missing `n`; CLL 4.6


  test "Text neither gismu nor lujvo by shape is refused as Shape":
    for text in ["lo", "xyz", "zba", "ge'u", "gerk", "brodrzba"]:  # `xyz`, `brodrzba` constructed
      check text.refusalRead == some((RefusalTag.Shape, ""))  # no rafsi split, no detail


  test "Text is trimmed, folded to lowercase, and stripped of commas":
    check "  Bri,Vla\t".readTag.text == "brivla"  # project choice (`tags.nim` header), each step
    check "  Bri,Vla\t".tagRead == "brivla".tagRead  # project choice, same tag after normalising
    check "ro'i,n,re'o".readTag.text == "ro'inre'o"  # project choice, comma removed before reading
    check ",brivla,".tagRead == "brivla".tagRead  # project choice, comma at either end stripped
    for spelling in concat(@SPELLINGS_CLL, @SPELLINGS_CLL_REFUSED):  # each CLL spelling quoted
      let plain = spelling.readTag
      for text in ["," & spelling, spelling & ",", "," & spelling & ","]:
        check isReadingSame(text.readTag, plain)  # project choice, comma at ends stripped too
    for c in 'A'..'Z':  # 26 capitals, exhaustive
      let (upper, lower) = ("bri" & c & "vla", "bri" & c.toLowerAscii & "vla")
      check isReadingSame(upper.readTag, lower.readTag)  # project choice, capitals fold
    check "BRIVLA".tagRead == some(tanru("bridi+valsi"))  # project choice, capitals fold
    check "brIvla".readTag.text == "brivla"  # project choice, text holds no capital


  test "Pieces spell text, hyphens included; gismu has none":
    for spelling in SPELLINGS_CLL:  # each CLL spelling quoted that reads, exhaustive
      let reading = spelling.readTag
      check reading.is_tag and reading.pieces.spelled == reading.text  # split, then spelled
    check "gerku".readTag.pieces.len == 0  # gismu read whole



suite "Internal: Laws":
  test "Rendered tag reads back as itself, shared brod aside":
    var count_round = 0
    for tag in tagsRandom():  # `SAMPLES` tags, seeded
      let text = $tag
      if tag.isStemShared:
        check text.refusalRead == some((RefusalTag.Ambiguous, "brod"))  # only rafsi `$` may write
        continue
      check text.tagRead == some(tag)  # round trip, rendering then reading
      check readTanru(tag.toTanru) == some(tag)  # round trip, tanru then reading
      inc count_round
    check count_round >= FLOOR_ROUND  # guard kept most samples
    for word in GISMU_STEM_SHARED:
      let tag = tanru(word & "+zbasu")
      check $tag == "brodyzba"  # `brod` alone stands before last gismu
      check ($tag).refusalRead == some((RefusalTag.Ambiguous, "brod"))  # cannot read back
      check ($tanru("zbasu+" & word)).tagRead == some(tanru("zbasu+" & word))  # final is whole


  test "Rendered tag of up to six words, cmavo among them, reads back as itself, brod aside":
    var (count_round, count_cmavo, count_shared) = (0, 0, 0)
    for tag in tagsCmavo():  # `SAMPLES_CMAVO` tags, seeded
      if tag.words.anyIt(it.kind == Kind.Cmavo): inc count_cmavo
      if tag.isStemShared:
        check ($tag).refusalRead == some((RefusalTag.Ambiguous, "brod"))  # only rafsi `$` may write
        inc count_shared
        continue
      check ($tag).tagRead == some(tag)  # 4.12, form reads back as tag; ruling: cmavo tags
      inc count_round
    check count_round >= FLOOR_ROUND_CMAVO  # guard kept most samples
    check count_cmavo >= FLOOR_CMAVO  # corpus holds cmavo often
    check count_shared >= FLOOR_SHARED  # corpus reaches `brod` often enough


  test "Every gismu renders and reads back in head and in final position":
    for w in WORDS_GISMU:  # 1342 gismu, exhaustive
      let
        head = Tag(words: @[w, "zdani".word.get])
        final = Tag(words: @["gerku".word.get, w])
      if $w in GISMU_STEM_SHARED:
        check ($head).refusalRead == some((RefusalTag.Ambiguous, "brod"))  # shared stem alone
      else:
        check ($head).tagRead == some(head)  # round trip, gismu first
      check ($final).tagRead == some(final)  # round trip, gismu last


  test "Every short rafsi of list reads as its word, before gismu and after":
    let zbasu = "zbasu".word.get
    for w in WORDS_GISMU:  # 1342 gismu, every short rafsi, exhaustive
      let (head, final) = (Tag(words: @[w, zbasu]), Tag(words: @[zbasu, w]))
      for one in w.entry.rafsi:
        check joinRafsi([one, "zbasu"]).tagRead == some(head)  # rafsi names one gismu (CLL 4.6)
        if one.form.get in FORMS_FINAL:
          check joinRafsi(["zba", one]).tagRead == some(final)  # rafsi names one gismu (CLL 4.6)
    var count_final_cmavo = 0
    for w in WORDS_CMAVO:  # 94 cmavo, every rafsi, exhaustive
      for one in w.entry.rafsi:
        check joinRafsi([one, "zbasu"]).tagRead ==
            some(Tag(words: @[w, zbasu]))  # ruling: rafsi of cmavo tags, before gismu (4.6)
        if one.form.get notin FORMS_FINAL: continue
        check joinRafsi(["zba", one]).refusalRead ==
            some((RefusalTag.Cmavo, one & " (" & $w & ")"))  # 4.11 step 2, tanru ends in gismu
        inc count_final_cmavo
    check count_final_cmavo >= FLOOR_FINAL_CMAVO  # guard reaches cmavo rafsi that end words


  test "Rendering scores lowest of every spelling that reads back":
    var count_lowest = 0
    for tag in tagsRandom():  # `SAMPLES` tags, seeded
      if tag.words.len < 2 or tag.isStemShared: continue
      var
        lowest = high(int)
        found_rendering = false
      for rafsi in tag.spellings:
        let text = joinRafsi(rafsi)
        if text.tagRead != some(tag): continue
        lowest = min(lowest, rafsi.toPieces.score)
        found_rendering = found_rendering or text == $tag
      check found_rendering  # rendering is one of spellings 4.11 allows
      check ($tag).scoreRead == some(lowest)  # minimum over spellings, ties free (CLL 4.12)
      inc count_lowest
    check count_lowest >= FLOOR_LOWEST  # guard kept most samples


  test "Every lujvo of list renders in form that scores no higher than its own":
    var count_listed = 0
    for entry in LIST_LUJVO:  # 3846 lujvo, exhaustive
      let reading = entry.word.readTag
      if not reading.is_tag: continue
      let rendered = ($reading.tag).readTag
      check rendered.is_tag and rendered.tag == reading.tag  # form shown stands for same words
      check rendered.pieces.score <= reading.pieces.score  # lowest score is preferred (CLL 4.12)
      inc count_listed
    check count_listed >= FLOOR_LISTED  # guard kept most lujvo


  test "Every gismu of list reads as itself, in any case":
    for w in WORDS_GISMU:  # 1342 gismu, exhaustive
      let text = $w
      check text.tagRead == some(Tag(words: @[w]))  # listed gismu is its own tag
      check text.toUpperAscii.tagRead == some(Tag(words: @[w]))  # capitals fold, project choice
      check $Tag(words: @[w]) == text  # gismu renders as itself
      check text.readTag.pieces.len == 0  # read whole, no rafsi


  test "Every cmavo of list is refused as Cmavo":
    for w in WORDS_CMAVO:  # 94 cmavo, exhaustive
      check ($w).refusalRead == some((RefusalTag.Cmavo, $w))  # cmavo named as itself
    check readTanru("se+cusku").get.toTanru == "se+cusku"  # ruling: tanru may hold cmavo
    check readTanru("cusku+se").isNone  # 4.11 step 2, tanru ends in gismu
    check readTanru("se").isNone  # cmavo alone is no tag
    check readTanru("datni++vreji").isNone  # empty part is no gismu


  test "Reading is idempotent":
    for tag in tagsRandom():  # `SAMPLES` tags, seeded
      let
        text = toUpperAscii($tag).replace("A", "A,")
        reading = text.readTag
      check isReadingSame(reading.text.readTag, reading)  # read text reads same again
      check reading.text.readTag.text == reading.text  # normalising fixes point
      check isReadingSame(reading, ($tag).readTag)  # capitals and commas change nothing
