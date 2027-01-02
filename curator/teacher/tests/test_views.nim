discard """
action: run
targets: "c js"
cmd: "nim $target --hints:off -d:testing $options $file"
matrix: "-d:teacher.modulus=5"
"""
## Verify that views go into text and come back, each by its identifier, and no other byte moves.
##   Plain list of views is reference, and each random change meets both.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, random, sequtils, strutils, unittest]

import bouncer
import pkg/tailor/texts
from pkg/tailor/words as spoken import nil

import ../app/[
  shown,
  views,
]
import ../src/works except Span


const
  CHANGES = 400  ## Count random changes of one text.
  TEXTS_RANDOM = 400  ## Count texts of random bytes.
  STEPS_TURN = 200  ## Count steps of slider in one turn of colours.
  VIEWS_HELD = 100  ## Hold fewest views that random texts should hold, so that each law meets some.
  VIEWS_MANY = 1000  ## Count views of large file, past what person keeps by hand.
  VIEW_WHOLE = "(view view_01h455vb4pex5vsknk084sn02q lace 0.25 copied built)"
  PIECES = [
    "(views 1 ", "(views 1\n", "\n", " ", ")", "(", "(view ", "# mine #", "#", "\"open", "\"shut\"",
    "lace", VIEW_WHOLE,
  ]  ## List pieces of random text, broken ones among them.

type User {.typeid: "user".} = object  ## Define other type, whose identifier no view takes.


proc viewRandom(): View =
  ## Give random view, whose turn is place of slider.
  result = View(
    id: initTypeId(View),
    work: rand(WorkDrawn.low..WorkDrawn.high),
    turn: float(rand(STEPS_TURN)) / float(STEPS_TURN),
  )
  for fault in Fault:
    if rand(3) == 0: result.faults.incl fault


func problems(node: string): seq[string] =
  ## Read what is wrong with node, in English.
  ("(views 1\n  " & node & "\n)").readViews.problems.mapIt(
    $it.line & " " & it.words[spoken.Language.English])


func said(message: Message): seq[string] = @["2 " & message.words(Language.English)]
  ## Give what page says of node that stands on second line.


randomize(0)



