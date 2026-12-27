## Hold NIF of suggestions to its laws: written text reads back whole, and other text is refused.
##   No schema reads NIF, so these laws hold its shape (CONTRIBUTOR.md, Data).
##   `readModule` of `ricysoho` reads each text here, and that project tests it against NIF 2027.
##   Suite runs natively and compiled to JavaScript, since page reads this form.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, random, strutils, unittest]

import ricysoho

import ../../src/rictadni/[nif, suggestions]
import ../../src/rictadni/lists/gismu


const  #  Fix samples, bounds and header that laws read.
  SAMPLES = 1000  ## Count random lists of suggestions that read back, seeded.
  BYTES_GLOSS_MAX = 40  ## Bound bytes of random gloss, any byte among them.
  LEVELS_DEEP = 200_000
    ## Count levels of nested node, which crash reader that calls itself once for each level.
  HEADER = "(.nif27)\n(.lang \"rictadni-1\")\n"  ## Hold header, written apart from library.
  WORDS_GISMU = block:  ## Hold every gismu of list, by index; loop, since `mapIt` needs default.
    var words: seq[Word]
    for i, entry in LIST_GISMU:
      if entry.word.isGismu: words.add Word(i)
    words


func suggest(gismu, gloss: string, confidence = none(int)): Suggestion =
  ## Build suggestion of gismu, which suite writes as listed.
  Suggestion(gismu: gismu.word.get, gloss: gloss, confidence: confidence)


proc suggestRandom(): Suggestion =
  ## Draw suggestion: any gismu of list, gloss of any bytes, and confidence or none.
  result.gismu = WORDS_GISMU.sample
  for _ in 1..rand(BYTES_GLOSS_MAX): result.gloss.add char(rand(255))
  if rand(3) > 0: result.confidence = some(rand(1..99))



suite "Internal: NIF of suggestions":
  test "suggestion is one node to line: gismu, gloss, and percent where model gave one":
    check newSeq[Suggestion]().toNif == HEADER  # none, so header alone
    check [suggest("cukta", "book", some(80)), suggest("ractu", "rabbit")].toNif ==
        HEADER & "(stidi \"cukta\" \"book\" 80)\n(stidi \"ractu\" \"rabbit\")\n"
    check [suggest("cukta", "a (\"b\") \\ 'c'\n@ #:\x7F")].toNif == HEADER &
        "(stidi \"cukta\" \"a \\28\\22b\\22\\29 \\5C \\27c\\27\\0A\\40 #:\\7F\")\n"  # NIF 2027


  test "any suggestions written read back whole":
    randomize(0)
    for _ in 1..SAMPLES:
      var suggestions: seq[Suggestion]
      for _ in 1..rand(4): suggestions.add suggestRandom()
      let read = suggestions.toNif.readSuggestions
      check read.is_read and read.suggestions == suggestions  # each field, each byte of gloss
    for byte in 0..255:
      let suggestions = @[suggest("cukta", $char(byte), some(5))]
      check suggestions.toNif.readSuggestions.suggestions == suggestions  # each byte alone


  test "space between nodes means nothing, as in any NIF":
    let read = "(.nif27) (.lang \"rictadni-1\")\n\n (stidi \"cukta\"\n\"book\"\t80 )"
        .readSuggestions
    check read.is_read and read.suggestions == @[suggest("cukta", "book", some(80))]


  test "text that is no such NIF is refused whole, and problem names what is wrong":
    for (text, named) in [
      ("", "`(.nif27)`"), ("cukta\n", "`(.nif27)`"),
      ("(.nif27)\n", "rictadni-1"), ("(.nif27)\n(.lang \"cll-21.1\")\n", "cll-21.1"),
      ("(.nif27)\n(.lang \"rictadni-2\")\n", "rictadni-2"),
      ("(.nif27)\n(.vendor \"rictadni-1\")\n", "`.lang`"),
      ("(.nif27)\n(.lang \"rictadni-1\" 2)\n", "`.lang`"),
      (HEADER & "(stidi \"cukta\" \"book\" 80", "`)`"),
    ]:
      let read = text.readSuggestions
      check not read.is_read and named in read.problem
    let read = (HEADER & "(stidi \"cukta\" \"book\" " & "9".repeat(30) & ")\n").readSuggestions
    check not read.is_read and read.problem.startsWith("Text should read as NIF")  # past `int`
    for node in ["(stidi)", "(stidi \"cukta\")", "(stidi \"cukta\" \"book\" 80 1)",
        "(stidi cukta \"book\")", "(stidi \"cukta\" book)", "(stidi \"cukta\" 80)",
        "(stidi \"cukta\" \"book\" \"80\")", "(stidi \"cukta\" \"book\" 0)",
        "(stidi \"cukta\" \"book\" 100)", "(stidi \"cukta\" \"book\" -5)",
        "(stidi \"datna\" \"g\")", "(stidi \"se\" \"g\")", "(stidi \"datnyvreji\" \"g\")",
        "(tcita \"cukta\" \"book\")", "\"cukta\""]:
      for at in 0..2:  # each place among two good nodes
        var nodes = @["(stidi \"cukta\" \"book\")", "(stidi \"ractu\" \"rabbit\" 5)"]
        nodes.insert(node, at)
        let read = (HEADER & nodes.join("\n") & "\n").readSuggestions
        check not read.is_read and "node `" & $(at + 1) & "`" in read.problem  # good ones go too


  test "text nested deep is refused as any other, and ends no program":
    let read = (HEADER & "(stidi ".repeat(LEVELS_DEEP) & ")".repeat(LEVELS_DEEP)).readSuggestions
    check not read.is_read and "node `1`" in read.problem
