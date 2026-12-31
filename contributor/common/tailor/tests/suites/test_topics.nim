## Test topics and outline: tree keeps what sorts, action stands at its places, one branch is open.
##   Tags are those of nine settings of editor, in gismu, and random ones out of same words.

{.experimental: "strictFuncs".}

import std/[options, random, sequtils, strutils, unittest]

import ../../src/tailor


type Topical {.pure.} = enum  #  Name actions of small program, each about few tags.
  Theme, Typeface, Size, Spacing, Glosses, Bars, Labels, Colours, Heading


const
  SAMPLES = 300  #  Count random programs whose proposed tree is checked.
  WORDS = [
    Known(tag: "ciska", names: @["text"], is_widest: true),
    Known(tag: "tarmi", names: @["style"], is_widest: true),
    Known(tag: "bangu", names: @["language"], is_widest: true),
    Known(tag: "papri", names: @["page"], is_widest: true),
    Known(tag: "lerfu", names: @["letter"], broader: @["ciska"]),
    Known(tag: "valsi", names: @["word"], broader: @["ciska", "bangu"]),
    Known(tag: "jufra", names: @["sentence"], broader: @["ciska"]),
    Known(tag: "pagbu", names: @["part"], broader: @["ciska"]),
    Known(tag: "skari", names: @["colour"], broader: @["tarmi"]),
    Known(tag: "barda", names: @["size"], broader: @["tarmi"]),
    Known(tag: "canlu", names: @["space"], broader: @["tarmi"]),
    Known(tag: "gerna", names: @["grammar"], broader: @["bangu"]),
    Known(tag: "fanva", names: @["translation"], broader: @["bangu"]),
    Known(tag: "stedu", names: @["head"]), Known(tag: "cmene", names: @["name"]),
    Known(tag: "klesi", names: @["kind"]), Known(tag: "linji", names: @["line"]),
  ]
    ## Hold table of words, as developer of editor would write it.
  LUT_TAGS_BY_ACTION: array[Topical, string] = [
    Topical.Theme: "papri skari tarmi",
    Topical.Typeface: "lerfu tarmi klesi ciska",
    Topical.Size: "lerfu barda ciska tarmi",
    Topical.Spacing: "jufra canlu ciska tarmi",
    Topical.Glosses: "valsi fanva glico ciska bangu",
    Topical.Bars: "pagbu linji gerna ciska bangu",
    Topical.Labels: "pagbu linji cmene gerna klesi ciska bangu",
    Topical.Colours: "valsi skari klesi ciska bangu tarmi",
    Topical.Heading: "ciska cmene papri stedu",
  ]
  TREE = @[
    @["ciska"], @["ciska", "lerfu"], @["ciska", "valsi"], @["ciska", "pagbu"], @["tarmi"],
    @["tarmi", "skari"], @["tarmi", "lerfu"]
  ]


func tagsAll(): seq[seq[string]] = LUT_TAGS_BY_ACTION.mapIt(it.splitWhitespace)
  ## List tags of each action.


func placedAll(): seq[Placed[Topical]] =
  ## List each action at each of its places in tree.
  var tags: seq[tuple[action: Topical, tags: seq[string]]]
  for action in Topical: tags.add (action, LUT_TAGS_BY_ACTION[action].splitWhitespace)
  tags.placed(TREE)


func actions(rows: seq[Row[Topical]]): seq[Topical] =
  ## List actions that rows show, from first to last.
  rows.filterIt(it.action.isSome).mapIt(it.action.get)


proc tagsAny(generator: var Rand): seq[string] =
  ## Give random tags with broader ones of each, as descriptions of developer would.
  for _ in 0 .. generator.rand(1..3):
    let known = generator.sample(WORDS)
    result.add known.tag & known.broader
  result = result.deduplicate


