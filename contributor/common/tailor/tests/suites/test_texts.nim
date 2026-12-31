## Test reader of text: literal reads back, node knows its place, and broken one loses itself alone.

{.experimental: "strictFuncs".}

import std/[options, random, sequtils, strutils, unittest]

import ../../src/tailor/[parameters, places, texts, words]


const SAMPLES = 400  #  Count random literals.


suite "Internal: Texts":
  test "literal of each byte reads back":
    var problems: seq[Problem]
    for letter in char.low .. char.high:
      let spans = toLiteral("a" & letter & "b").readSpans(problems)
      check spans.len == 1 and spans[0].is_literal and spans[0].word == "a" & letter & "b"
    check problems.len == 0


  test "random literal reads back":
    var generator = initRand(0)
    for _ in 1..SAMPLES:
      let text = newSeqWith(generator.rand(40), char(generator.rand(255))).join
      var problems: seq[Problem]
      check text.toLiteral.readSpans(problems).mapIt(it.word) == @[text]
      check problems.len == 0


  test "node knows its bytes, past comment and nested list":
    const text_nested = "(a #b (c# (d 12) \"e f\")\n(g)"
    var problems: seq[Problem]
    let spans = text_nested.readSpans(problems)
    check problems.len == 0
    check spans.mapIt(text_nested[it.first ..< it.stop]) ==
        @["(a #b (c# (d 12) \"e f\")", "a", "(d 12)", "d", "12", "\"e f\"", "(g)", "g"]
    check spans.words(0).mapIt(it.word) == @["a", "", "e f"]
    check spans.findLists("d") == @[2] and spans.findLists("12").len == 0


  test "broken byte is named at its line, and nodes past it still count":
    for (text, line, count) in [("(a)\n) (b)", 2, 4), ("(a \"b\n c)", 1, 3), ("(a\n#b c", 2, 2),
        ("(a (b)", 1, 4)]:
      var problems: seq[Problem]
      let spans = text.readSpans(problems)
      check problems.len >= 1 and problems[0].line == line
      check spans.len == count


  test "each problem names its line, also where list that stayed open stands before others":
    for (text, lines) in [("(a\n)\n)\n(b\n\"c", @[3, 5, 4]), (")\n\n)\n(\n(\n)\n)\n)", @[1, 3, 8]),
        ("(\n(\n(\n\"", @[4, 1, 2, 3]), ("\n\n#", @[3])]:
      var problems: seq[Problem]
      discard text.readSpans(problems)
      checkpoint text
      check problems.mapIt(it.line) == lines


  test "node knows its line, past comment, literal and blank ones":
    const text = "#a\nb# (c\n\n \"d\"\r\n(e 1)\n) f"
    var problems: seq[Problem]
    let spans = text.readSpans(problems)
    check spans.mapIt(it.line) == @[2, 2, 4, 5, 5, 5, 6]
    check spans.allIt(it.line == text[0 ..< it.first].count('\n') + 1)


  test "each byte that parts words is passed, and text of random bytes comes to its end":
    # Byte that no branch of reader takes would hold it at one place for ever.
    for blank in Whitespace:
      var problems: seq[Problem]
      let spans = (blank & "(a" & blank & "b)" & blank).readSpans(problems)
      check problems.len == 0 and spans.mapIt(it.word) == @["", "a", "b"]
    var generator = initRand(0)
    for _ in 1..SAMPLES:
      let text = "(" & newSeqWith(generator.rand(300), char(generator.rand(255))).join
      var problems: seq[Problem]
      let spans = text.readSpans(problems)
      check spans.len <= text.len and spans.allIt(it.first < it.stop and it.stop <= text.len)


suite "Internal: Parameters":
  test "each parameter reads back from its text":
    let parameters = [
      initThing("clock"), initPlace(Point(x: 3, y: 700)), initDirection(Direction.Up),
      initAmount(0), initAmount(12), initAmount(-3, is_step = true), initAmount(0, is_step = true),
      initAmount(2.5), initAmount(1e-13), initAmount(0.5, is_step = true),
      initText("a \"b\" (c)")
    ]
    for parameter in parameters:
      var problems: seq[Problem]
      let spans = parameter.toText.readSpans(problems)
      check spans.len == 1
      let read = Slot(kind: parameter.kind).toParameter(spans[0])
      check read.value.isSome and read.value.get == parameter


  test "name of thing reads back, whatever somebody typed":
    var
      generator = initRand(1)
      names = @["clock", "notes/plan.md", "Alice's Adventures", "la .alis.", "notes (old).md",
        "https://e.org/a?b=1#c", "45", "", " ", "жук", "a\"b", "[x]", "+1"]
    for _ in 1..SAMPLES: names.add newSeqWith(generator.rand(1..12), char(generator.rand(255))).join
    for name in names:
      var problems: seq[Problem]
      let spans = initThing(name).toText.readSpans(problems)
      checkpoint name
      check problems.len == 0 and spans.len == 1 and spans[0].word == name
    for name in ["clock", "notes/plan.md", "45", "line2"]: check initThing(name).toText == name


  test "word that is no parameter says what slot takes":
    for (kind, word) in [(Kind.Place, "40"), (Kind.Place, "x"), (Kind.Direction, "north"),
        (Kind.Amount, "+"), (Kind.Amount, "1.5.2"), (Kind.Amount, "--2"), (Kind.Amount, ""),
        (Kind.Amount, "+="), (Kind.Amount, "+=-2"), (Kind.Amount, "=2")]:
      let read = Slot(kind: kind).toParameter(Span(word: word))
      check read.value.isNone and read.problem[Language.English].len > 0


  test "sign alone steps amount that never goes below zero, and is part of any other one":
    for (word, low, amount, is_step) in [
      ("2.5", 0.0, 2.5, false), ("2.5", -1.0, 2.5, false), ("-2", 0.0, -2.0, true),
      ("-2", -1.0, -2.0, false), ("+2", 0.0, 2.0, true), ("+2", -1.0, 2.0, false),
      ("+=0.1", 0.0, 0.1, true), ("+=0.1", -1.0, 0.1, true), ("-=2", 0.0, -2.0, true),
      ("-=2", -1.0, -2.0, true)
    ]:
      let read = Slot(kind: Kind.Amount, low: low, high: 9).toParameter(Span(word: word))
      checkpoint word & " " & $low
      check read.value.get.amount == amount and read.value.get.is_step == is_step


  test "amount has text of its own in lojban":
    for (amount, text) in [
      ("26", "26"), ("-2.5", "ni'u 2 pi 5"), ("3E18", "18 gei 3"),
      ("-2.5E-13", "ni'u 13 gei ni'u 2 pi 5")
    ]:
      check amount.inLojban == text  # Power stands first (CLL 18.104).
