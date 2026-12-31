## cipra lo cmene .e lo batke .e lo cmene be lo stuzi vu'o pe le papri pe lo nu ciska to
##     `editor.nim` toi
##   .i ro jbocme be pa stuzi cu se tcidu ta'i le genturfa'i gi'e zvati le stuzi poi ke'a cmene
##       ke'a to `CLL 9.4` toi

{.experimental: "strictFuncs".}

import std/[algorithm, options, random, sequtils, strutils, unittest]
from std/unicode import `$`, Rune, runeAt, runeLen, runeLenAt, runeSubStr

import ricysoho/[grammar, layers, places, prose, selmaho, terms]
from ricysoho/lists/cmavo import LIST_CMAVO
from ricysoho/lists/gismu import LIST_GISMU
from ricysoho/names import namePlace
from ricysoho/samples import SAMPLES, TEXT_TALE
from ricysoho/tanru import Reading, Refusal, readWord

from ../../dependencies/ricysoho/contributor/bangu/ricysoho/tests/suites/reader_prose import
    errorsMessage
import ../../src/browser/editor


type Shown = object  # pa selci'a be le calku
  ## pa selci'a poi pa prenu cu viska ke'a ne'i `pages/editor.html`
  text: string  ## le selci'a .a le selci'a be le ckaji poi pa prenu cu tcidu ke'a
  caption: string  ## le cmene pe `Caption` .a lo kunti selci'a
  is_named: bool  ## le dacti .a pa dacti poi vasru ri cu cusku le bangu be vo'a ta'i `lang`


const  # lo stodi pe le cipra pe le papri
  NAMES_KLAMA = ["le klama", "le se klama", "le te klama", "le ve klama", "le xe klama"]
    ## lo jbocme be ro stuzi be zo klama to `CLL 9.4` toi
  RESERVED = ["KeyB", "KeyD", "KeyE", "KeyF", "KeyH", "KeyS", "KeyT", "KeyV"]
    ## lo batke poi lo samtci poi jarco lo papri cu pilno ke'a sepi'o `Alt`
  RESERVED_CONTROL = ["KeyC", "KeyF", "KeyN", "KeyP", "KeyR", "KeyT", "KeyV", "KeyW", "KeyX",
      "KeyY", "KeyZ"]
    ## lo batke poi lo samtci .a lo nu ciska cu pilno ke'a sepi'o `Ctrl`
  FILLED_ENGLISH = "fills x1 of se klama, x2 of klama, the destination"
    ## le stuzi pe lu la bastn. li'u ne'i lu la bastn. cu se klama mi li'u to `CLL 9.18` toi
  FILLED_LOJBAN = "le pamoi stuzi be lu se klama li'u · le se klama"
    ## le stuzi pe lu la bastn. li'u ta'i la lojban.
  DIGITS_LOJBAN = ["no", "pa", "re", "ci", "vo", "mu", "xa", "ze", "bi", "so"]
    ## lo cmavo be `PA` pe ro lerfu pe `0` bi'o `9` to `CLL 18.2` toi
  PLACE_MOST = 12  ## lo traji stuzi .e lo traji namcu poi le cipra cu cipra ke'a
  NAMES = [none(string), some("destination")]  ## lo glico cmene poi le cipra cu cipra ke'a
  EXAMPLE_LEAD = "a word such as "  ## le selci'a poi lidne lo mupli be lo cmavo ne'i `examples`
  TEXT_PROBLEM = "lo mlatu cu cu klama"
    ## le selci'a pe le cimoi pixra pe le pixra be le papri
    ##   .i le gerna cu sisti bu'u le remoi valsi po'u zo cu
  COUNT_ORDER_MOST = 5
    ## lo traji klani be lo ju'agri poi le cipra cu cipra ro porsi be lo nu tcidu ke'a
  SEED_SCROLL = 1186  ## lo tsiju be lo cunso stuzi be lo valsi .e lo karda
  COUNT_SCROLL = 1000  ## lo klani be lo cunso stuzi poi le cipra cu cipra ke'a
  COUNT_SCROLLED_LEAST = 300
    ## lo traji cmalu klani be lo cunso stuzi poi le papri cu muvdu ke'a to `IX.3` toi
  GLOSSES_SPLIT = ["we, not you", "beef, steak, beefsteak", "carrier; waiter; porter (etc.)",
      "nursery; growth/colony of germs", "see", " big ", ""]
    ## lo glico selci'a pe `lujvo.txt` .e `cmavo.txt` .e `gismu.txt` poi ka'e vasru su'o re smuni
  DEFINITION_PU = "time tense relation/direction: did [selbri]; before/prior to [sumti]; " &
      "default past tense"
    ## le smuni be zo pu ne'i `cmavo.txt`
  DEFINITION_CA = "time tense relation/direction: is [selbri]; during/simultaneous with [sumti]; " &
      "present tense"
    ## le smuni be zo ca ne'i `cmavo.txt`
  DEFINITION_BA = "time tense relation/direction: will [selbri]; after [sumti]; " &
      "default future tense"
    ## le smuni be zo ba ne'i `cmavo.txt`
  SHELL = staticRead("../../pages/editor.html")  ## le calku be le papri
  README = staticRead("../../README.md")  ## le selci'a poi vasru le liste be ro papri
  NAME_PROJECT = "rictaigau"  ## le cmene be le selgu'a
  PATH_PICTURE = "pages/pictures/rictaigau.svg"  ## le pixra poi sinxa le papri ne'i pa karda
  SEPARATOR_PATH = " › "  ## le sinxa poi fendi le cmene pe le pluta
  LENGTH_PATH = 3  ## le klani be le cmene be le sorcu .e le klesi .e le selgu'a
  UNITS = ["> 4 ms", "4 ms"]  ## lo namcu .e le gradu be ri cu mintu ne'i ro bangu
  TAGS_VOID = ["br", "input", "link", "meta"]  ## lo dacti poi ponse no fanmo sinxa
  COUNT_SHOWN_LEAST = 85
    ## le traji cmalu klani be lo selci'a poi le cipra cu tcidu ke'a ne'i le calku to `IX.3` toi
  DEFINITION_ROI = "quantified tense; defaults to time tense"
    ## le smuni be zo roi ne'i `cmavo.txt` poi cmene no temci
    ##   .i le romoi pagbu be ri cu fanmo fi `tense` ji'a
  DEFINITION_TIHU = "tcika modal, 1st place (for letters)              " &
      "associated with time ... ; attach time stamp"
    ## le smuni be zo ti'u ne'i `cmavo.txt`
  DEFINITION_DOHE = "elliptical/unspecified modal"
    ## le smuni be zo do'e ne'i `cmavo.txt` poi cmene no brivla
  COUNT_ABSTRACTORS = 12
    ## lo klani be lo cmavo be `NU` ne'i `cmavo.txt` .e lo cmene poi le jatna cu cuxna ke'a
    ##     to `#1256` toi
  HEADS_CLL_8_82 = ["prenu", "zvati", "kumfa", "zbasu", "masno"]
    ## ro selbri pe lu le prenu poi zvati le kumfa poi ke'axire zbasu ke'a cu masno li'u
    ##     to `CLL 8.82` toi
  WORDS_SHORT = ["ba", "du", "ka", "me", "nu"]
    ## lo cmavo poi ponse lo stuzi gi'e se cfari lo gismu mu'u zo nu .e zo nupre
  SEED_LETTERS = 1303  ## lo tsiju be lo liste be lo selbri pe pa tricu
  SEED_UNITS = 1277  ## lo tsiju be lo selci'a poi le cipra cu kancu lo pagbu be ke'a pe `UTF-16`
  COUNT_UNITS = 500  ## lo klani be lo selci'a poi le cipra cu kancu lo pagbu be ke'a
  TEXTS_UNITS = ["", "mi", "ĉu", "a😀b", "\x80abc", "a\xF8\x88\x80\x80\x80b"]
    ## lo selci'a poi vasru lo lerfu be pa bivjetka .e lo lerfu be vo bivjetka
    ##   .i pa selci'a cu vasru pa bivjetka poi na cfari pa lerfu
  COUNT_LETTERS = 2000  ## lo klani be lo liste be lo selbri poi le cipra cu cipra ke'a
  COUNT_CLASHES_LEAST = 500
    ## jdice lo traji cmalu klani be lo liste poi vasru re selbri poi lo mintu lerfu cu cfari ke'a
    ##   .i se ki'u bo le cipra cu cipra lo nu jmina lo lerfu to `IX.3` toi
  COUNT_REPEATS_LEAST = 500
    ## jdice lo traji cmalu klani be lo liste poi vasru re selbri poi pa valsi cu ralju ke'a
  COUNT_PREFIXES_LEAST = 100
    ## jdice lo traji cmalu klani be lo liste poi vasru pa selbri poi pa drata selbri cu cfari ke'a
    ##   .i zo nu cu cfari zo nupre
  PARTS_LUJVO = [("banlanzu", @["bangu", "lanzu"]), ("selbangu", @["se", "bangu"]),
      ("xinjoiro'o", @["xindo", "joi", "ropno"]), ("ba'orzu'e", @["banro", "zukte"]),
      ("batkyci'a", @["batke", "ciska"])]
    ## lo lujvo .e lo valsi poi ro rafsi be ke'a cu sinxa ke'a to `#1415` toi
    ##   .i ro tarmi be lo rafsi .e ro lerjo'e cu zvati pa lujvo to `CLL 4.5` .e `CLL 4.6` toi
  WORDS_UNSPLIT = ["bangu", "lo", "coi", "spageti", "djan", ""]
    ## lo valsi poi na lujvo gi'e se fendi no rafsi
  RULES_WAITED = ["sentence", "bridi-tail", "sumti", "selbri", "relative-clause", "linkargs", "tag",
      "quantifier", "free", "sumti-tail"]
    ## pa javni ro klesi poi pa javni ka'e cfari ke'a .e pa javni poi no klesi cu mapti ke'a
  PARAGRAPHS_TEXT = [("", newSeq[Slice[int]]()), ("mi klama", @[0..7]), ("a\nb", @[0..2]),
      ("a\n\nb", @[0..0, 3..3]), ("a\n \t\nb", @[0..0, 5..5]),
      ("\n\na\n\n\n\nb\n\n", @[2..2, 7..7]), (" a\r\n\r\nb ", @[0..2, 6..7]),
      ("\n \n", newSeq[Slice[int]]())]
    ## lo selci'a .e lo stuzi be ro ju'agri be ke'a to `#1277D4` toi
    ##   .i pa linji poi vasru lo kunti lerfu po'o cu fendi lo ju'agri
    ##   .i pa linji poi kunti ja vasru lo kunti lerfu po'o cu cmima no ju'agri


