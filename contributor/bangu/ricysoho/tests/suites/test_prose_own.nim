## cipra lo du'u lo prosa pe `ricyso'o` me lo jboselci'a poi le genturfa'i cu tcidu ke'a
##   .i le prosa cu du ro rospau pe le ci vreji ge'u .e ro pinka pe le samtci .e lo papri ja'i
##       `#818` .e `D1 a` .e `D2 b` .e `D3 a` .e `D4 a`
##   .i le datnyvei cu du lo datnyvei poi `git` ralte ke'a ku'o .e lo datnyvei poi `git` na ralte
##       ke'a zi'e poi no javni be lo nu na jundi cu cmene ke'a
##   .i lo cipra pe `curator` tcidu le datnyvei ta'i la'e di'u
##
## ni'o `reader_prose.nim` tcidu ro selci'a
##   .i ji'a le vi datnyvei cu cipra lo du'u ro jufra cu krasi pa linji ja'i lo seljdi pe `#818`
##   .i le cipypau poi se lidne le vi pinka cu cipra le javni pe `reader_prose.nim` sepi'o lo
##       selci'a poi selfi'i le cipypau

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[os, osproc, sequtils, strutils, tables, unittest]

import crier

import ../../src/ricysoho/prose
import ./[reader_messages, reader_prose]


const  # lo stodi pe le cipra pe le prosa pe la lojban.
  DIRECTORY_PROJECT = currentSourcePath().parentDir.parentDir.parentDir
    ## le genja be le vi selgu'a
  RECORDS = ["README.md", "PROVENANCE.md", "GLOSSARY.md"]
    ## le vreji poi `english.nim` tcidu ke'a
    ##   .i ro le vreji cu zvati le genja be le vi selgu'a
  EXTENSIONS_SOURCE = [".nim", ".nimble", ".html"]
    ## lo klesi be lo datnyvei poi le cipra be lo gadri cu tcidu lo pinka pe ke'a ne'i le vi selgu'a
  COUNT_TEXTS_LEAST = 5000
    ## le klani be lo selci'a poi le cipra cu tcidu ke'a na mleca le vi namcu
    ##   .i se ki'u bo le cipra cu fliba va'o lo nu le tcidu cu tcidu so'u selci'a
  COUNT_LINES_LEAST = 12000
    ## le klani be lo linji poi le cipra be lo nu punji cu cipra ke'a na mleca le vi namcu
    ##   .i se ki'u bo le cipra cu fliba va'o lo nu le cipra cu cipra so'u linji
  COUNT_MESSAGES_LEAST = 230
    ## le klani be lo notci pe le samtci be'o poi le cipra cu tcidu ke'a na mleca le vi namcu
    ##   .i se ki'u bo le cipra cu fliba va'o lo nu le tcidu cu facki so'u notci
  COUNT_ERRORS_SHOWN = 40
    ## le klani be lo srera poi le flicipypau cu ciska ke'a na zmadu le vi namcu
  MESSAGES = constructMessagesProject(DIRECTORY_PROJECT)  ## ro notci pe le samtci pe le vi selgu'a


proc pathsProse(): seq[string] =
  ## dunda ro datnyvei pe le vi selgu'a poi le cipra cu tcidu lo prosa pe ke'a
  ##   .i ro cmene be lo datnyvei cu selkra le genja be le vi selgu'a
  let (output, code) = execCmdEx("git -C " & DIRECTORY_PROJECT.quoteShell &
    " ls-files --cached --others --exclude-standard .")
  doAssert code == 0, "`git` cu bilga lo ka liste lo datnyvei pe le vi selgu'a .i ku'i `" & output &
      "`"
  for path in output.splitLines:
    if path in RECORDS or path.splitFile.ext in EXTENSIONS_SOURCE: result.add path


func textsRead(path, content: string): seq[string] =
  ## dunda lo selci'a poi le genturfa'i cu tcidu ke'a ne'i ro rospau pe le datnyvei
  ##   .i ro porsi be lo calyle'u cu se basti pa calyle'u
  for text in texts(path, content): result.add text.text.splitWhitespace.join(" ")


func readingMarked(text: Text): ReadingMarked =
  ## tcidu le selci'a ta'i lo nu sinxa ro srera
  ##   .i va'o lo nu le selci'a cu kunti kei le se tcidu cu kunti
  if text.text.strip.len > 0: text.text.readTextMarked else: ReadingMarked()


