## Hold English leading to gismu against `english.nim`: tokens, keywords, glosses and phrases.
##   CLL defines no English.
##   So every suite is internal and every test is named by behaviour (Article IX.10).
##   Comment on each check names law it holds.
##   Examples are lines of lists as committed (`cukta`, `ci'erkei`).
##   Laws run two ways (Article IX.3, STYLE.md §6).
##     They run exhaustively over every meaning, every gismu and every lujvo line.
##     They run too over pool of seeded meanings that iterator serves.
##       Each meaning of pool has its tokens shuffled.
##   Words of lujvo line come two ways: parts named, and word read.
##   For lojban notation, laws hold one way against other.
##   English notation names no word, so meaning comes from reader itself there.
##   Reader is held to keywords its parts write instead.
##   Corpus does not cover yet: phrases of three words or more, and English no list holds.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, options, random, sequtils, strutils, unittest]

import ricysoho

import ../../src/rictadni/[english, entries, tags]
import ../../src/rictadni/lists/[gismu, lujvo]


const  #  Fix sample counts, floors and fixtures of laws of English.
  SAMPLES = 500  ## Count random meanings phrase law draws from, seeded.
  FLOOR_PHRASE = 150
    ## Bound from below count of those holding two distinct tokens or more, that phrase law reads:
    ##   230 read at seed `0`; keyword and hint mostly hold one word, many glosses several.
  FLOOR_FOUND = 4700
    ## Bound from below meanings whose English holds token, that completeness law reads.
    ##   4815 of 4838 read; 23 keywords hold digits or function words alone.
  FLOOR_READ_LOJBAN = 2950
    ## Bound from below lines of lojban notation whose parts are listed words ending in gismu.
    ##   3038 of 3044 read; rest name compound cmavo or English, as `LUJVO_READ_ODD` pins.
  FLOOR_READ_ENGLISH = 740
    ## Bound from below lines of English notation whose word reads: 755 of 758 read.
  FLOOR_MEANINGS_CMAVO = 600
    ## Bound from below meanings whose tanru holds cmavo, which ruling admits: 653 of 5491 read.
  FLOOR_KEYWORD = 600
    ## Bound from below lines of English notation whose words carry keywords parts write.
    ##   Words carry them, case and hyphens aside.
    ##   631 of 755 that read.
    ##   Rest write phrase for cmavo (`2nd-place-of` for `se`), synonym (`old` for `slabu`), or
    ##       misspell.
    ##   Or they name gismu in lojban, or name rafsi of other gismu (`sakybasti` spells `sak` of
    ##       `sakci`).
    ##   Or they list other count of parts (`LUJVO_PARTS_ODD`).
  PIECES_ENGLISH = [
    "wind", "Wind", "WIND", "win", "dow", " ", "-", "'s", "é", "old", "ow", ", ", "7",
  ]
    ## Hold pieces that random English is joined from, so words meet, glue and break at each edge.
  TOKENS_ENGLISH = ["wind", "window", "win", "old", "windold", "ow"]
    ## Hold tokens sought there, some of them start, end or whole of others.
  FLOOR_HELD = 220
    ## Bound from below pairs of random English and token that hold, and pairs that do not; 285 and
    ##   2,715 read at seed `0`.
  ENDINGS_ADDED = ["s", "ed", "ing", "er", "est"]
    ## Hold endings of English that law of base forms adds to each word of lists.
  FORMS_ENGLISH = ["win", "wind", "window", "old", "box", "boxe", "fly", "flie", "man", "men"]
    ## Hold forms sought in random English, some of them base form of whole piece or of none.
  PIECES_FORMED = ["winds", "Window's", "windowing", "oldest", "boxes", "flies", "MEN", "wined"]
    ## Hold words with ending, which random English then holds beside `PIECES_ENGLISH`.
  FLOOR_FORMED = 250
    ## Bound from below pairs of random English and form that hold, and pairs that do not; 329 and
    ##   4,671 read at seed `0`.
  COUNT_BASES_MOST = 3  ## Count base forms of one word at most, since search tries each on index.
  LUJVO_PARTS_ODD = ["tolmipygau", "vikmau"]
    ## Hold lines of English notation whose parts and words differ in count; list data, not reader.
    ##   `tolmipygau` writes `secret` and `do` for `to'e`, `mipri` and `gasnu`.
    ##   `vikmau` writes `2nd-place-of`, `viscous` and `more` for `viknu` and `zmadu`.
  LUJVO_READ_ODD = ["dazmoipru", "mibma'o", "pavmoijbe", "zgijvexajmi"]
    ## Hold lines of lojban notation whose parts and word disagree on reading at all; list data.
    ##   `dazmoipru` and `pavmoijbe` name compound cmavo `da'amoi`, `pamoi`, which list lacks.
    ##   `mibma'o` names `me`, whose list rafsi is no `mib`; `zgijvexajmi` names English `and`.
  LUJVO_RAFSI_OLD = [
    "kamfe'idzeseltru", "kamnakydzeseltru", "mumcte", "mumdei", "mumdo'i", "mumvanbi",
    "narmitsi'u", "narselfendi", "nildicka'ukezyjdika", "xavdei", "xavdo'i", "xavycte",
    "xavyvanbi",
  ]
    ## Hold lines of lojban notation whose word reads as other words than parts name; list data.
    ##   `mum`, `xav`, `nar` name `re`, `na'e` where list gives them to `mu`, `xa`, `na`.
    ##   `kamfe'idzeseltru` and `kamnakydzeseltru` list two parts in other order than spelled.
    ##   `nildicka'ukezyjdika` spells `kez`, rafsi of `kei`, which parts leave out.
  FLOOR_PARTS_KEYWORDS = 600
    ## Bound from below lines of English notation whose parts are all keywords, which exact
    ##   law reads.
  LUJVO_KEYWORDS_ODD = ["natmyrgu'e", "tolmipygau"]
    ## Hold lines of English notation whose word reads as no tag of its keywords in order.
    ##   Parts of each are all keywords.
    ##   Fault lies in list data, not reader.
    ##   `natmyrgu'e` holds `r` after `natmy`, which fits no rafsi; `natmygu'e` would read.
    ##   `tolmipygau` holds `tol` of cmavo `to'e`, which its parts leave out.
  DIGITS = ["bi", "ci", "mu", "no", "pa", "re", "so", "vo", "xa", "ze"]
    ## Hold ten digits 4.6 counts, in order of list.