func readOrdinal(text: string): Option[int] =
  ## le namcu pe le cmavo be `MOI` poi lidne zo stuzi ne'i `text`
  ##   .i dunda no da va'o lo nu `text` cu vasru no cmavo be `MOI`
  let at = text.find("moi stuzi")
  if at < 0: return none(int)
  var
    words = text[0 ..< at].splitWhitespace[^1]
    number = 0
  while words.len >= 2:
    let digit = DIGITS_LOJBAN.find(words[0 ..< 2])
    if digit < 0: return none(int)
    number = number * 10 + digit
    words = words[2 .. ^1]
  if words.len == 0: some(number) else: none(int)


func shownWords(shell: string): seq[Shown] =
  ## ro selci'a be le calku poi vasru su'o valsi
  ##   .i ti tcidu ro sinxa pa roi ta'i le porsi
  ##   .i pa namcu .e pa sinxa cu na valsi
  ##   .i `@WORKS@` .e ro simsa cu na valsi ki'u lo nu le minde cu basti ri
  func attribute(tag, name: string): string =
    ## le selci'a be le ckaji `name` .a lo kunti selci'a
    let at = tag.find(" " & name & "=\"")
    if at < 0: return ""
    let start = at + name.len + 3
    tag[start ..< tag.find('"', start)]

  func worded(text: string): string =
    ## `text` ta'i lo nu pa kunti lerfu po'o cu fendi re valsi
    ##   .i `&mdash;` .e ro simsa cu cliva
    var plain = text
    while true:
      let at = plain.find('&')
      if at < 0: break
      plain = plain[0 ..< at] & plain[plain.find(';', at) + 1 .. ^1]
    plain.splitWhitespace.join(" ")

  # pa prenu cu viska no lertai .e no samtci .e no pinka
  var body = shell
  for (opening, ending) in [("<!--", "-->"), ("<style", "</style>"), ("<script", "</script>")]:
    while opening in body:
      let at = body.find(opening)
      body = body[0 ..< at] & body[body.find(ending, at) + ending.len .. ^1]
  var
    open: seq[tuple[name, caption: string, is_named: bool]]
    at = 0
  while at < body.len:
    if body[at] != '<':
      let
        ending = if '<' in body[at .. ^1]: body.find('<', at) else: body.len
        text = body[at ..< ending].worded
      if open.len > 0 and open[^1].name != "kbd" and text notin UNITS and
          not text.startsWith("@") and text.anyIt(it in Letters):
        result.add Shown(text: text, caption: open[^1].caption,
            is_named: open.anyIt(it.is_named))
      at = ending
      continue
    let
      ending = body.find('>', at)
      tag = body[at + 1 ..< ending].splitWhitespace.join(" ")
      name = tag.split(' ')[0]
    at = ending + 1
    if name.startsWith("/"):
      while open.len > 0 and open.pop.name != name[1 .. ^1]: discard
      continue
    # `.page` cu vasru ro drata gi'e na jdice le bangu be pa pagbu
    let is_named = tag.attribute("lang").len > 0 and "page" notin tag.attribute("class").split(' ')
    for (shown, caption) in [("aria-label", "data-label"), ("placeholder", "data-hint"),
        ("title", "")]:
      if tag.attribute(shown).len == 0: continue
      result.add Shown(text: tag.attribute(shown), caption: tag.attribute(caption),
          is_named: false)
    if name in TAGS_VOID or tag.endsWith("/"): continue
    open.add (name, tag.attribute("data-caption"), is_named)


