## cipra lo du'u lo prosa pe `rictaigau` me lo jboselci'a poi le genturfa'i cu tcidu ke'a
##   .i le prosa cu du ro rospau pe le ci vreji ge'u .e ro pinka pe le samtci .e le papri ja'i
##       `#818` .e `D1 a` .e `D2 b` .e `D3 a` .e `D4 a`
##   .i le datnyvei cu du lo datnyvei poi `git` ralte ke'a ku'o .e lo datnyvei poi `git` na ralte
##       ke'a zi'e poi no javni be lo nu na jundi cu cmene ke'a
##   .i lo cipra pe `curator` tcidu le datnyvei ta'i la'e di'u
##
## ni'o `reader_prose.nim` pe `ricysoho` tcidu ro selci'a
##   .i ji'a le vi datnyvei cu cipra lo du'u ro jufra cu krasi pa linji ja'i lo seljdi pe `#818`
##   .i `test_prose_own.nim` pe `ricysoho` cipra le javni pe `reader_prose.nim`
##   .i se ki'u bo le vi datnyvei cu cipra le prosa pe le vi selgu'a po'o
##
## ni'o ti fukpi pa pagbu be `tests/suites/test_prose_own.nim` pe `ricysoho` to `Article II.9` toi
##   .i ca lo nu `atlas.lock` cenba kei ti cpacu ro nu cikre le se fukpi

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[os, osproc, sequtils, strutils, tables, unittest]

import ricysoho/prose

import ../../dependencies/ricysoho/contributor/bangu/ricysoho/tests/suites/reader_prose


const  # lo stodi pe le cipra pe le prosa pe la lojban.
  DIRECTORY_PROJECT = currentSourcePath().parentDir.parentDir.parentDir
    ## le genja be le vi selgu'a
  RECORDS = ["README.md", "PROVENANCE.md", "GLOSSARY.md"]
    ## le vreji poi `english.nim` tcidu ke'a
    ##   .i ro le vreji cu zvati le genja be le vi selgu'a
  EXTENSIONS_SOURCE = [".nim", ".nimble", ".html"]
    ## lo klesi be lo datnyvei poi le cipra be lo gadri cu tcidu lo pinka pe ke'a ne'i le vi selgu'a
  COUNT_TEXTS_LEAST = 2950
    ## le klani be lo selci'a poi le cipra cu tcidu ke'a na mleca le vi namcu
    ##   .i se ki'u bo le cipra cu fliba va'o lo nu le tcidu cu tcidu so'u selci'a
  COUNT_LINES_LEAST = 5500
    ## le klani be lo linji poi le cipra be lo nu punji cu cipra ke'a na mleca le vi namcu
    ##   .i se ki'u bo le cipra cu fliba va'o lo nu le cipra cu cipra so'u linji
  COUNT_ERRORS_SHOWN = 40
    ## le klani be lo srera poi le flicipypau cu ciska ke'a na zmadu le vi namcu


proc pathsProse(): seq[string] =
  ## dunda ro datnyvei pe le vi selgu'a poi le cipra cu tcidu lo prosa pe ke'a
  ##   .i ro cmene be lo datnyvei cu selkra le genja be le vi selgu'a
  let (output, code) = execCmdEx("git -C " & DIRECTORY_PROJECT.quoteShell &
    " ls-files --cached --others --exclude-standard .")
  doAssert code == 0, "git lists files of project; got `" & output & "`."
  for path in output.splitLines:
    if path in RECORDS or path.splitFile.ext in EXTENSIONS_SOURCE: result.add path


func readingMarked(text: Text): ReadingMarked =
  ## tcidu le selci'a ta'i lo nu sinxa ro srera
  ##   .i va'o lo nu le selci'a cu kunti kei le se tcidu cu kunti
  if text.text.strip.len > 0: text.text.readTextMarked else: ReadingMarked()


func isAddress(line: string): bool =
  ## jdice lo du'u `line` cu dunda pa judri .a pa pixra pa cmene po'o mu'a `[papri]: https://…`
  ##   .i ri vasru no prosa
  ##   .i pa liste be lo papri cu pilno ri ki'u lo nu pa judri na banzu pa linji to `#2008` toi
  let (at, parts) = (line.find("]: "), line.splitWhitespace)
  line.startsWith('[') and at > 1 and parts.len == 2 and parts[0].len == at + 2 and
      (parts[1].startsWith("https://") or parts[1].endsWith(".svg"))