func tanru(text: string): seq[Word] =
  ## Read gismu joined by `+` as their words; suite writes listed gismu alone.
  text.readTanru.get.words


func intersection(a, b: seq[Meaning]): seq[Meaning] =
  ## Keep meanings of `a` that `b` holds, in order of `a`.
  a.filterIt(it in b)


func indexLujvo(word: string): int =
  ## Find line of lujvo list spelling `word`; suite names listed words alone.
  for i, entry in LIST_LUJVO:
    if entry.word == word: return i
  raise newException(KeyError, "Lujvo should be in `LIST_LUJVO`; got `" & word & "`.")


func normalEnglish(text: string): string =
  ## Fold English to lowercase, hyphen to space, so keyword and part of list compare.
  text.toLowerAscii.replace('-', ' ')


func constructKeywords(): seq[string] {.compileTime.} =
  ## Build keyword of every gismu of list, lowercase and sorted, for binary search.
  for entry in LIST_GISMU:
    if entry.word.isGismu: result.add entry.keyword.toLowerAscii
  result.sort

const KEYWORDS = constructKeywords()  ## Hold keyword of every gismu, lowercase, sorted.


func isKeyword(part: string): bool =
  ## Test English part equals keyword of some gismu, case aside.
  KEYWORDS.binarySearch(part.toLowerAscii) >= 0


proc drawMeanings(): seq[(Meaning, seq[string])] =
  ## Draw `SAMPLES` meanings, seeded, each with its distinct tokens shuffled.
  randomize(0)
  for _ in 1..SAMPLES:
    let meaning = MEANINGS[rand(MEANINGS.high)]
    var tokens = meaning.textEnglish.toTokens.deduplicate
    tokens.shuffle
    result.add (meaning, tokens)

let MEANINGS_SAMPLED = drawMeanings()  ## Hold random meanings phrase law reads, drawn once.


iterator meaningsRandom(): (lent Meaning, lent seq[string]) =
  ## Serve each random meaning of pool with its shuffled tokens, with no copy.
  for i in 0..<MEANINGS_SAMPLED.len: yield (MEANINGS_SAMPLED[i][0], MEANINGS_SAMPLED[i][1])