func faultsRead(path, content: string): seq[Fault] =
  ## dunda lo klesi be ro srera be lo nu punji lo selci'a fi lo linji ne'i le datnyvei
  let lines = content.splitLines
  var checked = 0
  for text in texts(path, content):
    for fault in text.faultsLayout(lines, text.readingMarked, checked): result.add fault.fault


func faultsJoinedRead(path, content: string): seq[Fault] =
  ## dunda lo klesi be ro srera be lo nu zo cu selvi'u ba lo tanru poi kalri ne'i le datnyvei
  for text in texts(path, content):
    for fault in text.faultsJoined(text.readingMarked): result.add fault.fault


func faultsNumbersRead(path, content: string): seq[Fault] =
  ## dunda lo klesi be ro namcu poi na mapti le javni be lo nu ciska lo lerfu pe `0` bi'o `9`
  for text in texts(path, content):
    for fault in text.faultsNumbers(text.readingMarked): result.add fault.fault


func faultsRunsRead(path, content: string): seq[Fault] =
  ## dunda lo klesi be ro namcu .e ro lerfu porsi poi vasru lo valsi pe `PA` .e lo lerfu valsi
  for text in texts(path, content):
    for fault in text.faultsRuns(text.readingMarked): result.add fault.fault


proc readingsProject(): tuple[readings: seq[(Text, ReadingMarked)], lines: Table[string,
    seq[string]]] =
  ## tcidu ro selci'a pe le vi selgu'a pa roi gi'e dunda ro linji pe ro datnyvei
  ##   .i le re flalu pe le cipra cu pilno le se tcidu
  for path in pathsProse():
    let content = readFile(DIRECTORY_PROJECT / path)
    result.lines[path] = content.splitLines
    for text in texts(path, content): result.readings.add (text, text.readingMarked)


let PROJECT = readingsProject()
  ## ro selci'a pe le vi selgu'a ge'u .e lo se tcidu pe le selci'a ge'u .e ro linji pe ro datnyvei


proc show(found: seq[Error]) =
  ## ciska lo stuzi .e lo krinu be lo pamoi srera be'o poi le klani be ke'a na zmadu
  ##     `COUNT_ERRORS_SHOWN`
  ##   .i `checkpoint` cu cusku ro stuzi ca po'o lo nu le cipra cu fliba
  for error in found[0 ..< min(found.len, COUNT_ERRORS_SHOWN)]:
    checkpoint error.toNotice.render(Form.Line)


func faultsMessage(message: Message): seq[Error] =
  ## dunda ro srera pe pa notci
  ##   .i lo stuzi be ro srera cu du le linji poi le notci cu cfari ne'i ke'a
  var found: seq[(Fault, string)]
  if not message.isRead: found.add (Fault.Unread, "")
  if not message.isClosed: found.add (Fault.Unclosed, "")
  if not message.isQuoted: found.add (Fault.Unspanned, "")
  let text = message.filled
  for error in text.errorsMessage & text.faultsNumbersMessage: found.add (error.fault, error.name)
  for (fault, name) in found:
    result.add Error(path: message.path, place: Place(line: message.line, column: 1),
      fault: fault, name: name)