func reasoned(line: string): string =
  ## le krinu be lo nu no cipra cu kancu su'o fancu kei secau le sinxa .e le cmene be lo fancu
  ##   .i `koch check-costs` cu cpedu le sinxa ta'i lo glico
  ##   .i se ki'u bo ti vimcu ri .e ro cmene gi'e cipra le krinu
  ##   .i ro drata linji cu stali
  let parts = line.split(": ", maxsplit = 2)
  if parts.len == 3 and parts[0].strip(chars = {' ', '#'}) == "Unprobed":
    parts[0].replace("Unprobed", ".i ") & parts[2]
  else: line


proc readingsProject(): tuple[readings: seq[(Text, ReadingMarked)], lines: Table[string,
    seq[string]]] =
  ## tcidu ro selci'a pe le vi selgu'a pa roi gi'e dunda ro linji pe ro datnyvei
  ##   .i le re flalu pe le cipra cu pilno le se tcidu
  for path in pathsProse():
    # pa kunti linji cu basti ro judri
    #   .i se ki'u bo ro stuzi be lo srera cu stali
    let content = readFile(DIRECTORY_PROJECT / path).splitLines.mapIt(
      if path in RECORDS and it.isAddress: "" else: it.reasoned).join("\n")
    result.lines[path] = content.splitLines
    for text in texts(path, content): result.readings.add (text, text.readingMarked)


let PROJECT = readingsProject()
  ## ro selci'a pe le vi selgu'a ge'u .e lo se tcidu pe le selci'a ge'u .e ro linji pe ro datnyvei


proc show(found: seq[Error]) =
  ## ciska lo stuzi .e lo krinu be lo pamoi srera be'o poi le klani be ke'a na zmadu
  ##     `COUNT_ERRORS_SHOWN`
  for error in found[0 ..< min(found.len, COUNT_ERRORS_SHOWN)]:
    echo error.path, ":", error.place.line, ":", error.place.column, ": ", error.why


suite "Internal: Prose of project, in lojban":
  test "Line that gives address to name is no prose, and each other line is":
    check "[papri]: https://claude.ai/artifact/abc".isAddress
    check "[pixra]: pages/pictures/abc.svg".isAddress
    for line in ["[papri]: https://claude.ai/artifact/abc .i mi klama", "[papri]: mi klama",
        "[papri]: klama", "[mi klama]: https://claude.ai/artifact/abc",
        "ni'o [papri]: https://claude.ai/a", "", "["]:
      check not line.isAddress
    check "##   Unprobed: grow, placeFree: mi klama".reasoned == "##   .i mi klama"
    for line in ["##   .i mi klama", "Unprobed: mi klama", "  let parts: seq[int] = a: b: c"]:
      check line.reasoned == line

  test "Each prose block of each record, and each comment of code and page, reads as lojban":
    var found: seq[Error]
    for (text, marked) in PROJECT.readings: found.add text.errors(marked)
    found.show
    check found.len == 0  # `#818`
    check PROJECT.readings.len >= COUNT_TEXTS_LEAST  # `Article IX.3`

  test "Each sentence of each text opens its own line, at indent its place in its block gives":
    var (found, checked) = (newSeq[Error](), 0)
    for (text, marked) in PROJECT.readings:
      found.add text.faultsLayout(PROJECT.lines[text.path], marked, checked)
    found.show
    check found.len == 0  # `#818`
    check checked >= COUNT_LINES_LEAST  # `Article IX.3`

  test "Selbri after open tanru of head terms takes cu, since reader that does not choose joins it":
    var found: seq[Error]
    for (text, marked) in PROJECT.readings: found.add text.faultsJoined(marked)
    found.show
    check found.len == 0  # `#890`

  test "Each number holds digits where it holds two or follows li, and boi parts two numbers":
    var found: seq[Error]
    for (text, marked) in PROJECT.readings: found.add text.faultsNumbers(marked)
    found.show
    check found.len == 0  # le javni be lo nu ciska lo lerfu pe `0` bi'o `9`

  test "Each run of number words or letters holds one kind, as boi parts a number from a letter":
    var found: seq[Error]
    for (text, marked) in PROJECT.readings: found.add text.faultsRuns(marked)
    found.show
    check found.len == 0  # `CLL 17.9`