func between(text, opening, ending: string): string =
  ## le pagbu be `text` be'o poi zvati le jbini be `opening` .e `ending`
  ##   .i dunda le kunti selci'a va'o lo nu pa ri na zvati `text`
  let
    start = text.find(opening) + opening.len
    stop = text.find(ending, start)
  if start < opening.len or stop < 0: "" else: text[start..<stop]


func untagged(markup: string): string =
  ## le selci'a be `markup` poi pa prenu cu viska ke'a
  var is_tag = false
  for letter in markup:
    if letter == '<': is_tag = true
    if not is_tag: result.add letter
    if letter == '>': is_tag = false


func isDotted(token: string): bool =
  ## jdice lo du'u `token` cu vasru lo sinxa be lo stuzi po'o mu'u `●○` to `#1256` toi
  token.len > 0 and token.replace(DOT_FILLED, "").replace(DOT_UNSAID, "").len == 0


suite "Chapter 9":
  test "Section 9.4":
    for place, name in NAMES_KLAMA:
      check described("klama", place + 1) == some(name)  # `CLL 9.4`
      let reading = (name & " cu barda").readTextMarked
      checkpoint name & " cu barda"
      check reading.toPlaces.anyIt(reading.occurrences[it.head].text == "klama" and
          it.basis == Basis.Description and it.place == place + 1)  # `CLL 9.4`
    check described("klama", 6).isNone  # `CLL 9.4` cusku le mu cmavo be `SE` po'o
    check described("", 1).isNone