suite "Internal: Topics":
  test "count of paths is count of orders of subsets":
    func walk(tags, path: seq[string]): int =
      ## Count each path that goes on from here, one by one.
      for tag in tags:
        if tag notin path: result += 1 + tags.walk(path & tag)
    for tags in [@[], @["a"], @["a", "b"], @["a", "b", "c", "d", "e"]]:
      check @[tags].countPaths == tags.walk(@[])
    check tagsAll().countPaths == 16576


  test "action stands once in each widest topic that its tags hold, and nowhere else":
    for tags in tagsAll():
      let places = tags.places(TREE)
      check places.len >= 1
      check places.mapIt(it[0]) == @["ciska", "tarmi"].filterIt(it in tags)
      for place in places: check place in TREE and place.allIt(it in tags)


  test "tags of editor propose tree that its developer kept":
    check tagsAll().propose(WORDS) == TREE


  test "each proposed topic sorts, over random programs":
    var
      generator = initRand(0)
      count = 0
    for _ in 1..SAMPLES:
      var tags: seq[seq[string]]
      for _ in 0 .. generator.rand(3..14): tags.add generator.tagsAny
      let tree = tags.propose(WORDS)
      for topic in tree:
        let judged = topic.judge(tree, tags)
        check judged.actions.len >= 2
        if topic.len == 1: continue
        check judged.reason notin {Reason.Alone, Reason.Whole, Reason.Same, Reason.Empty}
        check topic[0..0] in tree
        inc count
      for topic in tree.candidates(tags): check topic notin tree and topic.holding(tags).len >= 2
    check count >= SAMPLES div 2  # Fewer would mean that samples share no tags.


  test "each kept topic holds action that stands nowhere else, and smallest one goes first":
    for widest in ["ciska", "tarmi"]:
      let less = TREE.filterIt(it[0] != widest)
      check tagsAll().anyIt(it.places(less).len == 0)
    let tags = @["ciska lerfu", "ciska valsi", "tarmi skari", "tarmi lerfu ciska",
        "bangu valsi ciska", "bangu ciska", "papri tarmi", "papri ciska", "papri lerfu ciska"]
        .mapIt(it.splitWhitespace)
    check tags.propose(WORDS).filterIt(it.len == 1) == @[@["ciska"], @["tarmi"]]
    check @["bangu"] in (tags & @[@["bangu", "gerna"]]).propose(WORDS)


  test "worth of topic says why it is left out":
    let tags = tagsAll()
    for (topic, reason) in [("ciska lerfu", Reason.Sorts), ("tarmi canlu", Reason.Alone),
        ("ciska mlatu", Reason.Empty), ("ciska bangu", Reason.Held), ("ciska linji", Reason.Same)]:
      checkpoint topic
      check topic.splitWhitespace.judge(TREE, tags).reason == reason
    check @["ciska", "linji"].judge(TREE, tags).other == "pagbu"
    check @["ciska"].judge(TREE, tags.filterIt("ciska" in it)).reason == Reason.Whole


suite "Internal: Outlines":
  test "closed outline is list of widest topics":
    let rows = TREE.outline(placedAll(), @[])
    check rows.mapIt(it.topic) == @[@["ciska"], @["tarmi"]]
    check rows.allIt(not it.is_open and it.depth == 0 and it.action.isNone)


  test "each action shows at each of its places, once, and one branch is open":
    for each in placedAll():
      let rows = TREE.outline(placedAll(), each.topic)
      checkpoint $each
      check rows.actions.count(each.action) == 1 and rows.actions.deduplicate == rows.actions
      for row in rows:
        if row.action == some(each.action): check row.topic == each.topic
        if row.action.isNone: check row.is_open == each.topic.isUnder(row.topic)
        check row.topic.len <= 1 or each.topic.isUnder(row.topic[0..^2])


  test "action without topic stands last at root":
    let rows = TREE.outline(placedAll() & Placed[Topical](action: Topical.Size), @[])
    check rows[^1] == Row[Topical](action: some(Topical.Size)) and rows[^1].depth == 0


  test "order walks each action once":
    let order = TREE.order(placedAll())
    check order.len == LUT_TAGS_BY_ACTION.len and order.deduplicate == order


  test "search shows each found action once, and topic that it names one level open":
    for action in Topical:
      for named in @[newSeq[Topic]()] & TREE.mapIt(@[it]):
        let
          found = placedAll().filterIt(it.action == action)[0..0]
          rows = TREE.outlineFound(placedAll(), found, named)
        checkpoint $action & " " & $named
        check action in rows.actions and rows.actions.deduplicate == rows.actions
        for row in rows:  # Open topic shows something, so no branch ends in nothing.
          if row.is_open: check rows.anyIt(it != row and it.topic.isUnder(row.topic))
    let rows = TREE.outlineFound(placedAll(), @[], @[@["ciska"]])
    check rows.actions == @[Topical.Spacing, Topical.Heading]
