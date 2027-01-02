## Hold what line of menu says to table of settings and acts: which row it gives, and what row runs.
##   `tests/browser/suite_page.nim` holds that page does what row says.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[sequtils, strutils, unittest]

import ../../app/[lines, settings]


const  #  Hold acts by what follows their name, written apart from table.
  ACTIONS_WRITTEN = [
    Action.Find, Action.Open, Action.Read, Action.Sample, Action.Tag, Action.Untag,
    Action.Write,
  ]
    ## Hold each act that takes words.
  ACTIONS_PRESSED = [
    Action.Ask, Action.Clear, Action.Copy, Action.KeepAll, Action.Listen, Action.Menu,
    Action.Report, Action.Restore, Action.Change, Action.Sizes,
  ]
    ## Hold each act that takes nothing.
  WORDS_WRITTEN = [
    "cukta", "Cukta datnyvei", "selci'a", "https://a.org/b?c=d&e", "notes/text.md", "la .alis.",
    "3 on high", "tag tag", "(draft) notes", "\"a\" b", "a \"b\"", "“a” b", ":) milk",
  ]
    ## Hold words that person can type after name of act; each stays as typed.
  QUERIES = [
    "", " ", "cukta", "book of red", "on", "off", "high", "claude", "undo", "yes", "next", "8461",
    "flip", "#", "\"", "(", "taggers of books",
  ]
    ## Hold queries that name no act, though some hold words that `tailor` reads elsewhere.


func rows(line: string): seq[string] =
  ## Write each row that line gives, as person would type it; `…` closes row of act alone.
  initSettings[Action]().offers(line).mapIt(it.toLine & (if it.is_whole: "" else: "…"))



suite "Internal: Lines":
  test "act with its words is one whole row, and its words stay as person typed them":
    for action in ACTIONS_WRITTEN:
      for words in WORDS_WRITTEN:
        for line in [$action & " " & words, "  " & ($action).toUpperAscii & "  " & words & " "]:
          checkpoint line
          check line.rows == @[$action & " " & words]


  test "marks around all words, and dash before them, are none of them":
    check "find \"read book\"".rows == @["find read book"]
    check "find “read book”".rows == @["find read book"]
    check "tag - cukta".rows == @["tag cukta"]


  test "setting takes each value that its table lists, and no other":
    for (line, expected) in [
      ("times on", @["times on"]), ("times flip", @["times on"]),
      ("lines behind", @["lines behind"]), ("lines flip", @["lines behind"]), ("lines on", @[]),
      ("effort xhigh", @["effort xhigh"]),
      ("port 9000", @["port 9000"]), ("port 65535", @["port 65535"]), ("port 65536", @["port …"]),
      ("port x", @["port …"]), ("service chat", @["service chat"]), ("service bard", @[]),
      ("model anthropic/claude-opus-5.5", @["model anthropic/claude-opus-5.5"]),
    ]:
      checkpoint line
      check line.rows == expected


  test "setting with short list gives row for each value that opens as line ends":
    check "effort".rows == ["xhigh", "low", "medium", "high", "max"].mapIt("effort " & it)
    check "effort m".rows == @["effort medium", "effort max"]
    check "times o".rows == @["times off", "times on"]


  test "name of setting alone gives value that stands first, so Enter changes nothing":
    for (line, standing) in [
      ("effort low", "effort low"), ("times on", "times on"), ("lines behind", "lines behind"),
      ("service openrouter", "service openrouter"),
    ]:
      let
        offer = initSettings[Action]().offers(line)[0]
        chosen = initSettings[Action]().ran(offer.action, [initThing(offer.words)]).state
      checkpoint line
      check chosen.offers($offer.action)[0].toLine == standing


  test "name alone, whole or in part, gives row that waits for words":
    check "ta".rows == @["tag …"]
    check "tag".rows == @["tag …"]
    check "tag ".rows == @["tag …"]
    check "un".rows == @["untag …"]
    check "s".rows == @["service …", "sample …"]
    check "drop".rows == @["untag …"]  # other word for same act


  test "act that takes nothing gives no row, since menu finds it by words that it shows":
    for action in ACTIONS_PRESSED:
      checkpoint $action
      check ($action).rows.len == 0
      check action.isCalled($action)
    check Action.Ask.isCalled("sugg")  # other word for same act
    check not Action.Ask.isCalled("sk")


  test "query that names no act gives no row":
    for query in QUERIES:
      checkpoint query
      check query.rows.len == 0


  test "row reads back as itself, for each act and each value":
    for action in Action:
      let lines =
        if action in ACTIONS_WRITTEN: @[$action & " cukta"]
        elif action in ACTIONS_PRESSED: @[]
        else: ($action).rows.filterIt(not it.endsWith("…"))
      for line in lines: check line.rows == @[line]
