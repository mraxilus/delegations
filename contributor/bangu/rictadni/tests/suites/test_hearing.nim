## Hold what page makes of words that speech of browser writes.
##   `tests/browser/suite_page.nim` holds that page then does it.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, unittest]

import ../../app/hearing



suite "Internal: Hearing":
  test "line stays line as speech wrote it, save for mark at its end":
    for (text, line) in [
      ("tag cukta", "tag cukta"), (" Open notes/text.md. ", "Open notes/text.md"),
      ("Undo.", "Undo"), ("find a book?", "find a book"), ("close friend", "close friend"),
      ("take two books", "take two books"), ("next of kin", "next of kin"), ("", ""),
      ("keep all", "keep all"), ("back", "back"), ("undo, please.", "undo"),
      ("Please find a book", "find a book"), ("please", "please"),
    ]:
      checkpoint text
      check text.toHeard(is_writing = false) == Heard(asked: Asked.Line, words: line)


  test "words that work page do so alone, in any case":
    for (text, asked) in [
      ("Next.", Asked.Next), ("previous", Asked.Previous), ("Take it", Asked.Take),
      ("close", Asked.Close), ("close the menu", Asked.Close), ("Close card.", Asked.Close),
      ("Next, please.", Asked.Next), ("Never mind.", Asked.Close), ("stop listening", Asked.Stop),
      ("done", Asked.Done), ("Keep it.", Asked.Keep), ("remove it", Asked.Drop),
    ]:
      checkpoint text
      check text.toHeard(is_writing = false) == Heard(asked: asked)


  test "place in list goes by each way that speech writes it":
    for (text, at) in [
      ("take one", 0), ("Take 2.", 1), ("take to", 1), ("number four", 3), ("take for", 3),
      ("pick the", -1), ("take 12", 11), ("take ninth", 8), ("take zero", -1),
      ("take ten", 9), ("take the second one", 1), ("take number two", 1), ("Take two, please", 1),
      ("take the one", 0), ("take 00", -1),
    ]:
      checkpoint text
      let heard = text.toHeard(is_writing = false)
      if at < 0: check heard.asked == Asked.Line
      else: check heard == Heard(asked: Asked.Take, at: some(at))


  test "while person writes, each line is words of text, until they end it":
    check "Write Alice was, so.".toHeard(is_writing = false) ==
        Heard(asked: Asked.Write, words: "Alice was, so.")
    for text in ["write", "Write.", "write:"]:
      check text.toHeard(is_writing = false) == Heard(asked: Asked.Write)
    check "Write: so please".toHeard(is_writing = false) ==
        Heard(asked: Asked.Write, words: "so please")
    for text in ["Take one.", "close", "next", "write it", "tag cukta"]:
      check text.toHeard(is_writing = true) == Heard(asked: Asked.Write, words: text)
    check "Done.".toHeard(is_writing = true) == Heard(asked: Asked.Done)
    check "stop".toHeard(is_writing = true) == Heard(asked: Asked.Stop)
    for is_writing in [true, false]:
      check "Scratch that.".toHeard(is_writing) == Heard(asked: Asked.Scratch)


  test "words name control whole, or open its name":
    check ["keep", "all"].isNaming("Keep all", is_whole = true)
    check not ["keep"].isNaming("Keep all", is_whole = true)
    check ["keep"].isNaming("Keep all", is_whole = false)
    check ["ci'a"].isNaming("ci'a", is_whole = true)
    check ["selci'a", "éa", "2"].isNaming("Selci’a · “Éa” × 2", is_whole = true)
    check not ["rab"].isNaming("rabbit she follows", is_whole = false)
    check ["the", "menu"].isNaming("Menu", is_whole = true)
    check not ["the"].isNaming("The menu", is_whole = false)
    for is_whole in [true, false]:
      check not newSeq[string]().isNaming("Keep all", is_whole)
      check not ["keep", "all", "of"].isNaming("Keep all", is_whole)


  test "word that opens stands before name, and never alone":
    for (said, named) in [
      (@["open", "the", "menu"], @["menu"]), (@["press", "keep", "all"], @["keep", "all"]),
      (@["open"], @[]), (@["menu", "open"], @[]), (@[], @[]),
    ]:
      check said.toOpened == named