suite "Internal: Prose of project, in lojban":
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
    for (prose, count) in [
        ("ni'o li pa cu namcu\n", 1), ("ni'o li 1 cu namcu\n", 0),
        ("ni'o li ni'u pa cu namcu\n", 1), ("ni'o li ni'u 1 cu namcu\n", 0),
        ("ni'o le renopa mlatu cu klama\n", 1), ("ni'o le 201 mlatu cu klama\n", 0),
        ("ni'o lo pa remoi mlatu cu klama\n", 2), ("ni'o lo pa boi remoi mlatu cu klama\n", 0),
        ("ni'o lo 02 mlatu cu klama\n", 1), ("ni'o li 0 pi 079 cu namcu\n", 0),
        ("ni'o li 2026 pi'e 11 pi'e vo cu detri\n", 1),
        ("ni'o li 2026 pi'e 11 pi'e 4 cu detri\n", 0), ("ni'o zo pa cu cmavo\n", 0),
        ("ni'o lo'u li pa le'u cu sitna\n", 0), ("ni'o lu li pa li'u cu sitna\n", 0),
        ("ni'o li 3.14 cu namcu\n", 0), ("ni'o li 1,000 cu namcu\n", 0),
        ("ni'o li 1,000.05 cu namcu\n", 0)]:
      checkpoint prose
      check faultsNumbersRead("README.md", prose).len == count  # `CLL 18.2` .e `CLL 18.6`

  test "Each run of number words or letters holds one kind, as boi parts a number from a letter":
    var found: seq[Error]
    for (text, marked) in PROJECT.readings: found.add text.faultsRuns(marked)
    found.show
    check found.len == 0  # `CLL 17.9`
    for (prose, count) in [
        ("ni'o no denpa bu\n", 1), ("ni'o no boi denpa bu\n", 0),
        ("ni'o le pa by. moi cu klama\n", 1), ("ni'o le pa boi by. moi cu klama\n", 0),
        ("ni'o le by. pa moi cu klama\n", 1), ("ni'o le by. boi pa moi cu klama\n", 0),
        ("ni'o by. cy. cu klama\n", 0), ("ni'o le pare moi cu klama\n", 0)]:
      checkpoint prose
      check faultsRunsRead("README.md", prose).len == count  # `CLL 17.9`

  test "Each message of code for its developers reads as lojban, with each value filled in":
    var
      found: seq[Error]
      count = 0
    for message in MESSAGES:
      if not message.isWorded: continue
      inc count
      found.add message.faultsMessage
    found.show
    check found.len == 0  # `Article XIII.2`
    check count >= COUNT_MESSAGES_LEAST  # `Article IX.3`

  test "Each kind of error has a sentence in lojban, one for each kind":
    var sentences: seq[string]
    for fault in Fault:
      let error = Error(fault: fault,
        name: if fault in {Fault.Refused, Fault.Stopped}: "sumti" else: "")
      checkpoint error.why
      check error.why.errorsMessage.len == 0  # `Article XIII.2`
      check error.why notin sentences
      sentences.add error.why

  test "Message is found in each call that writes one, in each joined piece and each constant":
    const found = constructMessages("x.nim", "const (A, B*) = (1, 2)\n" &
      "const NAME* {.used.} = \"mi\"\n" &
      "doAssert a == b, \"le `\" & c & \"` cu `\" & c & \"` .i \" & $d & \" mei\"\n" &
      "raise newException(ValueError, \"mi klama\")\n" &
      "quit NAME & \" cadzu\", 1\n" &
      "echo \"a\", $b\n" &
      "stderr.write \"b\"\n" &
      "stdout.writeLine(\"c\")\n" &
      "checkpoint \"d\"\n" &
      "report \"e\"\n" &
      "expectThat b, \"f\"\n" &
      "run.lines.add \"g\"\n" &
      "proc g() {.error: \"h\".}\n" &
      "const SYSTEM = [(\"i\", \"j\")]\n" &
      "if a: (for b in c: assert b, \"k\")\n" &
      "system.quit(errormsg = \"l\")\n" &
      "raiseAssert \"m\"\n" &
      "writeLine(stderr, \"n\")\n" &
      "raise (ref ValueError)(msg: \"o\")\n" &
      "quit(if a: \"p\" else: \"q\")\n" &
      "echo (case a\n  of 1: \"r\"\n  else: \"s\")\n" &
      "assert(a): \"t\"\n" &
      "discard \"u\"  # doAssert a, \"v\"\n" &
      "report \"[Suite] w\"\n" &
      "lines.add \"x\"\n" &
      "doAssert a\n")
    check found.mapIt(it.filled) == @["le `X` cu `X` .i 5 mei", "mi klama", "mi cadzu", "a5",
      "b", "c", "d", "e", "f", "g", "h", "j", "k", "l", "m", "n", "o", "p", "q", "r", "s",
      "t"]  # `Article XIII.2`
    check found.mapIt(it.line) == @[3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19,
      20, 20, 21, 21, 24]

  test "Message holds words where a letter stands outside each quotation, or where it is unread":
    for (text, is_worded) in [("mi klama", true), ("`mi klama`", false), ("`a`: `b`", false),
        ("5 `a` cu", true), ("", false)]:
      checkpoint text
      check (path: "x.nim", line: 1, text: text).isWorded == is_worded  # `Article XIII.2`

  test "Message is refused at its line where it is English, unread, open or names a thing bare":
    const
      sources = [
        ("quit \"mi klama\", 1", @[]),
        ("quit \"mi klama `\" & a & \"` .i li \" & $b & \" namcu\"", @[]),
        ("quit \"mi klama \" & name(\".a b\")", @[Fault.Unspanned]),
        ("quit \"mi klama `\" & a & \"` .i `\"", @[Fault.Unclosed]),
        ("quit \"The list is missing\"", @[Fault.Refused, Fault.Refused]),
        ("quit(if a: \"mi klama\" else: \"klama cu cu\")", @[Fault.Stopped]),
        ("let why = \"The list\"; quit why", @[Fault.Unread]),
        ("quit \"mi klama\".strip", @[Fault.Unread]),
        ("quit \"mi klama $1\" % [a]", @[Fault.Unread]),
        ("quit fmt\"mi klama {a}\"", @[Fault.Unread]),
        ("quit &\"mi klama {a}\"", @[Fault.Unread]),
        ("quit join(\"mi\", \"klama\")", @[Fault.Unread]),
        ("quit \"mi klama \" & (\"$1 a\" % [a])", @[Fault.Unread]),
      ]
      found = block:
        var messages: seq[seq[Message]]
        for (source, _) in sources: messages.add constructMessages("x.nim", "\n" & source)
        messages
    for k, (source, faults) in sources:
      checkpoint source
      var errors: seq[Error]
      for message in found[k]:
        check message.isWorded
        errors.add message.faultsMessage
      check errors.mapIt(it.fault) == faults  # `Article XIII.2`
      check errors.allIt(it.path == "x.nim" and it.place == Place(line: 2, column: 1))

  test "Selbri after be clause, me or kei takes cu, and selbri after name, pronoun or ku none":
    for (prose, count) in [
        ("ni'o lo nu lo mlatu be mi klama\n", 1), ("ni'o lo nu lo mlatu be mi cu klama\n", 0),
        ("ni'o lo nu lo mlatu be lo gerku ku klama\n", 1), ("ni'o lo nu le me zo zo sitna\n", 1),
        ("ni'o lo nu lo nu mi klama kei xamgu\n", 1),
        ("ni'o lo nu lo nu mi klama kei cu xamgu\n", 0), ("ni'o lo nu la .alis. klama\n", 0),
        ("ni'o lo nu mi klama\n", 0), ("ni'o lo nu lo mlatu ku klama\n", 0),
        ("ni'o lo nu lo mlatu be mi na klama\n", 0)]:
      check faultsJoinedRead("README.md", prose).len == count  # `#890`

  test "Span reads as one name, quoted by la'o; link as its text; emphasis mark not at all":
    let texts = textsRead("README.md",
      "lo datnyvei `grammar.nim` cu **xamgu**\n\n- [lo vlaste](GLOSSARY.md) cu _barda_\n")
    check texts ==
      @["lo datnyvei la'o gy. grammar.nim .gy. cu xamgu", "lo vlaste cu barda"]  # `#818`

  test "Span that holds word of delimiter takes next delimiter":
    check textsRead("README.md", "`gy` cu lerfu") == @["la'o ky. gy .ky. cu lerfu"]  # `#818`

  test "Line that gives the address of a named link reads not, and a sentence that opens so does":
    check textsRead("README.md", "[a]: https://claude.ai/b\n\nmi klama\n") == @["mi klama"]
    check textsRead("README.md", "[a]: mi klama\n").len == 1

  test "Title, table, quotation and fenced code read not; each list item reads alone":
    let texts = textsRead("README.md", "# barda\n\n| a | b |\n> zoi\n\n```\nnaku\n```\n" &
      "- mi klama\n- do cadzu\nle zarci\n")
    check texts == @["mi klama", "do cadzu le zarci"]  # `english.nim`

  test "Field check reads by name reads not: term and Avoid of glossary, citation of test":
    check textsRead("GLOSSARY.md", "**gismu**:\nlo jicmu valsi\n_Avoid_: root\n") ==
      @["lo jicmu valsi"]  # `#817`
    check textsRead("PROVENANCE.md", "mi cipra ti. Verified by `suites/test_x.nim`.\n") ==
      @["mi cipra ti. ."]  # `#817`
    check textsRead("PROVENANCE.md", "Verified by `atlas changed`.\n") ==
      @["Verified by la'o gy. atlas changed .gy. ."]  # `#817`
    check textsRead("PROVENANCE.md", "mi cipra ti. Verified by\n`suites/test_x.nim`.\n") ==
      @["mi cipra ti. Verified by la'o gy. suites/test_x.nim .gy. ."]  # `#817`

  test "Error names its place in its file":
    let found = texts("README.md", "mi klama\nlo cu xamgu\n")[0].errors
    check found.len > 0  # `#818`
    check found.allIt(it.place.line == 2)  # `#818`

  test "Word erasure erases, and fa'o with what follows it, count as errors of prose":
    check texts("README.md", "mi klama si cadzu\n")[0].errors.anyIt(
      it.name == "erasure")  # `CLL 19.13`
    check texts("README.md", "mi klama su do cadzu\n")[0].errors.anyIt(
      it.name == "su")  # `CLL 19.13`
    check texts("README.md", "mi klama fa'o do\n")[0].errors.anyIt(it.name == "faho")  # `CLL 19.15`
    check texts("README.md", "zo si cmavo\n")[0].errors.len == 0  # `CLL 19.10`

  test "Word zo before span is refused, since zo would quote la'o that suite adds":
    let found = texts("README.md", "zo `se` cmavo\n")[0].errors
    check found.anyIt(it.fault == Fault.Unquoted and
      it.place == Place(line: 1, column: 4))  # `#818`

  test "Comment reads as one text; string, character and quoted name holding # read not":
    let source = "## mi klama\n##   le zarci\nlet a = \"# no\"  # do cadzu\nlet b = '#'\n" &
      "const c = \"\"\"\n# no\n\"\"\"\nlet `#d` = 1\n#[ ko sipna ]#\n# mi\n## do\n"
    check textsRead("x.nim", source) ==
      @["mi klama le zarci", "do cadzu", "ko sipna", "mi", "do"]  # `#818`

  test "Line holding marker alone keeps comment going, so its text goes on past that line":
    check textsRead("x.nim", "## mi klama\n##\n##   .i do cadzu\n") ==
      @["mi klama .i do cadzu"]  # `#818`

  test "List marker opening line of comment reads not, as marker of list item in record":
    check textsRead("x.nim", "## mi klama\n##   - do cadzu\n##   1. ko sipna\n") ==
      @["mi klama do cadzu ko sipna"]  # `english.nim`

  test "Row of table inside comment reads each cell as text; rule of table reads not":
    check textsRead("x.nim", "## | `EBNF` | lo javni |\n## |------|---|\n") ==
      @["la'o gy. EBNF .gy.", "lo javni"]  # `knoller`

  test "Comment of page reads as one text, its lines joined":
    check textsRead("pages/x.html", "<p>no</p>\n<!-- mi\n  klama -->\n") == @["mi klama"]  # `#818`

  test "Heading of record reads, save title and heading that check reads by name":
    check textsRead("README.md", "# barda\n\n## Standards\n\n## ni'o ni'o ni'o lo krasi\n") ==
      @["ni'o ni'o ni'o lo krasi"]  # `#818`

  test "Line opens heading where space or its end follows marks, so number of issue is prose":
    check textsRead("README.md", "mi klama\n#795 do cadzu\n#!fix\n") ==
      @["mi klama #795 do cadzu #!fix"]  # `markdown.nim`
    check textsRead("README.md", "mi klama\n###### do cadzu\nko sipna\n#\nti xamgu\n") ==
      @["mi klama", "ko sipna", "ti xamgu"]  # `markdown.nim`
    # ze sinxa na cfari pa stedu
    #   .i pa calyle'u ka'e bavla'i lo sinxa
    check textsRead("README.md", "mi klama\n####### do cadzu\n##\tmi citka\nko sipna\n") ==
      @["mi klama ####### do cadzu", "mi citka", "ko sipna"]  # `markdown.nim`

  test "Sentence that opens inside line is refused, save one inside quotation or after zo":
    check faultsRead("x.nim", "## mi klama .i do cadzu\n") == @[Fault.Middle]  # `#818`
    check faultsRead("x.nim", "## mi klama\n##   .i do cadzu\n").len == 0  # `#818`
    check faultsRead("x.nim", "## mi cusku lu mi klama .i do cadzu li'u\n").len == 0  # `#818`
    check faultsRead("x.nim", "## zo .i cmavo\n").len == 0  # `#818`
    check faultsRead("x.nim", "## mi klama to do cadzu .i mi sipna toi\n") ==
      @[Fault.Middle]  # `#818`
    check faultsRead("x.nim", "## mi klama to do cadzu\n##   .i mi sipna toi\n").len == 0  # `#818`
    check faultsRead("x.nim", "x = 1  # .i mi klama\n").len == 0
    check faultsRead("x.nim", "let a = 1  # mi klama .i do cadzu\n") == @[Fault.Middle]
    check faultsRead("README.md", "ni'o mi klama .i do cadzu\n") ==
      @[Fault.Middle]  # `#818`
    check faultsRead("x.nim", "## | `a` | lo javni .i ro valsi |\n") ==
      @[Fault.Middle]  # `#818`
    check faultsRead("x.nim", "## | `a` | lo javni   |\n## |     | .i ro valsi |\n").len ==
      0  # `#818`

  test "Later sentence stands two past first line, and broken line four past its own":
    check faultsRead("x.nim", "## mi klama\n## .i do cadzu\n") == @[Fault.Indent]  # `#818`
    check faultsRead("x.nim", "## mi klama\n##     .i do cadzu\n") == @[Fault.Indent]  # `#818`
    check faultsRead("x.nim", "## mi klama le\n##     zarci\n" &
      "##   .i do cadzu le\n##       dinju\n").len == 0  # `#890`
    check faultsRead("x.nim", "## mi klama le\n##   zarci\n") == @[Fault.Indent]  # `#890`
    check faultsRead("x.nim", "## mi klama\n##   .i do cadzu le\n##     dinju\n") ==
      @[Fault.Indent]  # `#890`
    check faultsRead("README.md", "ni'o mi klama le\n    zarci\n" &
      "  .i do cadzu le\n      dinju\n").len == 0  # `#890`
    check faultsRead("README.md", "ni'o mi klama le\n  zarci\n") == @[Fault.Indent]  # `#890`
    check faultsRead("README.md", "ni'o mi klama\n.i do cadzu\n") == @[Fault.Indent]  # `#818`
    check faultsRead("README.md", "- ny.mai mi klama le\n      zarci\n" &
      "  .i do cadzu le\n      dinju\n").len == 0  # `#890`
    check faultsRead("pages/x.html", "<!-- mi klama\n       .i do cadzu -->\n").len == 0  # `#818`
    check faultsRead("pages/x.html", "<!-- mi klama le\n         zarci -->\n").len == 0  # `#890`

  test "Paragraph of record opens with ni'o, bullet with ny.mai, and definition bare":
    check faultsRead("README.md", "mi klama\n") == @[Fault.Opening]  # `#818`
    check faultsRead("README.md", "ni'o mi klama\n").len == 0  # `#818`
    check faultsRead("README.md", "# barda\n\nni'o mi klama\n") == @[Fault.Opening]  # `#818`
    check faultsRead("README.md", "# barda\n\nni'o ni'o ni'o mi klama\n\nni'o do cadzu\n").len ==
      0  # `#818`
    check faultsRead("README.md", "- mi klama\n") == @[Fault.Opening]  # `#818`
    check faultsRead("README.md", "- ny.mai mi klama\n").len == 0  # `#818`
    check faultsRead("GLOSSARY.md", "**gismu**:\nni'o lo jicmu valsi\n"
        ) == @[Fault.Opening]  # `#818`
    check faultsRead("GLOSSARY.md", "**gismu**:\nlo jicmu valsi\n_Avoid_: root\n").len ==
      0  # `#818`

  test "Heading opens with three ni'o, and heading a level below with two":
    check faultsRead("README.md", "## lo krasi\n") == @[Fault.Opening]  # `#818`
    check faultsRead("README.md", "## ni'o ni'o ni'o lo krasi\n### ni'o ni'o lo papri\n").len ==
      0  # `#818`
    check faultsRead("README.md", "### ni'o ni'o ni'o lo papri\n") == @[Fault.Opening]  # `#818`

  test "Later paragraph of comment opens with ni'o, first bare, and banner with its run":
    check faultsRead("x.nim", "## mi klama\n##\n## ni'o do cadzu\n").len == 0  # `#818`
    check faultsRead("x.nim", "## mi klama\n##\n## .i do cadzu\n") ==
      @[Fault.Bare, Fault.Indent]  # `#818`
    check faultsRead("x.nim", "## ni'o mi klama\n") == @[Fault.Opening]  # `#818`
    check faultsRead("x.nim", "## | `a` | lo javni |\n##\n## ni'o mi klama\n").len == 0  # `#818`
    check faultsRead("x.nim", "#[ lo nu tcidu ]#\n") == @[Fault.Opening]  # `#818`
    check faultsRead("x.nim", "#[ ni'o ni'o ni'o lo nu tcidu ]#\n").len == 0  # `#818`