suite "Internal: English":
  test "Tokens are lowercase letters, split at every other character":
    check "Big-Book, KILO2byte".toTokens == @["big", "book", "kilo", "byte"]  # split and folded
    check "x1 is y".toTokens.len == 0  # one-letter tokens and function words dropped
    check "".toTokens.len == 0  # degenerate: no text, no token
    for meaning in MEANINGS:  # every meaning, exhaustive
      let
        text = meaning.textEnglish
        tokens = text.toTokens
      check tokens.allIt(it.len >= 2 and it.allIt(it in 'a'..'z'))  # letters, two or more
      check text.toUpperAscii.toTokens == tokens  # case never changes tokens
      check tokens.join(" ").toTokens == tokens  # idempotent


  test "English holds token exactly where it is one of tokens it splits into":
    # Search reads gloss in place by `isHolding`, and `toTokens` is its reference.
    randomize(0)
    var (count_held, count_lacking) = (0, 0)
    for _ in 1..SAMPLES:
      var english = ""
      for _ in 1..rand(1..6): english.add PIECES_ENGLISH.sample
      for token in TOKENS_ENGLISH:
        let is_held = token in english.toTokens
        check english.isHolding([token]) == is_held  # whole word, in any case, as reference splits
        check english.isHolding([token, "wind"]) == (is_held and "wind" in english.toTokens)
        if is_held: inc count_held else: inc count_lacking
    check count_held >= FLOOR_HELD and count_lacking >= FLOOR_HELD  # both answers often
    for meaning in MEANINGS:  # each text of lists, exhaustive
      check meaning.textEnglish.isHolding(meaning.textEnglish.toTokens)
    check "".isHolding(newSeq[string]()) and not "".isHolding(["wind"])  # ends of domain


  test "Base forms are what WordNet detaches, longest ending first":
    for (token, expected) in [
      ("files", @["file", "fil"]), ("volcanoes", @["volcanoe", "volcano"]),
      ("leaves", @["leaf", "leave", "leav"]), ("berries", @["berry", "berrie", "berri"]),
      ("boxes", @["box", "boxe"]), ("gases", @["gas", "gase"]), ("women", @["woman"]),
      ("churches", @["church", "churche"]), ("wishes", @["wish", "wishe"]),
      ("baked", @["bake", "bak"]), ("planting", @["plante", "plant"]),
      ("wider", @["wide", "wid"]), ("coldest", @["colde", "cold"]),
      ("goes", @["goe", "go"]), ("running", @["runne", "runn"]),  # cost: doubled letter stays
      ("mice", @[]), ("wind", @[]), ("s", @[]), ("as", @[]),  # nothing of word would be left
      ("quizzes", @["quizz", "quizze"]), ("studied", @["studie", "studi"]),  # cost: no `study`
      ("fors", @[]),  # function word leads nowhere
    ]:
      checkpoint token
      check token.bases == expected


  test "Each word of lists comes back from each of five endings, added as it stands":
    # It gives `studyed` and `boxs` too, which English does not write; table above holds its forms.
    var count = 0
    for meaning in MEANINGS:  # every meaning, exhaustive
      for token in meaning.textEnglish.toTokens:
        for ending in ENDINGS_ADDED:
          let formed = if token.endsWith('e') and ending[0] == 'e': token & ending[1 .. ^1]
            elif token.endsWith('e') and ending == "ing": token[0..^2] & ending
            else: token & ending
          check token in formed.bases and formed notin formed.bases
          check formed.bases.len <= COUNT_BASES_MOST
          inc count
    check count >= FLOOR_FOUND * ENDINGS_ADDED.len


  test "English holds form exactly where it is word of it, or base form of one":
    # Search reads gloss in place by `isHoldingForm`; `toTokens` and `bases` are its reference.
    randomize(0)
    let pieces = @PIECES_ENGLISH & @PIECES_FORMED
    var (count_held, count_lacking) = (0, 0)
    for _ in 1..SAMPLES:
      var english = ""
      for _ in 1..rand(1..6): english.add pieces.sample
      for form in FORMS_ENGLISH:
        let is_held = english.toTokens.anyIt(it == form or form in it.bases)
        check english.isHoldingForm(form) == is_held
        if is_held: inc count_held else: inc count_lacking
    check count_held >= FLOOR_FORMED and count_lacking >= FLOOR_FORMED  # both answers often
    for meaning in MEANINGS:  # each word of lists, exhaustive
      for token in meaning.textEnglish.toTokens:
        check meaning.textEnglish.isHoldingForm(token)
        for base in token.bases: check meaning.textEnglish.isHoldingForm(base)
    check not "".isHoldingForm("wind")


  test "Function words lead nowhere and never narrow phrase":
    for word in ["an", "and", "the", "of", "with", "something"]:
      check word.toTokens.len == 0  # function word dropped
      check word.meanings.len == 0  # function word alone finds nothing
    check "the".meanings.len == 0  # article leads nowhere
    check "the book".meanings == "book".meanings  # article never narrows phrase
    check "a book".meanings == "book".meanings  # one-letter token never narrows phrase


  test "Every function word is dropped, since list is sorted for binary search":
    # Regression: `english.nim` held `something` before `someone`.
    # So binary search missed `someone`, and `meanings` of it found 62.
    check WORDS_FUNCTION.isSorted  # binary search reads sorted list
    check "someone".toTokens.len == 0  # case as found: search missed it
    check "someone".meanings.len == 0  # case as found: it led to 62 meanings
    for word in WORDS_FUNCTION:  # every function word, exhaustive
      check word.toTokens.len == 0  # domain: each one dropped
    for meaning in MEANINGS:  # every meaning, exhaustive
      check meaning.textEnglish.toTokens.allIt(it notin WORDS_FUNCTION)  # domain: none indexed


  test "Keyword leads to its gismu":
    let
      cukta = "cukta".word.get
      keywords = "book".meanings.filterIt(it.origin == Origin.Keyword)
    check Meaning(words: @[cukta], origin: Origin.Keyword, entry: cukta.index) in
        "book".meanings  # keyword `book` of `cukta`
    check keywords.mapIt(it.words) == @[@[cukta]]  # one gismu carries keyword `book`


  test "Gloss of lojban notation leads to gismu its parts name":
    let found = "file".meanings.filterIt(it.words == tanru("datni+vreji"))
    check found.len == 1  # one line glosses `file` as `datni+vreji`
    check found[0].origin == Origin.Gloss  # gloss, not keyword
    check LIST_LUJVO[found[0].entry].notation == Notation.Lojban  # parts written as gismu
    check LIST_LUJVO[found[0].entry].parts == @["datni", "vreji"]  # parts name gismu found


  test "Gloss of English notation leads to gismu read from its word":
    let at = indexLujvo("ci'erkei")
    check LIST_LUJVO[at].notation == Notation.English  # parts are keywords, not gismu
    check LIST_LUJVO[at].parts == @["system", "play"]  # keywords of `ciste` and `kelci`
    check Meaning(words: tanru("ciste+kelci"), origin: Origin.Gloss, entry: at) in
        "game".meanings  # gloss `play a game` read through word `ci'erkei`


  test "Gloss leads to every gismu of its tanru, in order":
    let expected = @[tanru("kilto+skami+sorcu+gradu")]
    check "kilobyte".meanings.mapIt(it.words) == expected  # one gloss, four gismu of tanru


  test "Phrase finds intersection of its words, in any order and case":
    let (play, game) = ("play".meanings, "game".meanings)
    check play.len > 0 and game.len > 0  # each word alone finds meanings
    check "play game".meanings == intersection(play, game)  # conjunction of words
    check "play game".meanings.anyIt(it.words == tanru("ciste+kelci"))  # `ci'erkei` in both
    check "game play".meanings == "play game".meanings  # order of words free
    check "play play".meanings == play  # repeated word never narrows
    check "BOOK".meanings == "book".meanings  # case folded


  test "Phrase of words from one meaning finds it, as intersection of words":
    var count_phrase = 0
    for meaning, tokens in meaningsRandom():  # `SAMPLES` meanings, seeded
      if tokens.len < 2: continue
      let
        (first, second) = (tokens[0], tokens[1])
        phrase = first & " " & second
      check meaning in phrase.meanings  # meaning holds each word of phrase
      check phrase.meanings == intersection(first.meanings, second.meanings)  # conjunction
      check (second & " " & first).meanings == phrase.meanings  # order of words free
      check phrase.toUpperAscii.meanings == phrase.meanings  # case folded
      inc count_phrase
    check count_phrase >= FLOOR_PHRASE  # guard kept enough samples


  test "Every meaning is found by its own English":
    var count_found = 0
    for meaning in MEANINGS:  # every meaning, exhaustive
      let text = meaning.textEnglish
      if text.toTokens.len == 0:
        check meaning.origin != Origin.Gloss  # every gloss holds content word
        continue
      check meaning in text.meanings  # completeness: English found leads back
      inc count_found
    check count_found >= FLOOR_FOUND  # guard kept nearly every meaning


  test "Every meaning ends in gismu, and keyword and hint lead to own gismu":
    var count_cmavo = 0
    for meaning in MEANINGS:  # every meaning, exhaustive
      check meaning.words.len > 0  # meaning leads somewhere
      check meaning.words[^1].kind == Kind.Gismu  # tanru ends in gismu, as CLL 4.11 step 2 has
      if meaning.words.anyIt(it.kind == Kind.Cmavo): inc count_cmavo
      if meaning.origin != Origin.Gloss:
        check meaning.words == @[Word(meaning.entry)]  # keyword and hint lead to own gismu
    check count_cmavo >= FLOOR_MEANINGS_CMAVO  # ruling admits tanru holding cmavo


  test "Every gismu has keyword meaning, and hint meaning where list gives hint":
    var lut_keywords_by_entry, lut_hints_by_entry = newSeq[int](LIST_GISMU.len)
    for meaning in MEANINGS:
      case meaning.origin
      of Origin.Keyword: inc lut_keywords_by_entry[meaning.entry]
      of Origin.Hint: inc lut_hints_by_entry[meaning.entry]
      of Origin.Gloss: discard
    for i, entry in LIST_GISMU:  # every entry, exhaustive
      let is_gismu = Word(i).kind == Kind.Gismu
      check lut_keywords_by_entry[i] == ord(is_gismu)  # one keyword meaning per gismu
      check lut_hints_by_entry[i] == ord(is_gismu and entry.hint.len > 0)  # hint where given


  test "Gloss meanings are lujvo lines whose tanru reads, each once":
    let glosses = MEANINGS.filterIt(it.origin == Origin.Gloss)
    check glosses.len == LIST_LUJVO.countIt(it.wordsLujvo.len > 0)  # one per line read, no more
    for n in 1..<glosses.len:
      check glosses[n-1].entry < glosses[n].entry  # each line once, in list order
    for meaning in glosses:
      let entry = LIST_LUJVO[meaning.entry]
      check meaning.words == entry.wordsLujvo  # meaning is tanru line names
      if entry.word in LUJVO_RAFSI_OLD or entry.word in LUJVO_READ_ODD: continue
      let reading = entry.word.readTag
      check reading.is_tag and reading.tag.words == meaning.words  # reader agrees, faults aside


  test "wordsLujvo of lojban notation spells its parts, and agrees with reader":
    var
      count_read = 0
      odd_read, odd_rafsi: seq[string]
    for entry in LIST_LUJVO:  # every line, exhaustive
      if entry.notation != Notation.Lojban: continue
      let (words, reading) = (entry.wordsLujvo, entry.word.readTag)
      if (words.len > 0) != reading.is_tag: odd_read.add entry.word
      if words.len == 0: continue
      check words.mapIt($it) == entry.parts  # round trip: words found spell parts back
      if reading.is_tag and reading.tag.words != words: odd_rafsi.add entry.word
      inc count_read
    check odd_read == @LUJVO_READ_ODD  # parts read where word reads, faults pinned
    check odd_rafsi == @LUJVO_RAFSI_OLD  # reader splits word into parts, faults pinned
    check count_read >= FLOOR_READ_LOJBAN  # guard kept most lines


  test "wordsLujvo of English notation holds gismu whose keywords its parts write":
    var count_read, count_keyword = 0
    for line in LIST_LUJVO:  # every line, exhaustive
      if line.notation != Notation.English: continue
      let words = line.wordsLujvo
      if words.len == 0: continue
      check (words.len == line.parts.len) ==
          (line.word notin LUJVO_PARTS_ODD)  # one gismu per English part, list slips aside
      if words.mapIt(it.english.keyword.normalEnglish) == line.parts.mapIt(it.normalEnglish):
        inc count_keyword
      inc count_read
    check count_read >= FLOOR_READ_ENGLISH  # guard kept most lines
    check count_keyword >= FLOOR_KEYWORD  # reader finds gismu parts name by keyword


  test "Corpus in English notation reads as listed keywords":
    var
      count = 0
      failing: seq[string]
    for line in LIST_LUJVO:  # every line, exhaustive
      if line.notation != Notation.English or not line.parts.allIt(it.isKeyword): continue
      inc count
      let reading = line.word.readTag
      var is_read = reading.is_tag and reading.tag.words.len == line.parts.len
      if is_read:
        for i, found in reading.tag.words:
          is_read = is_read and cmpIgnoreCase(found.english.keyword, line.parts[i]) == 0
      if not is_read: failing.add line.word
    check count >= FLOOR_PARTS_KEYWORDS  # Article IX.3, guard leaves enough lines
    check failing.sorted == LUJVO_KEYWORDS_ODD.sorted  # law: tag holds keywords list writes


  test "Definitions name ten digits, as CLL 4.6 counts them":
    var digits: seq[string]
    for entry in LIST_GISMU:  # every entry, exhaustive
      if entry.definition.startsWith("digit/number: ") and entry.definition.endsWith(" (digit)"):
        digits.add entry.word
    check digits == DIGITS  # 4.6, "ten common numerical digits"