suite "Internal: Editor":
  test "Each label has text in both languages, and the two differ":
    for label in Caption:
      checkpoint $label
      check CAPTIONS[label][Language.English].len > 0
      check CAPTIONS[label][Language.Lojban].len > 0
      check CAPTIONS[label][Language.English] != CAPTIONS[label][Language.Lojban]


  test "Heading of page opens with name of project, and table of pages gives it, with picture":
    for language in Language:
      check CAPTIONS[Caption.Heading][language].startsWith(NAME_PROJECT)
    check README.count("| [" & CAPTIONS[Caption.Heading][Language.English] &
        "][papri] ![][pixra] |") == 1
    check README.count("[pixra]: " & PATH_PICTURE & "\n") == 1


  test "Title of page is path to project, and links of that path stand above heading":
    let
      title = SHELL.between("<title>", "</title>").split(SEPARATOR_PATH)
      (opening, heading) = (SHELL.find("<div class=\"path-page\""), SHELL.find("<h1"))
    check title.len == LENGTH_PATH and title[^1] == NAME_PROJECT
    check opening in 0..<heading and SHELL.count("class=\"path-page\"") == 1
    check SHELL[opening..<heading].between("<nav>", "</nav>").untagged ==
        title[0 .. ^2].join(SEPARATOR_PATH)


  test "Parser reads each Lojban text of tables, and each piece of each Lojban line code builds":
    var texts, lines: seq[string]
    for label in Caption: texts.add CAPTIONS[label][Language.Lojban]
    for group in Group: texts.add KINDS[group][Language.Lojban]
    for refusal in Refusal: texts.add REASONS_WORD[refusal][Language.Lojban]
    for refusal in RefusalText: texts.add REASONS_UNIT[refusal][Language.Lojban]
    for word in ["cu", "nu", "klama"]:
      for (is_refused, is_deep) in [(false, false), (true, false), (false, true)]:
        lines.add problemTitle(Language.Lojban, word, is_refused, is_deep)
        lines.add removeLabel(Language.Lojban, word, is_refused)
    for rule in RULES_WAITED:
      for expected in [@["BRIVLA"], @["CMENE", "SE"], Selmaho.toSeq.mapIt($it)]:
        lines.add waitedLine(Language.Lojban, [rule], expected)
        lines.add unfinishedLine(Language.Lojban, "le", rule, [rule], expected)
    for count in 0..2:
      lines.add statusLine(Language.Lojban, count, count, count, count, count, some(count))
      lines.add summaryLine(Language.Lojban, count, count)
      lines.add [problemsLine(Language.Lojban, count), openLine(Language.Lojban, count),
          waitingLine(Language.Lojban, count)]
    for unit in ["klama", "se klama"]:
      for name in [none(string), some("destination")]:
        lines.add filled(Language.Lojban, "k", 1, 2, unit, "klama", name)
        lines.add tagged(Language.Lojban, "fi", "fi lo zarci", 3, unit, name)
        lines.add asPlace(Language.Lojban, "k", 1, 2, unit, "klama", name)
    lines.add foundLine(Language.Lojban, 3, "fi lo zarci", "le cimoi stuzi be zo klama")
    for text in texts & lines.mapIt(it.split(" · ")).concat:
      checkpoint text
      check errorsMessage(text).len == 0  # `Article XIII.10`


  test "Shell takes each word it shows from table of captions, or names its language":
    # `koch name-pages` cu ciska le cmene poi le samtci cu jarco ke'a
    #   .i pa drata cipra cu tcidu ri to `#2008` toi
    let shown = SHELL.replace(SHELL.between("<title>", "</title>"), "").shownWords
    for item in shown:
      checkpoint item.text
      if item.caption.len > 0:
        check item.text == CAPTIONS[parseEnum[Caption](item.caption)][Language.English]
      else: check item.is_named  # `Article XIII.9`
    check shown.len >= COUNT_SHOWN_LEAST


  test "Page starts in language that person chose, else in first of browser that table holds":
    check languageFirst("jbo", ["en-GB"]) == Language.Lojban
    check languageFirst("en", ["jbo"]) == Language.English
    check languageFirst("", ["fr", "jbo", "en"]) == Language.Lojban
    check languageFirst("", ["fr", "EN-gb", "jbo"]) == Language.English
    check languageFirst("", ["JBO-x-lojban"]) == Language.Lojban
    check languageFirst("", ["fr", "de"]) == Language.English
    check languageFirst("", []) == Language.English
    check languageFirst("fr", []) == Language.English


  test "Each action has its own key, which no browser takes and no symbol of one system names":
    for action in Action:
      let shortcut = SHORTCUTS[action]
      checkpoint $action & ": " & shortcut.shown
      check Action.toSeq.countIt(SHORTCUTS[it].code == shortcut.code and
          SHORTCUTS[it].is_alt == shortcut.is_alt and
          SHORTCUTS[it].is_control == shortcut.is_control) == 1
      check not (shortcut.is_alt and shortcut.is_control)
      check not (shortcut.is_alt and shortcut.code in RESERVED)
      check not (shortcut.is_control and shortcut.code in RESERVED_CONTROL)
      check (if shortcut.is_alt: shortcut.shown.startsWith("Alt+")
          elif shortcut.is_control: shortcut.shown.startsWith("Ctrl+")
          else: shortcut.shown in ["Esc", "/"])
      check "⌘" notin shortcut.shown and "⌥" notin shortcut.shown
      check (if shortcut.is_alt: ariaKeys(action).startsWith("Alt+")
          elif shortcut.is_control: ariaKeys(action).startsWith("Control+")
          else: ariaKeys(action) in ["Escape", "/"])
      check ariaKeys(action).allCharsInSet(Letters + {'+', '/'})
      for is_alt in [false, true]:
        for is_control in [false, true]:
          for is_meta in [false, true]:
            for is_shift in [false, true]:
              check isShortcut(action, shortcut.code, is_alt, is_control, is_meta, is_shift) ==
                  (is_alt == shortcut.is_alt and is_control == shortcut.is_control and
                  not is_meta and not is_shift)

  test "Step up or down menu goes to nearest item of nearest line, and none past its edge":
    let cells = [Cell (0.0, 0.0), (100.0, 4.0), (200.0, 0.0), (0.0, 40.0), (180.0, 42.0),
        (20.0, 90.0)]
    check cells.cellBeyond(0, is_down = true) == 3
    check cells.cellBeyond(2, is_down = true) == 4
    check cells.cellBeyond(1, is_down = true) == 4  # le dacti poi jibni fi le zunle cu se cuxna
    check cells.cellBeyond(5, is_down = false) == 3
    check cells.cellBeyond(4, is_down = false) == 2
    check cells.cellBeyond(0, is_down = false) == -1
    check cells.cellBeyond(5, is_down = true) == -1

  test "Place takes its number in converted selbri, then its English or Lojban name in brivla, " &
      "and each part stands alone":
    # le namcu cu namcu le stuzi be lu se klama li'u to `D3 b` toi
    #   .i le cmene cu cmene le stuzi be zo klama
    check labeled(Language.English, "x", 1, 2, "klama", some("destination")) ==
        "x1 destination"  # `CLL 9.18`
    check labeled(Language.Lojban, "x", 1, 2, "klama", some("destination")) ==
        "x1 le se klama"  # `CLL 9.18`
    for language in Language:
      for position in 1 .. PLACE_MOST:
        for place in 1 .. PLACE_MOST:
          for name in NAMES:
            let
              word = if language == Language.English: name else: described("klama", place)
              label = labeled(language, "x", position, place, "klama", name)
            checkpoint $language & " x" & $position & " of x" & $place & ": " & label
            check label == "x" & $position & (if word.isSome: " " & word.get else: "")
            check numbered("x", position) == "x" & $position  # `#1186`
            check numbered("", position) == $position  # `#1303D12 b`
            check called(language, place, "klama", name) == word  # `#1186`

  test "Sumti names its place in converted selbri, then in brivla, in both languages":
    check filled(Language.English, "x", 1, 2, "se klama", "klama", some("destination")) ==
        FILLED_ENGLISH  # `CLL 9.18`
    check filled(Language.Lojban, "x", 1, 2, "se klama", "klama", some("destination")) ==
        FILLED_LOJBAN  # `CLL 9.18`
    for position in 1 .. PLACE_MOST:
      for place in 1 .. PLACE_MOST:
        for unit in ["klama", "se klama"]:
          for name in NAMES:
            let
              english = filled(Language.English, "x", position, place, unit, "klama", name)
              lojban = filled(Language.Lojban, "x", position, place, unit, "klama", name)
            checkpoint english & " / " & lojban
            check english.startsWith("fills x" & $position & " of " & unit)
            check (", x" & $place & " of klama") in english == (unit != "klama")
            check english.endsWith(", the destination") == name.isSome
            check lojban.readOrdinal == some(position)
            check (" be zo klama" in lojban) == (unit == "klama")
            check (" be lu " & unit & " li'u" in lojban) == (unit != "klama")
            check lojban.endsWith(" · " & described("klama", place).get("")) ==
                described("klama", place).isSome
    check filled(Language.English, "x", 2, 2, "klama", "klama", none(string)) == "fills x2 of klama"
    check filled(Language.Lojban, "x", 12, 12, "zbasai", "zbasai", none(string)) ==
        "le paremoi stuzi be zo zbasai"

  test "Tag of place puts its sumti in the place it names, in both languages":
    check tagged(Language.English, "fi", "lo zarci", 3, "klama", some("origin")) ==
        "fi puts lo zarci in place 3 of klama: the origin."  # `CLL 9.3`
    check tagged(Language.Lojban, "fi", "lo zarci", 3, "klama", some("origin")) ==
        "zo fi punji lu lo zarci li'u le cimoi stuzi be zo klama"
    check tagged(Language.Lojban, "fe", "do", 2, "se klama", none(string)) ==
        "zo fe punji lu do li'u le remoi stuzi be lu se klama li'u"  # `CLL 9.18`
    for position in 1 .. PLACE_MOST:
      for name in NAMES:
        let
          english = tagged(Language.English, "fi", "lo zarci", position, "klama", name)
          lojban = tagged(Language.Lojban, "fi", "lo zarci", position, "klama", name)
        checkpoint english & " / " & lojban
        check english.startsWith("fi puts lo zarci in place " & $position & " of klama")
        check english.endsWith(": the destination.") == name.isSome
        check lojban.readOrdinal == some(position)

  test "Status counts words, bridi, nodes and bars, after refusals and stop, in both languages":
    for language in Language:
      for refused in [0, 3]:
        for stop in [none(int), some(6)]:
          let parts = statusLine(language, 4, 1, 9, 5, refused, stop).split(" · ")
          checkpoint $language & " " & $refused & " " & $stop
          check parts.len == 4 + ord(refused > 0) + ord(stop.isSome)
          check parts[^4].startsWith("4 ") and parts[^1].startsWith("5 ")
          check stop.isNone or parts[0].contains("7")
    check statusLine(Language.English, 4, 1, 9, 5, 0, none(int)) ==
        "4 words · 1 bridi · 9 nodes · 5 bars"
    check statusLine(Language.English, 1, 1, 1, 1, 1, none(int)) ==
        "1 word refused · 1 word · 1 bridi · 1 node · 1 bar"
    check statusLine(Language.English, 0, 0, 0, 0, 2, none(int)) ==
        "2 words refused · 0 words · 0 bridi · 0 nodes · 0 bars"
    check statusLine(Language.Lojban, 4, 1, 9, 5, 1, some(6)) ==
        "le gerna cu sisti bu'u le 7moi lerfu · 1 valsi cu srera · 4 valsi · 1 bridi · " &
        "9 jgena · 5 linji"

  test "Sidebar takes height that browser tells, or half of page where keyboard tells nothing":
    # pa jbobatke poi se cusku cu jdice le ni clani
    for most in [500.0, 700.0, 900.0]:
      for share in 1 .. 20:
        let visual = most * float(share) / 20.0
        check heightFree(visual, most, is_typing = false) == visual
        let height = heightFree(visual, most, is_typing = true)
        check height == (if visual < SHARE_KEYBOARD * most: visual else: SHARE_FREE * most)
        check height <= visual


  test "Word between top bar and foot of view stays, and other word scrolls to 72 px under top":
    check scrollAbove(100, 130, 400).isNone
    check scrollAbove(64, 384, 400).isNone
    check scrollAbove(500, 530, 400) == some(428.0)
    check scrollAbove(380, 400, 400) == some(308.0)
    check scrollAbove(30, 60, 400) == some(-42.0)
    check scrollAbove(63, 90, 400) == some(-9.0)


  test "Each word that scrolls reaches one line above foot and stays, over random places":
    # ro valsi cu cmalu
    #   .i ro karda cu dizlo
    #   .i se ki'u bo ro valsi cu ka'e zvati le gapru be le dizlo pe le se viska
    #   .i ro stuzi cu mulno namcu
    #   .i se ki'u bo le cipra cu ka'e kancu lo du'u dunli
    var
      rng = initRand(SEED_SCROLL)
      lines: seq[float]
    for k in 0 ..< COUNT_SCROLL:
      let
        top = float(rng.rand(-200 .. 900))
        bottom = top + float(rng.rand(16 .. 40))
        foot = float(rng.rand(300 .. 700))
        shift = scrollAbove(top, bottom, foot)
      checkpoint $(top, bottom, foot)
      if shift.isNone:
        check scrollAbove(top, bottom, foot + float(rng.rand(0 .. 300))).isNone
        continue
      lines.add top - shift.get
      check scrollAbove(top - shift.get, bottom - shift.get, foot).isNone
    check lines.len >= COUNT_SCROLLED_LEAST
    check lines.allIt(it == lines[0])


  test "Word class of card writes brivla and cmene as words, and keeps each selma'o in capitals":
    check wordClass("BRIVLA") == "brivla"
    check wordClass("CMENE") == "cmene"
    check wordClass("KOhA") == "KOhA"
    check wordClass("LE") == "LE"


  test "Each group of words has a name in both languages, and no two groups share one":
    for language in Language:
      let names = Group.toSeq.mapIt(KINDS[it][language])
      checkpoint $language
      check names.allIt(it.len > 0)
      check names.deduplicate.len == names.len

  test "Each category of bar has a plain name in both languages, and no two share one":
    for language in Language:
      let names = Category.toSeq.mapIt(NAMES_CATEGORY[it][language])
      checkpoint $language
      check names.allIt(it.len > 0)
      check names.deduplicate.len == names.len

  test "Converted selbri takes its SE words in order, then its brivla as spoken":
    check selbri("klama", []) == "klama"
    check selbri("klama", [2]) == "se klama"  # `CLL 9.4`
    check selbri("klama", [2, 3]) == "se te klama"  # `CLL 9.4`
    for conversion in 2 .. 5:
      checkpoint $conversion
      check selbri("klama", [conversion]).splitWhitespace.len == 2
      check selbri("klama", [conversion]).endsWith(" klama")

  test "Place in box names its number in converted selbri, and that selbri, in both languages":
    check ofSelbri(Language.English, "x", 1, "barda") == "x1 of barda"
    check ofSelbri(Language.Lojban, "x", 1, "barda") == "le pamoi stuzi be zo barda"
    check ofSelbri(Language.English, "x", 1, "se klama") == "x1 of se klama"  # `#1186`
    check ofSelbri(Language.Lojban, "x", 1, "se klama") ==
        "le pamoi stuzi be lu se klama li'u"  # `#1186`
    for position in 1 .. PLACE_MOST:
      for unit in ["klama", "se klama"]:
        checkpoint $position & " " & unit
        check ofSelbri(Language.English, "x", position, unit) ==
            "x" & $position & " of " & unit
        check ofSelbri(Language.Lojban, "x", position, unit).readOrdinal == some(position)
        check ofSelbri(Language.Lojban, "x", position, unit).endsWith(" be zo klama") ==
            (unit == "klama")

  test "Summary counts sentences and problems, in both languages":
    check summaryLine(Language.English, 4, 0) == "4 sentences · no problems"
    check summaryLine(Language.English, 1, 1) == "1 sentence · 1 problem"
    check summaryLine(Language.English, 2, 3) == "2 sentences · 3 problems"
    check summaryLine(Language.Lojban, 4, 0) == "4 jufra · no srera"
    check summaryLine(Language.Lojban, 2, 3) == "2 jufra · 3 srera"
    for language in Language:
      for sentences in 0 .. 3:
        for problems in 0 .. 3:
          let parts = summaryLine(language, sentences, problems).split(" · ")
          checkpoint $language & " " & $sentences & " " & $problems
          check parts.len == 2 and parts[0].startsWith($sentences & " ")
          check parts[1].startsWith(if problems == 0: "no " else: $problems & " ")

  test "Count of problems takes its plural in English, and Lojban counts bare":
    check problemsLine(Language.English, 1) == "1 problem"
    check problemsLine(Language.English, 2) == "2 problems"
    check problemsLine(Language.Lojban, 1) == "1 srera"
    check problemsLine(Language.Lojban, 2) == "2 srera"


  test "Count of unfinished sentences names its number, and Lojban counts bare":
    check openLine(Language.English, 1) == "1 unfinished"
    check openLine(Language.English, 2) == "2 unfinished"
    check openLine(Language.Lojban, 1) == "1 na mulno"
    check openLine(Language.Lojban, 2) == "2 na mulno"


  test "Count of paragraphs that wait for read takes its plural in English, and Lojban counts bare":
    check waitingLine(Language.English, 1) == "1 paragraph to read"
    check waitingLine(Language.English, 2) == "2 paragraphs to read"
    check waitingLine(Language.Lojban, 1) == "1 denpa"
    check waitingLine(Language.Lojban, 2) == "2 denpa"

  test "Title and button of problem name its word, and Lojban quotes no refused text":
    check problemTitle(Language.English, "cu", false) == "This cu has no place here"
    check problemTitle(Language.Lojban, "cu", false) == "zo cu na mapti le stuzi"
    check problemTitle(Language.English, "nu", false, is_deep = true) ==
        "This nu is nested too deep"
    check problemTitle(Language.Lojban, "nu", false, is_deep = true) ==
        "du'e gensu'a cu vasru zo nu"
    check problemTitle(Language.English, "xyzzq", true) == "xyzzq is not a Lojban word"
    check removeLabel(Language.English, "cu", false) == "Remove this cu"
    check removeLabel(Language.Lojban, "cu", false) == "vimcu zo cu"
    check "xyzzq" notin problemTitle(Language.Lojban, "xyzzq", true)
    check "xyzzq" notin removeLabel(Language.Lojban, "xyzzq", true)

  test "Each refusal has a plain reason in both languages, and only quotation and fa'o pass":
    for refusal in Refusal:
      checkpoint $refusal
      check REASONS_WORD[refusal][Language.English].endsWith(".")
      check REASONS_WORD[refusal][Language.Lojban].len > 0
      check REASONS_WORD.toSeq.countIt(it[Language.English] ==
          REASONS_WORD[refusal][Language.English]) == 1
    check Refusal.toSeq.filterIt(not it.isProblem) == @[Refusal.Foreign, Refusal.Faho]

  test "Example of each selma'o reads as a cmavo of that selma'o, by its name":
    for selmaho in Selmaho:
      let text = examples(Language.English, [$selmaho])
      checkpoint $selmaho & ": " & text
      check text.startsWith(EXAMPLE_LEAD)
      let reading = text[EXAMPLE_LEAD.len .. ^1].readWord
      check reading.is_word and reading.selmaho == some(selmaho)

  test "Examples put brivla and names first, then cmavo by group, and stop at five":
    check examples(Language.English, ["SE", "PU", "NA", "BRIVLA", "GOhA", "JAI", "ME", "NUhA",
        "COI"]) == "a brivla, or a word such as go'a, jai, me, nu'a, se …"
    check examples(Language.English, ["LE", "CMENE"]) == "a name, or a word such as le"
    check examples(Language.English, ["BRIVLA"]) == "a brivla"
    check examples(Language.English, ["KOhA", "CMENE", "BRIVLA"]) ==
        "a brivla, a name, or a word such as ko'a"
    check examples(Language.Lojban, ["SE", "BRIVLA"]) == "lo brivla .a zo se"
    check examples(Language.Lojban, ["SE", "PU", "NA", "GOhA", "JAI", "ME", "NUhA"]) ==
        "zo go'a .a zo jai .a zo me .a zo nu'a .a zo se .a lo drata"

  test "Plain name of rule follows its kind, with its article in English":
    check plain(Language.English, "bridi-tail") == some("a predicate")
    check plain(Language.English, "sumti-6") == some("an argument")
    check plain(Language.Lojban, "sumti-6") == some("lo sumti")
    check plain(Language.Lojban, "relative-clause") == some("lo pagbu pe zo poi")
    check plain(Language.English, "sumti-tail") == none(string)

  test "Waited and unfinished lines name each plain rule once, then words parser can read":
    check waitedLine(Language.English, ["bridi-tail"], ["BRIVLA", "SE"]) ==
        "a predicate: a brivla, or a word such as se"
    check waitedLine(Language.English, ["sumti-tail"], ["BRIVLA"]) == "a brivla"
    check waitedLine(Language.English, ["bridi-tail", "bridi-tail-1"], ["SE"]) ==
        "a predicate: a word such as se"
    check unfinishedLine(Language.English, "le", "sumti-6", ["sumti-tail"], ["BRIVLA"]) ==
        "Unfinished: le starts an argument and waits for a brivla."
    check unfinishedLine(Language.English, "lo", "sentence", ["bridi-tail"], ["BAI", "SE", "GOhA",
        "JAI", "ME", "NUhA"]) ==
        "Unfinished: lo starts a sentence and waits for a predicate: a word such as go'a, jai, " &
        "me, nu'a, se …"
    check unfinishedLine(Language.Lojban, "le", "sumti-6", ["sumti-tail"], ["BRIVLA"]) ==
        "zo le cfagau lo sumti gi'e denpa lo brivla"
    check waitedLine(Language.Lojban, ["bridi-tail"], ["BRIVLA", "SE"]) ==
        "lo romoi mu'u lo brivla .a zo se"

  test "Problem of mock-up screen 3 waits for predicate, and raw line names word and rule":
    let stop = TEXT_PROBLEM.readTextMarked.tree.stop
    check stop.isSome
    let expected = stop.get.expected.mapIt($it)
    check stop.get.wanted == @["bridi-tail"]
    check waitedLine(Language.English, stop.get.wanted, expected) ==
        "a predicate: a brivla, or a word such as go'a, jai, me, nu'a, se …"
    check rawLine(some("cu"), stop.get.wanted, "sentence") ==
        "srera · cu · nitcu bridi-tail · ne'i sentence"
    check rawLine(none(string), ["sumti-tail"], "sumti-6") ==
        "na mulno · nitcu sumti-tail · ne'i sumti-6"
    check rawLine(some("cu"), [], "sentence") == "srera · cu · ne'i sentence"
    check rawLine(some("nu"), [], "text", is_deep = true) == "srera · nu · du'e gensu'a"

  test "Row of word in text names its sentence, phrase and place, in both languages":
    check asPlace(Language.English, "x", 3, 3, "klama", "klama", some("origin")) ==
        "as x3 of klama: the origin"
    check asPlace(Language.English, "x", 1, 1, "barda", "barda", none(string)) == "as x1 of barda"
    check asPlace(Language.Lojban, "x", 2, 2, "klama", "klama", some("destination")) ==
        "le remoi stuzi be zo klama · le se klama"
    check asPlace(Language.English, "x", 1, 2, "se klama", "klama", some("destination")) ==
        "as x1 of se klama: the destination"  # `#1186`
    check asPlace(Language.Lojban, "x", 1, 2, "se klama", "klama", some("destination")) ==
        "le pamoi stuzi be lu se klama li'u · le se klama"  # `#1186`
    for position in 1 .. PLACE_MOST:
      for place in 1 .. PLACE_MOST:
        for unit in ["klama", "se klama"]:
          let
            english = asPlace(Language.English, "x", position, place, unit, "klama", none(string))
            lojban = asPlace(Language.Lojban, "x", position, place, unit, "klama", none(string))
          checkpoint english & " / " & lojban
          check english == "as x" & $position & " of " & unit
          check lojban.readOrdinal == some(position)
          check ("lu " & unit & " li'u") in lojban == (unit != "klama")
    check foundLine(Language.English, 3, "fi lo zarci", "as x3 of klama: the origin") ==
        "In this text: sentence 3, in fi lo zarci, as x3 of klama: the origin"
    check foundLine(Language.English, 2, "", "") == "In this text: sentence 2"
    check foundLine(Language.Lojban, 1, "lo zarci", "") ==
        "le pamoi jufra ne'i le se ciska · lu lo zarci li'u"

  test "UTF-16 count of each byte equals count that decodes each rune, over seeded texts":
    func unitsDecoded(text: string): seq[int] =
      ## le stuzi pe `UTF-16` pe ro stuzi pe `UTF-8` ta'i lo nu tcidu ro lerfu
      result = newSeq[int](text.len + 1)
      var (at, units) = (0, 0)
      while at < text.len:
        let size = text.runeLenAt(at)
        for k in 0..<size: result[at + k] = units
        units += (if int32(text.runeAt(at)) > 0xFFFF: 2 else: 1)
        at += size
      result[text.len] = units
    var rng = initRand(SEED_UNITS)
    for text in TEXTS_UNITS:
      checkpoint text.escape
      check text.unitsByByte == text.unitsDecoded
    for sample in 0..<COUNT_UNITS:
      var text = ""
      for k in 0..<rng.rand(40):
        text.add(
          case rng.rand(5)
          of 0, 1: $chr(rng.rand(0x20..0x7E))
          of 2: $Rune(rng.rand(0x80..0x7FF))
          of 3: $Rune(rng.rand(0x800..0xD7FF))
          of 4: $Rune(rng.rand(0x10000..0x10FFFF))
          else: $chr(rng.rand(0x80..0xFF)))
      text.add "aaaaaa"  # lo romoi lerfu cu mulno
      checkpoint text.escape
      check text.unitsByByte == text.unitsDecoded
    check "a\xF0\x9F".unitsByByte == @[0, 1, 1, 2]  # lo romoi lerfu na mulno


  test "Interlinear gloss sets each word over its gloss, and a blank line between sentences":
    check interlinear([@[("mi", "I"), ("klama", "come")], @[("coi", "hello")]]) ==
        "mi klama\nI  come\n\ncoi\nhello"
    check interlinear([@[("lo", "the"), ("zarci", "market")]]) == "lo  zarci\nthe market"
    for (word, gloss) in [("mi", "I"), ("zarci", "market"), ("ko'a", "")]:
      let lines = interlinear([@[(word, gloss), ("klama", "come")]]).splitLines
      check lines[0].find("klama") == lines[1].find("come")

  test "Bridi gives its own places by order, tag and link, and no others":
    check Basis.toSeq.filterIt(it.isBridiPlace) == @[Basis.Order, Basis.Tag, Basis.Linked]
    check isBridiPlace(ord(Basis.Tag))
    check not isBridiPlace(ord(Basis.Clause))
    check not isBridiPlace(-1)

  test "Key takes its name for assistive technology":
    check ariaKeys(Action.Wider) == "Alt+ArrowUp"
    check ariaKeys(Action.Meaning) == "Alt+M"
    check ariaKeys(Action.Close) == "Escape"
    check ariaKeys(Action.Palette) == "/"
    check ariaKeys(Action.Keep) == "Control+S"

  test "First gloss stops at first comma or semicolon of gloss, and gloss with one meaning stays":
    check glossFirst("tomorrow, the next day") == "tomorrow"
    check glossFirst("nursery; growth/colony of germs") == "nursery"
    check glossFirst("see") == "see"
    check glossFirst("") == ""
    for gloss in GLOSSES_SPLIT:
      let first = glossFirst(gloss)
      checkpoint gloss
      check ',' notin first and ';' notin first and gloss.strip.startsWith(first)
      check first == first.strip

  test "Dots mark each place of selbri in order, and arity takes most of names, SE and sumti":
    check arity("klama", [], [1]) == 5
    check arity("viska", [], [1, 2]) == 3
    check arity("prami", [5], []) == 5  # zo prami cu ponse re cmene po'o
    check arity("bavlamdei", [], [2]) == 2  # pa lujvo poi ponse no cmene
    check arity("bavlamdei", [], []) == 0
    check dots(3, [1, 2]) == "●●○"
    check dots(5, [3]) == "○○●○○"
    check dots(0, []) == ""
    for count in 0..PLACE_MOST:
      for filled in [@[1], @[2, 3], @[1, 3, 5], @[count], @[]]:
        let shown = dots(count, filled)
        checkpoint $count & " " & $filled
        check shown.runeLen == count
        check shown.count(DOT_FILLED) == filled.countIt(it in 1..count)
        check shown.count(DOT_UNSAID) == count - filled.countIt(it in 1..count)

  test "Spelled place gives dot, number and name where kept and named, and else dot alone":
    check placesSpelled(Language.English, "viska", @[], 3, [1, 2], [1, 2], "x") ==
        "● x1 seer ● x2 seen thing ○ x3 conditions"
    check placesSpelled(Language.English, "viska", @[], 3, [1, 2], [], "x") == "●● ○ x3 conditions"
    check placesSpelled(Language.English, "viska", @[], 3, [1, 2], [2], "x") ==
        "● ● x2 seen thing ○ x3 conditions"
    check placesSpelled(Language.English, "viska", @[], 3, [1, 2], [1], "x") ==
        "● x1 seer ● ○ x3 conditions"
    check placesSpelled(Language.English, "viska", @[], 3, [1, 2], [3], "x") ==
        placesSpelled(Language.English, "viska", @[], 3, [1, 2], [], "x")
    check placesSpelled(Language.English, "viska", @[], 3, [1, 2, 3], [], "x") == dots(3, [1, 2, 3])
    check placesSpelled(Language.English, "klama", @[2], 5, [1, 2], [1, 2], "x") ==
        "● x1 destination ● x2 goer ○ x3 origin ○ x4 route ○ x5 means"
    check placesSpelled(Language.English, "klama", @[3], 5, [1, 2], [], "x") ==
        "●● ○ x3 goer ○ x4 route ○ x5 means"
    check placesSpelled(Language.Lojban, "klama", @[], 5, [1, 3], [], "x") ==
        "● ○ x2 le se klama ● ○ x4 le ve klama ○ x5 le xe klama"
    check placesSpelled(Language.English, "bavlamdei", @[], 2, [2], [2], "x") == "○●"  # `#1256D6 a`
    check placesSpelled(Language.English, "bavlamdei", @[], 2, [2], [], "x") == "○●"
    check placesSpelled(Language.English, "du", @[], 2, [1, 2], [1, 2], "x") == "●●"
    check placesSpelled(Language.English, "viska", @[5], 5, [1, 2], [1, 2], "x") ==
        "● ● x2 seen thing ○ x3 conditions ○ ○ x5 seer"
    check placesSpelled(Language.Lojban, "viska", @[], 7, [1, 7], [1, 7], "x") ==
        "● x1 le viska ○ x2 le se viska ○ x3 le te viska ○ x4 le ve viska ○ x5 le xe viska ○●"
    check placesSpelled(Language.English, "viska", @[], 0, [], [], "x") == ""
    for language in Language:
      for count in 0..PLACE_MOST:
        let evens = toSeq(1..count).filterIt(it mod 2 == 0)
        for filled in [evens, toSeq(1..count), @[]]:
          for kept in [filled, @[], filled.filterIt(it mod 4 == 0)]:
            let
              spelled = placesSpelled(language, "klama", @[], count, filled, kept, "x")
              tokens = spelled.splitWhitespace
            checkpoint $language & " " & $count & " " & $filled & " " & $kept
            check spelled.count(DOT_FILLED) == filled.len
            check spelled.count(DOT_UNSAID) == count - filled.len
            check spelled.runeLen <= placesSpelled(language, "klama", @[], count, filled,
                filled, "x").runeLen
            for position in 1..count:
              let is_named =
                  called(language, position, "klama", namePlace("klama", position)).isSome
              check numbered("x", position) in tokens ==
                  (is_named and (position notin filled or position in kept))
            for at in 0 ..< tokens.len - 1:
              if tokens[at].isDotted and tokens[at + 1].isDotted:
                check at + 2 < tokens.len and tokens[at + 2].startsWith("x")
        check placesSpelled(language, "klama", @[], count, toSeq(1..count), [], "x") ==
            dots(count, toSeq(1..count))


  test "Tense names past, present or future from definition of pu, ca or ba, and no other":
    check tense(DEFINITION_PU) == some("past")
    check tense(DEFINITION_CA) == some("present")
    check tense(DEFINITION_BA) == some("future")
    check tense(DEFINITION_ROI).isNone
    check tense(DEFINITION_TIHU).isNone
    check tense("").isNone

  test "BAI names its brivla and place from definition, and SE word names place it converts":
    check placeModal(DEFINITION_TIHU) == some(("tcika", 1))
    check placeModal(DEFINITION_DOHE).isNone
    check placeModal(DEFINITION_PU).isNone
    check placeModal("").isNone
    check conversion("se") == some(2)
    check conversion("te") == some(3)
    check conversion("xe") == some(5)
    check conversion("pi'o").isNone
    check conversion("").isNone
    check namePlace("pilno", 1.toPlace(@[conversion("se").get])) == some("tool")
    check namePlace("tcika", 1.toPlace(@[])) == some("time of day")

  test "Each abstractor of NU names its kind as Architect chose, and no other word does":
    var nouns: seq[string]
    for entry in LIST_CMAVO:
      let noun = nounAbstraction(entry.word)
      checkpoint entry.word
      check noun.isSome == (entry.selmaho == Selmaho.Nu)
      if noun.isSome: nouns.add noun.get
    check nouns.len == COUNT_ABSTRACTORS
    check nouns.deduplicate.len == nouns.len
    check nounAbstraction("nu") == some("event")
    check nounAbstraction("du'u") == some("fact")
    check nounAbstraction("su'u") == some("abstraction")

  test "Sentence is question where a gloss asks, else command where ko stands, else claim":
    check mood(["true-false ?", "you", "come"]) == Mood.Question
    check mood(["imperative", "come"]) == Mood.Command
    check mood(["imperative", "come", "sumti ?"]) == Mood.Question
    check mood(["I", "come"]) == Mood.Claim
    check mood([]) == Mood.Claim
    check [$Mood.Claim, $Mood.Question, $Mood.Command] == ["claim", "question", "command"]

  test "Each frame of tree takes letters of its head word, more where frames share them, and " &
      "prime where its word repeats":
    check lettered(HEADS_CLL_8_82) == @["p", "zv", "k", "zb", "m"]  # `#1303D5 a`
    check lettered(["klama", "klani", "kurji"]) == @["klam", "klan", "ku"]  # `#1303D6 a`
    check lettered(["nu", "nupre"]) == @["nu", "nup"]  # `#1303D6 a`
    check lettered(["cmaci", "prenu", "cmaci"]) == @["c", "p", "c′"]  # `#1303D7 a`
    check lettered(["cmaci", "cmaci", "cmaci"]) == @["c", "c′", "c′′"]  # `#1303D7 a`
    check lettered(["masno"]) == @["m"]  # `#1303D8`
    check lettered([]).len == 0
    # ro liste cu se cuxna fi lo gismu .e `WORDS_SHORT` ta'i lo cunso
    #   .i so'a liste cu vasru re valsi poi ponse lo mintu pamoi lerfu ku'o .a pa valsi poi
    #       lo drata cu cfari fi ke'a
    var
      gismu: seq[string]
      rng = initRand(SEED_LETTERS)
      (count_clashes, count_repeats, count_prefixes) = (0, 0, 0)
    for entry in LIST_GISMU: gismu.add entry.word
    for _ in 0 ..< COUNT_LETTERS:
      let
        word = gismu[rng.rand(gismu.high)]
        start = word[0 ..< min(rng.rand(1..3), word.len)]
      var frames: seq[string]
      for _ in 0 ..< rng.rand(1..7):
        let pick = rng.rand(9)
        if pick < 4:
          let shared = gismu.filterIt(it.startsWith(start))
          frames.add shared[rng.rand(shared.high)]
        elif pick < 6 and frames.len > 0:
          let earlier = frames[rng.rand(frames.high)]
          frames.add earlier
        elif pick == 6:
          let short = WORDS_SHORT[rng.rand(WORDS_SHORT.high)]
          frames.add short
          if rng.rand(1) == 0:
            let longer = gismu.filterIt(it.startsWith(short))
            frames.add longer[rng.rand(longer.high)]
        else: frames.add gismu[rng.rand(gismu.high)]
      let
        labels = lettered(frames)
        bares = labels.mapIt(it.replace("′", ""))
      checkpoint $frames & ": " & $labels
      check labels.len == frames.len
      check labels.deduplicate.len == labels.len
      for k, frame in frames:
        let bare = bares[k]
        check bare.len > 0 and frame.startsWith(bare)  # `#1303D5 a`
        check labels[k].count("′") == frames[0 ..< k].count(frame)  # `#1303D7 a`
        if bare.runeLen > 1:
          check frames.anyIt(it != frame and
              it.startsWith(bare.runeSubStr(0, bare.runeLen - 1)))  # `#1303D6 a`
        if frames.allIt(it == frame or it[0] != frame[0]):
          check bare.runeLen == 1  # `#1303D8`
      let heads = frames.deduplicate
      if heads.mapIt(it[0]).deduplicate.len < heads.len: inc count_clashes
      if heads.len < frames.len: inc count_repeats
      if heads.anyIt((let short = it; heads.anyIt(it != short and it.startsWith(short)))):
        inc count_prefixes
    checkpoint $count_clashes & " " & $count_repeats & " " & $count_prefixes
    check count_clashes >= COUNT_CLASHES_LEAST
    check count_repeats >= COUNT_REPEATS_LEAST
    check count_prefixes >= COUNT_PREFIXES_LEAST


  test "Lujvo gives word that each of its rafsi stands for, in order, whatever hyphen joins them":
    for (word, parts) in PARTS_LUJVO:
      checkpoint word
      check partsLujvo(word) == parts  # `CLL 4.5` `CLL 4.6`


  test "Word that is no lujvo gives no parts, and rafsi of no word or of many words stands alone":
    for word in WORDS_UNSPLIT:
      checkpoint word
      check partsLujvo(word).len == 0  # `CLL 4.5`
    check partsLujvo("brodymre") == @["brod", "merli"]  # `#1415`
    check partsLujvo("becrai") == @["bec", "traji"]  # `#1415`


  test "Lujvo that splits two ways gives no parts":
    # no valsi poi se djuno cu se fendi re porsi to `ambiguous` pe `test_meanings.nim` toi
    skip()


  test "Paragraph ends at line of blanks alone, and holds no line of blanks":
    for (text, paragraphs) in PARAGRAPHS_TEXT:
      checkpoint text.escape
      check text.toParagraphs == paragraphs  # `#1277D4`


  test "Text outside paragraphs holds blanks alone, and each sample of page is one paragraph, " &
      "but for tale, which has one for each ni'o":
    for (_, text) in SAMPLES:
      let paragraphs = text.toParagraphs
      checkpoint text[0..<min(text.len, 40)]
      if text == TEXT_TALE:
        check paragraphs.mapIt(text[it]) == text.split("\n\n")  # `#1277D4`
        check paragraphs.allIt(text[it].startsWith("ni'o") and text[it].count("ni'o") == 1)
      else: check paragraphs == @[0..text.high]  # `#1277D4`
    for (text, _) in PARAGRAPHS_TEXT:
      var is_inside = newSeq[bool](text.len)
      for paragraph in text.toParagraphs:
        for at in paragraph: is_inside[at] = true
      for at in 0..<text.len:
        if not is_inside[at]: check text[at] in {' ', '\t', '\r', '\n'}  # `#1277D4`


  test "Order of reads takes each paragraph once, those in view first, then rest outward from view":
    for count in 0..COUNT_ORDER_MOST:
      let paragraphs = (0..<count).mapIt(it * 10 .. it * 10 + 5)
      for a in -1 .. count * 10:
        for b in a - 1 .. count * 10:
          let
            order = orderRead(paragraphs, a..b)
            seen = toSeq(0..<count).filterIt(paragraphs[it].a <= b and paragraphs[it].b >= a)
            rest = order[seen.len .. ^1]
          proc distance(k: int): int =
            ## le ni darno be le ju'agri pe `k` bei le se viska
            ##   .i va'o lo nu re ju'agri cu mintu le ni darno kei le ju'agri poi cnita cu lidne
            let paragraph = paragraphs[k]
            if paragraph.b < a: 2 * (a - paragraph.b) + 1 else: 2 * (paragraph.a - b)
          checkpoint $count & " " & $a & ".." & $b & " " & $order
          check order.sorted == toSeq(0..<count)  # `#1430`
          check order[0..<seen.len] == seen  # `#1430`
          for k in 1 ..< rest.len:
            check distance(rest[k - 1]) < distance(rest[k])  # `#1457D4 a`