suite "Views":
  test "each random change leaves text that holds views of plain list, in its order":
    var
      text = ""
      listed: seq[View]
    for _ in 0..<CHANGES:
      case rand(3)
      of 0, 1:  # New view goes last.
        listed.add viewRandom()
        text = text.withView(listed[^1])
      of 2:  # View of same identifier takes place of old one.
        if listed.len == 0: continue
        let at = rand(listed.high)
        var view = viewRandom()
        view.id = listed[at].id
        listed[at] = view
        text = text.withView(view)
      else:
        if listed.len == 0: continue
        let at = rand(listed.high)
        text = text.withoutViews([listed[at].id])
        listed.delete at
      let read = text.readViews
      check read.views == listed
      check read.problems.len == 0
    check text.startsWith("(.nif27)\n(views 1\n  (view view_") and text.endsWith(")\n)\n")


  test "view comes and goes, and each other byte stays":
    let
      text = "# mine #\n(views 1   # these #\n  " & VIEW_WHOLE & " # best #\n)\n"
      view = viewRandom()
    check text.withView(view).withoutViews([view.id]) == text
    check text.withView(view) == text.replace("\n)\n", "\n  " & view.toText & "\n)\n")
    check "(views 1)".withView(view) == "(views 1\n  " & view.toText & ")"
    check "(views 1".withView(view).readViews.views == @[view]
    check text.withoutViews([view.id]) == text


  test "view reads as its node says":
    let view = ("(views 1 " & VIEW_WHOLE & ")").readViews.views[0]
    check view.work == Work.Lace and view.turn == 0.25
    check view.faults == {Fault.Copied, Fault.Built}
    check $view.id == "view_01h455vb4pex5vsknk084sn02q"
    check view.toText == VIEW_WHOLE


  test "broken view loses itself alone, and page says why":
    for (before, after, message) in [
      ("(view ", "(vew ", Message.LineViewNode),
      ("lace", "(lace)", Message.LineViewNode),
      ("view_01h", "user_01h", Message.LineViewIdentifier),
      ("view_01h", "view_81h", Message.LineViewIdentifier),
      ("view_01h455vb4pex5vsknk084sn02q ", "", Message.LineViewIdentifier),
      ("lace", "lase", Message.LineViewPicture),
      (" lace 0.25 copied built", "", Message.LineViewPicture),
      ("0.25", "1.25", Message.LineViewTurn),
      ("0.25", "quarter", Message.LineViewTurn),
      (" 0.25 copied built", "", Message.LineViewTurn),
      ("built", "bild", Message.LineViewFault),
    ]:
      let node = VIEW_WHOLE.replace(before, after)
      checkpoint "Node `" & node & "`."
      check node.problems[0..0] == message.said
      let other = viewRandom()
      check ("(views 1\n" & node & "\n" & other.toText & ")").readViews.views == @[other]
    check VIEW_WHOLE.problems.len == 0
    let twins = ("(views 1 " & VIEW_WHOLE & VIEW_WHOLE.replace("0.25", "0.5") & ")").readViews
    check twins.views.mapIt(it.turn) == @[0.25]
    check twins.problems.mapIt(it.words[spoken.Language.English]) ==
      @[Message.LineViewTwin.words(Language.English)]


  test "each line that holds no view is named, in order, and none goes in silence":
    let
      (one, two) = (viewRandom(), viewRandom())
      read = ("(.nif27)\n(views 1 loose words\n  " & one.toText & "\n  bare words\n  (vew)\n)\n" &
        two.toText & " past it\n)\n").readViews
      outside = spoken.nodeOutside("views")[spoken.Language.English]
      bare = spoken.words(spoken.Message.WordBare)[spoken.Language.English]
    check read.views == @[one]
    check read.problems.mapIt(it.line) == @[2, 4, 5, 7, 8]
    check read.problems.mapIt(it.words[spoken.Language.English]) == @[
      bare,
      bare,
      Message.LineViewNode.words(Language.English),
      outside,
      spoken.words(spoken.Message.ListClosed)[spoken.Language.English],
    ]
    for start in ["(views note)", "(views 1 2)", "(views \"5\")", "(views \"\")"]:
      check start.readViews.problems.mapIt(it.words[spoken.Language.English]) == @[bare]
    check "(views 1)\n(view".readViews.problems.mapIt(it.words[spoken.Language.English]) ==
      @[spoken.words(spoken.Message.ListOpen)[spoken.Language.English]]


  test "view without end gives up view that it swallowed":
    let other = viewRandom()
    check ("(views 1 " & VIEW_WHOLE[0..^2] & "\n" & other.toText & ")").readViews.views == @[other]


  test "view of file takes place of broken one that has its identifier, and moves no byte in vain":
    let
      mended = ("(views 1 " & VIEW_WHOLE & ")").readViews.views[0]
      broken = "(views 1\n  " & VIEW_WHOLE.replace("lace", "lase") & " # best #\n)\n"
      noted = "(views 1 " & VIEW_WHOLE.replace(" lace", " # for talk # lace") & ")"
    check broken.withView(mended) == broken.replace("lase", "lace")
    check noted.withView(mended) == noted
    check broken.withoutBroken == "(views 1\n  # best #\n)\n".replace("  #", " #")
    check noted.withoutBroken == noted
    let swallowed = "(views 1 " & VIEW_WHOLE[0..^2] & "\n" & viewRandom().toText & ")"
    check swallowed.withoutBroken == swallowed
    let list = "(views 1 two words\n  " & VIEW_WHOLE & "\n)\n# mine #\n"
    check ("(.nif27)\n" & list & "(view past)\nit\n").withoutBroken ==
      "(.nif27)\n" & list.replace(" two words", "")


  test "list inside list counts once":
    let read = ("(views 1 (views 1 " & VIEW_WHOLE & "))").readViews
    check read.views.len == 1
    check read.problems.mapIt(it.words[spoken.Language.English]) ==
      @[Message.LineViewNode.words(Language.English)]


  test "change goes out of text, and views that came past it stay":
    for _ in 0..<CHANGES:
      let
        given = newSeqWith(rand(1..4), viewRandom())
        before = "(views 1 # mine #\n)\n".withViews(given)
        file = newSeqWith(rand(3), viewRandom())
      var twin = viewRandom()  # File can hold other view of identifier that list has.
      twin.id = given[0].id
      let after = before.withoutViews([given[^1].id]).withViews(file & twin)
      check after.withoutChange(before, after) == before
      let
        late = viewRandom()
        gone = rand(given.high)
        text = after.withView(late).withoutViews([given[gone].id])
        expected = given.filterIt(it.id != given[gone].id or it.id == given[^1].id and
          given.len > 1) & late
      check text.withoutChange(before, after).readViews.views == expected


  test "file of many views joins with one read of each text":
    let views = newSeqWith(VIEWS_MANY, viewRandom())
    check "(views 1)".withViews(views).readViews.views == views


  test "identifier of other type builds no view":
    check not compiles(View(id: initTypeId(User)))
    check compiles(View(id: initTypeId(View)))


  test "any text takes view and gives it back, and keeps each other one":
    var held = 0
    for _ in 0..<TEXTS_RANDOM:
      var text = sample(["", "(views 1 "])  # Half of texts open list first, so that views count.
      for _ in 0..rand(9): text.add sample(PIECES)
      if rand(1) == 0: text.add viewRandom().toText & sample(PIECES)
      checkpoint "Text `" & text & "`."
      let (view, before) = (viewRandom(), text.readViews.views)
      held += before.len
      let kept = text.withView(view)
      check kept.readViews.views.filterIt(it.id == view.id) == @[view]
      check kept.withoutViews([view.id]).readViews.views == before
      for each in before:
        check text.withoutViews([each.id]).readViews.views == before.filterIt(it.id != each.id)
      let cleared = text.withoutBroken.readViews  # Button for broken views leaves each whole one.
      check cleared.views == before
      check not cleared.problems.anyIt(
        it.words in [spoken.words(spoken.Message.WordBare), spoken.nodeOutside("views")])
    check held >= VIEWS_HELD


  test "text of other program is foreign, and any bytes end":
    check "(teacher 1 (picture lace))".readViews.is_foreign
    check "\x89PNG\r\n\x1a\n".readViews.is_foreign
    check not "(views 1)".readViews.is_foreign
    check "(teacher 1 (picture lace))".readViews.problems.len == 0
    check "(teacher 1 (picture lace))".withoutBroken == "(teacher 1 (picture lace))"
    for _ in 0..<TEXTS_RANDOM:
      var text = "(views 1 "
      for _ in 0..<rand(300): text.add char(rand(255))
      discard text.readViews
