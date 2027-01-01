## Hold index of `index.nim`, and its file as `nif.nim` spells it, to their laws.
##   Text written reads back as index it came from, and canonical text read writes back as it was.
##   Text of form before NIF reads as same index, and writes back as NIF.
##   Changes keep names sorted and distinct, and touch named resource alone.
##   Reader of old form refuses bad line by its number and its text.
##   Reader of NIF refuses bad thing by its number, or by text at fault.
##   CLL covers no index, so suite is `Internal:`, tests named by behaviour (Article IX.10).
##   Random indexes are built through `addTagsKept` alone, so corpus holds what changes make.
##   Names are spelled from five pieces, space, `/` and `é` among them.
##   So names collide and share prefixes often.
##   Tags draw one to three gismu from every gismu of list (Article IX.3).
##   Canonical text of either form is written by suite, never by `toNif`.
##   Its names are sorted and distinct, and its tags are distinct and spelled as gismu joined by
##       `+`.
##   Three tags in four have confidence, and two in three gloss; old form has no place for either.
##   One text is also read into values written out by hand.
##   So reader is held apart from writer, and no fault both share cancels.
##   Steps of random walk change resource index holds three times in four.
##   Removal takes tags resource holds three times in four, all of them one time in three.
##   So removals that change index and that drop resource are common.
##   Floors hold both counts.
##   Samples are drawn into pools allocated once, after one seeding per test, and served by
##       `served`.
##   Steps of walk are drawn before walk reads index they change.
##   Regression test of adding no tag draws inside its loop, after one seeding.
##   Corpus holds no name of more than four pieces, and no tag of more than three gismu.
##   Resource holds at most 8 tags in random indexes and 22 in walks, measured at `SEED`.
##   It holds that many since names collide and changes merge.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, options, random, sequtils, strutils, unittest]

import ricysoho

import ../../src/rictadni/[index, nif, tags]
import ../../src/rictadni/lists/gismu


type  #  Define one random case of index, and walks that change it.
  Row = tuple[name: string, kept: seq[tuple[tanru, gloss: string, confidence: Option[int]]]]
    ## Define one tagged thing as canonical text of suite spells it: name, then each tanru with its
    ##   gloss, empty where it has none, and its confidence.

  Sample = object  ## Define one random case: index, name and tags to change it by, bad line.
    index: Index  ## Hold index built through `addTagsKept`.
    name: string  ## Name to change.
    tags: seq[Tag]  ## Hold tags to add or remove.
    bad: string  ## Hold bad line to insert.
    pick: int  ## Hold natural number choosing line bad one goes before.

  Source {.pure.} = enum  ## Define where tags removed by step of walk come from.
    Held  ## Mark tags resource holds, chosen by mask.
    Mixed  ## Mark tags resource holds, chosen by mask, and random tags.
    Drawn  ## Mark random tags alone, rarely held.

  Step = object  ## Define one change of walk, drawn before walk reads index it changes.
    is_adding: bool  ## Tell whether test adds tags, else remove them.
    is_held: bool
      ## Tell whether test changes resource index holds, chosen by `pick`, where index holds any.
    name: string  ## Name changed where `is_held` is false or index is empty.
    tags: seq[Tag]  ## Hold random tags added, or removed where `source` is not `Held`.
    source: Source  ## Tell where tags removed come from.
    is_every: bool  ## Tell whether test removes every tag held, else tags `mask` chooses.
    mask: int  ## Hold bits choosing which tags held are removed.
    pick: int  ## Hold natural number choosing resource held.

  Walk = object  ## Define one random walk: index it starts from, and its changes.
    start: Index  ## Hold index walk starts from.
    steps: seq[Step]  ## Hold changes, in order.

const  #  Fix seed, sample counts, floors and fixtures of laws of index.
  SEED = 1997  ## Hold seed of every random draw, year of CLL first edition.
  SAMPLES = 400  ## Count random cases each law is checked over.
  FLOOR_FRESH = 300  ## Bound from below cases whose name index lacks; 385 read at `SEED`.
  FLOOR_AGAIN = 250
    ## Bound from below cases adding held tag with other gloss or confidence; 325 read at `SEED`.
  WALKS = 40  ## Count random walks of changes.
  CHANGES = 40  ## Hold changes in each random walk.
  FLOOR_CHANGING = 300
    ## Bound from below removals in walks that change index; 426 of 847 read at `SEED`.
  FLOOR_DROPPING = 140  ## Bound from below removals dropping resource in walks; 213 read at `SEED`.
  FLOOR_SHARED = 90
    ## Bound from below removals of tag another resource holds too; 124 read at `SEED`.
  PIECES_NAME = ["a", "b", " ", "/", "é"]  ## Hold pieces random name is spelled from.
  GLOSSES = ["", "wind", "old wind", "é, or b"]
    ## Hold glosses random tag draws, none that needs escape; empty one stands for no gloss.
  LINES_BAD = ["beta datni", "beta\tdatni\tvreji", "", "\tdatni"]  ## Hold bad lines cases insert.
  HEADER = "(.nif27)\n(.lang \"rictadni-1\")\n"  ## Hold header of NIF, written apart from library.
  HEADER_TAB = "rictadni index 1\n"  ## Hold header of form before NIF, written apart from library.
  ROWS_CANONICAL = @[
    @[],
    @[("notes", @[("datni", "", none(int))])],
    @[
      (" a", @[("datni+vreji", "", some(85)), ("cukta", "", none(int))]),
      ("notes/plan.md", @[
        ("vreji", "old file", some(1)), ("datni", "", none(int)), ("datni+datni", "", some(99)),
      ]),
      ("é", @[("mlatu+zdani", "", some(50)), ("brife", "wind", none(int))]),
    ],
  ]
    ## Hold things of canonical texts written by hand: none, one, and names of space, path and `é`.
  TEXTS_CANONICAL = [
    HEADER,
    HEADER & "(dacti \"notes\" (tcita \"datni\"))\n",
    HEADER & "(dacti \" a\" (tcita \"datni+vreji\" 85) (tcita \"cukta\"))\n" &
        "(dacti \"notes/plan.md\" (tcita \"vreji\" \"old file\" 1) (tcita \"datni\") " &
        "(tcita \"datni+datni\" 99))\n" &
        "(dacti \"é\" (tcita \"mlatu+zdani\" 50) (tcita \"brife\" \"wind\"))\n",
  ]
    ## Hold same things as NIF, written by hand.
  TEXTS_TAB = [
    HEADER_TAB,
    HEADER_TAB & "notes\tdatni\n",
    HEADER_TAB & " a\tdatni+vreji cukta\nnotes/plan.md\tvreji datni datni+datni\n" &
        "é\tmlatu+zdani brife\n",
  ]
    ## Hold same things in form before NIF, by hand; it has no place for gloss or confidence.

  #  Hold every gismu of list, cmavo left out, since random tags draw gismu alone.
  WORDS_GISMU = block:
    var words: seq[Word]
    for i in 0..<LIST_GISMU.len:
      if Word(i).kind == Kind.Gismu: words.add Word(i)
    words


proc tagRandom(): Tag =
  ## Draw tag of one to three random gismu, repeats allowed.
  for _ in 1..rand(1..3): result.words.add WORDS_GISMU.sample


proc tagsRandom(): seq[Tag] =
  ## Draw one to three random tags.
  for _ in 1..rand(1..3): result.add tagRandom()


proc confidenceRandom(): Option[int] =
  ## Draw confidence, or none one time in four.
  if rand(3) == 0: none(int) else: some(rand(1..99))


proc glossRandom(): string =
  ## Draw gloss, or empty one for none, one time in three.
  if rand(2) == 0: "" else: GLOSSES.sample


proc keptRandom(): seq[TagKept] =
  ## Draw one to three random tags, each with gloss and confidence or without.
  for _ in 1..rand(1..3):
    result.add TagKept(tag: tagRandom(), gloss: glossRandom(), confidence: confidenceRandom())


proc nameRandom(): string =
  ## Draw name of one to four pieces of `PIECES_NAME`.
  for _ in 1..rand(1..4): result.add PIECES_NAME.sample


proc indexRandom(): Index =
  ## Build index of up to eight changes through `addTagsKept`.
  for _ in 1..rand(0..8): result.addTagsKept(nameRandom(), keptRandom())


proc rowsRandom(): seq[Row] =
  ## Draw up to eight names, sorted and distinct, each with one to three distinct tags spelled as
  ##   gismu joined by `+`.
  var names: seq[string]
  for _ in 1..rand(0..8): names.add nameRandom()
  for name in names.deduplicate.sorted:
    var row: Row = (name, @[])
    for _ in 1..rand(1..3):
      let tanru = tagRandom().words.mapIt($it).join("+")
      if row.kept.allIt(it.tanru != tanru):
        row.kept.add (tanru, glossRandom(), confidenceRandom())
    result.add row


func spelledNif(rows: openArray[Row]): string =
  ## Write canonical NIF of things by hand, never through `toNif`; names here need no escape.
  result = HEADER
  for (name, kept) in rows:
    result.add "(dacti \"" & name & "\""
    for (tanru, gloss, confidence) in kept:
      result.add " (tcita \"" & tanru & "\"" &
          (if gloss.len > 0: " \"" & gloss & "\"" else: "") &
          (if confidence.isSome: " " & $confidence.get else: "") & ")"
    result.add ")\n"


func spelledTab(rows: openArray[Row]): string =
  ## Write things in form before NIF, by hand, as library writes none; gloss and confidence go.
  result = HEADER_TAB
  for (name, kept) in rows: result.add name & "\t" & kept.mapIt(it.tanru).join(" ") & "\n"


func toRows(index: Index): seq[Row] =
  ## List things of index as rows suite spells.
  for resource in index.resources:
    var row: Row = (resource.name, @[])
    for one in resource.kept:
      row.kept.add (one.tag.words.mapIt($it).join("+"), one.gloss, one.confidence)
    result.add row


proc poolSamples(): seq[Sample] =
  ## Draw `SAMPLES` random cases into pool allocated once; caller seeds first.
  result = newSeqOfCap[Sample](SAMPLES)
  for _ in 1..SAMPLES:
    result.add Sample(
      index: indexRandom(),
      name: nameRandom(),
      tags: tagsRandom(),
      bad: LINES_BAD.sample,
      pick: rand(int.high),
    )


proc poolRows(): seq[seq[Row]] =
  ## Draw things of `SAMPLES` canonical texts into pool allocated once; caller seeds first.
  result = newSeqOfCap[seq[Row]](SAMPLES)
  for _ in 1..SAMPLES: result.add rowsRandom()


proc poolWalks(): seq[Walk] =
  ## Draw `WALKS` random walks of `CHANGES` steps into pool allocated once; caller seeds first.
  ##   Step changes resource held three times in four.
  ##   Removal takes tags held three times in four, every one of them one time in three.
  result = newSeqOfCap[Walk](WALKS)
  for _ in 1..WALKS:
    var walk = Walk(start: indexRandom(), steps: newSeqOfCap[Step](CHANGES))
    for _ in 1..CHANGES:
      walk.steps.add Step(
        is_adding: rand(1) == 0,
        is_held: rand(3) > 0,
        name: nameRandom(),
        tags: tagsRandom(),
        source: [Source.Held, Source.Held, Source.Mixed, Source.Drawn].sample,
        is_every: rand(2) == 0,
        mask: rand(int.high),
        pick: rand(int.high),
      )
    result.add walk


iterator served[T](pool: seq[T]): lent T =
  ## Serve each sample of pool in order, with no copy.
  for i in 0..<pool.len: yield pool[i]


func names(index: Index): seq[string] =
  ## List names of resources, in order of index.
  index.resources.mapIt(it.name)


func isOrdered(index: Index): bool =
  ## Test names strictly increase, i.e. sorted and distinct.
  for i in 1..<index.resources.len:
    if index.resources[i-1].name >= index.resources[i].name: return false
  true


func isRefused(loaded: Loaded, line: int, offending: string): bool =
  ## Test reader of old form refused at `line`, with problem ending in `offending` in backticks.
  not loaded.is_loaded and loaded.line == some(line) and
      loaded.problem.endsWith("`" & offending & "`.")


func isRefusedNif(loaded: Loaded, offending: string): bool =
  ## Test reader of NIF refused, naming no line, with problem ending in `offending` in backticks.
  not loaded.is_loaded and loaded.line.isNone and
      loaded.problem.endsWith("`" & offending & "`.")


func tagsHeld(index: Index, name: string): seq[Tag] =
  ## Read tags of resource named `name`; empty where index holds none.
  let found = index.resource(name)
  if found.isSome: found.get.tags else: @[]


func others(index: Index, name: string): seq[Resource] =
  ## List every resource not named `name`, in order of index.
  index.resources.filterIt(it.name != name)


func nameStep(index: Index, step: Step): string =
  ## Choose name step changes: resource held that `pick` chooses, else random name of step.
  if step.is_held and index.resources.len > 0:
    index.resources[step.pick mod index.resources.len].name
  else:
    step.name


func tagsRemoved(held: openArray[Tag], step: Step): seq[Tag] =
  ## Choose tags step removes: tags held that mask chooses, random tags, or both, by source.
  if step.source != Source.Drawn:
    for i, tag in held:
      if step.is_every or ((step.mask shr (i mod 62)) and 1) == 1: result.add tag
  if step.source != Source.Held: result.add step.tags



suite "Internal: Index":
  test "text written reads back as index, and canonical text read writes back as it was":
    randomize(SEED)
    let (pool, things) = (poolSamples(), poolRows())
    for sample in served(pool):
      let loaded = sample.index.toNif.readIndex
      check loaded.is_loaded  # writer emits only what reader accepts
      if loaded.is_loaded: check loaded.index == sample.index  # round trip, index through text
      check sample.index.toNif == sample.index.toRows.spelledNif  # text as suite spells it
    for rows in served(things):  # canonical text written by suite
      let loaded = rows.spelledNif.readIndex
      check loaded.is_loaded  # reader accepts canonical text
      if loaded.is_loaded:
        check loaded.index.toNif == rows.spelledNif  # round trip, text through index
        check loaded.index.toRows == rows  # each name, tag, gloss and confidence, as text gives it
    for k, text in TEXTS_CANONICAL:
      let loaded = text.readIndex
      check loaded.is_loaded and loaded.index.toNif == text  # round trip, text by hand
      check loaded.index.toRows == ROWS_CANONICAL[k]  # reader alone, writer never asked
    let read = TEXTS_CANONICAL[2].readIndex.index
    check read.names == @[" a", "notes/plan.md", "é"]  # reader alone: names as written
    check read.resource("notes/plan.md").get.tags == @[
      readTanru("vreji").get, readTanru("datni").get, readTanru("datni+datni").get,
    ]  # reader alone: tags in order written, writer never asked
    check read.resource(" a").get.tags ==
        @[readTanru("datni+vreji").get, readTanru("cukta").get]  # reader alone, first thing
    for text in [  # layout person may leave: tag repeated, spaces, line breaks, last one missing
      HEADER & "(dacti \"notes\" (tcita \"datni\" 5) (tcita \"datni\" 95))",
      "(.nif27) (.lang \"rictadni-1\")\n\n(dacti\n\"notes\"\n  (tcita \"datni\"\t5 )\n)",
    ]:
      let loaded = text.readIndex
      check loaded.is_loaded and loaded.index.toNif ==
          HEADER & "(dacti \"notes\" (tcita \"datni\" 5))\n"  # normalises to canonical


  test "text of form before NIF reads as same index with no gloss or confidence, and writes NIF":
    # Ruling on #1673D2: index file takes NIF, and each file before it still opens.
    func unsure(rows: seq[Row]): seq[Row] =
      ## Drop gloss and confidence of each tag, which old form has no place for.
      result = rows
      for row in result.mitems:
        for one in row.kept.mitems: (one.gloss, one.confidence) = ("", none(int))

    randomize(SEED)
    let things = poolRows()
    for rows in served(things):
      let loaded = rows.spelledTab.readIndex
      check loaded.is_loaded  # reader accepts old form
      if loaded.is_loaded: check loaded.index.toNif == rows.unsure.spelledNif  # written as NIF
    for k, text in TEXTS_TAB:
      let loaded = text.readIndex
      check loaded.is_loaded and loaded.index.toRows == ROWS_CANONICAL[k].unsure  # text by hand
    let unfinished = readIndex(HEADER_TAB & "notes\tdatni")
    check unfinished.is_loaded and unfinished.index.names == @["notes"]  # final line feed optional
    for text in [HEADER_TAB & "notes\tdatni datni\n", HEADER_TAB & "notes\t datni   datni \n"]:
      let loaded = text.readIndex  # tag repeated, spaces
      check loaded.is_loaded and loaded.index.toRows == ROWS_CANONICAL[1]  # normalises
    check readIndex(HEADER_TAB & "notes\t datni   vreji \n").index.toRows ==
        @[("notes", @[("datni", "", none(int)), ("vreji", "", none(int))])]  # spaces run
    check "rictadni index 1".readIndex.index == Index()  # header alone, no line feed


  test "name of any bytes but those forbidden reads back whole":
    for character in '\0'..'\255':  # every byte, exhaustive
      if character in {'\t', '\r', '\n'}: continue
      for name in [$character, "a" & character & "b"]:
        var index: Index
        index.addTags(name, [readTanru("datni").get])
        let loaded = index.toNif.readIndex
        check loaded.is_loaded and loaded.index == index  # byte escaped or not, back as it was
    var index: Index
    index.addTags("Alice's (book)", [readTanru("datni").get])
    check index.toNif ==
        HEADER & "(dacti \"Alice\\27s \\28book\\29\" (tcita \"datni\"))\n"  # NIF 2027 escapes


  test "gloss of any bytes reads back whole, and empty one is written as none":
    let datni = readTanru("datni").get
    for character in '\0'..'\255':  # every byte, exhaustive, since gloss refuses none
      for gloss in [$character, "a" & character & "b"]:
        for confidence in [none(int), some(5)]:
          var index: Index
          index.addTagsKept("notes", [TagKept(tag: datni, gloss: gloss, confidence: confidence)])
          let loaded = index.toNif.readIndex
          check loaded.is_loaded and loaded.index == index  # byte escaped or not, back as it was
    var index: Index
    index.addTagsKept("notes", [TagKept(tag: datni, gloss: "", confidence: some(5))])
    check index.toNif == HEADER & "(dacti \"notes\" (tcita \"datni\" 5))\n"  # one form for none


  test "adding tags twice changes nothing adding once did not":
    randomize(SEED)
    let pool = poolSamples()
    for sample in served(pool):
      var once, twice, doubled = sample.index
      once.addTags(sample.name, sample.tags)
      twice.addTags(sample.name, sample.tags)
      twice.addTags(sample.name, sample.tags)
      doubled.addTags(sample.name, sample.tags & sample.tags)
      check twice == once  # idempotence
      check doubled == once  # tag given twice in one call is added once
      check once.resource(sample.name).isSome  # resource is made where index holds none
      for tag in sample.tags:
        check tag in once.resource(sample.name).get.tags  # every tag given is held
      for index in [sample.index, once]:
        check index.countTags(sample.name) == index.tagsHeld(sample.name).len  # 0 where none held


  test "tag held keeps its gloss and its confidence, or its lack of one, where it is added again":
    randomize(SEED)
    let (datni, vreji) = (readTanru("datni").get, readTanru("vreji").get)
    var origins: seq[tuple[gloss: string, confidence: Option[int]]]
    for gloss in ["", "data"]:
      for confidence in [none(int), some(1), some(99)]: origins.add (gloss, confidence)
    for first in origins:
      for second in origins:  # each pair, exhaustive over kinds
        func keep(tag: Tag, origin: typeof(first)): TagKept =
          ## Build tag with gloss and confidence of origin.
          TagKept(tag: tag, gloss: origin.gloss, confidence: origin.confidence)

        var index: Index
        index.addTagsKept("notes", [datni.keep(first)])
        index.addTagsKept("notes", [datni.keep(second), vreji.keep(second)])
        check index.resource("notes").get.kept ==
            @[datni.keep(first), vreji.keep(second)]  # tag held stays, and tag it lacks comes
        index.removeTags("notes", [datni])
        index.addTagsKept("notes", [datni.keep(second)])
        check index.resource("notes").get.kept[^1] == datni.keep(second)  # removed, so taken again
    var passed = 0
    for _ in 1..SAMPLES:
      let before = indexRandom()
      if before.resources.len == 0: continue
      let
        resource = before.resources.sample
        kept = TagKept(
          tag: resource.tags.sample, gloss: glossRandom(), confidence: confidenceRandom()
        ) & keptRandom()
      if resource.kept.allIt(it != kept[0]): inc passed
      var after = before
      after.addTagsKept(resource.name, kept)
      let held = after.resource(resource.name).get.kept
      check held[0..<resource.kept.len] == resource.kept  # domain: each tag held stays whole
      for one in held[resource.kept.len..^1]: check one in kept[1..^1]  # rest as given
    check passed >= FLOOR_AGAIN  # held tag came with another origin often enough


  test "adding no tag changes nothing, so text written still reads back":
    # Regression: `addTags(name, [])` made resource with no tag, whose written line reader refuses.
    var index: Index
    index.addTags("notes", [])
    check index.resource("notes").isNone  # case as found: no resource made
    check index.toNif.readIndex.is_loaded  # case as found: text reads back
    randomize(SEED)
    for _ in 1..SAMPLES:  # domain: no tag added to random name of random index
      let (before, name) = (indexRandom(), nameRandom())
      var after = before
      after.addTags(name, [])
      check after == before  # domain: no tag changes nothing
      check after.toNif.readIndex.is_loaded  # domain: text reads back


  test "removing tags added to fresh resource restores index":
    randomize(SEED)
    let pool = poolSamples()
    var passed = 0
    for sample in served(pool):
      if sample.index.resource(sample.name).isSome: continue
      inc passed
      var after = sample.index
      after.addTags(sample.name, sample.tags)
      after.removeTags(sample.name, sample.tags)
      check after == sample.index  # inverse on fresh resource
    check passed >= FLOOR_FRESH  # guard leaves enough fresh names


  test "names stay sorted and distinct, and change touches named resource alone, in any walk":
    randomize(SEED)
    let pool = poolWalks()
    var (count_changing, count_dropping) = (0, 0)
    for walk in served(pool):
      var index = walk.start
      for step in walk.steps:
        let
          before = index
          name = before.nameStep(step)
          held = before.tagsHeld(name)
          removed = (if step.is_adding: @[] else: held.tagsRemoved(step))
        if step.is_adding: index.addTags(name, step.tags)
        else: index.removeTags(name, removed)
        let after = index.tagsHeld(name)
        check index.isOrdered  # names sorted and distinct
        for resource in index.resources:
          check resource.tags.len > 0  # resource holds at least one tag
          check resource.tags.deduplicate == resource.tags  # tags distinct
        check index.toNif.readIndex.is_loaded  # text written after any change reads back
        check index.others(name) == before.others(name)  # change touches named resource alone
        if step.is_adding:
          check after.len >= held.len and after[0..<held.len] == held  # tags held keep place
          check step.tags.allIt(it in after)  # every tag given is held
          check after.allIt(it in held or it in step.tags)  # no tag held but those given
        else:
          check after == held.filterIt(it notin removed)  # every other tag stays, in order
          if index != before: inc count_changing
          if index.resources.len < before.resources.len: inc count_dropping
    check count_changing >= FLOOR_CHANGING  # removals change index often
    check count_dropping >= FLOOR_DROPPING  # removals drop resource often


  test "resource left with no tag leaves index":
    randomize(SEED)
    let pool = poolSamples()
    for sample in served(pool):
      var index = sample.index
      index.addTags(sample.name, sample.tags)
      index.removeTags(sample.name, index.tagsHeld(sample.name))
      check index.resource(sample.name).isNone  # last tag removed takes resource with it
      check sample.name notin index.names  # no resource holds name
    var index: Index
    let (datni, vreji) = (readTanru("datni").get, readTanru("vreji").get)
    index.addTags("notes", [datni, vreji])
    index.removeTags("notes", [datni])
    check index.resource("notes").get.tags == @[vreji]  # resource keeping tag stays
    index.removeTags("missing", [vreji])
    check index.names == @["notes"]  # removing from missing resource changes nothing
    index.removeTags("notes", [datni])
    check index.resource("notes").get.tags == @[vreji]  # removing tag not held changes nothing


  test "reader refuses text of neither form at line 1, ending in first line":
    check readIndex("").isRefused(1, "")  # empty file holds no header
    check readIndex("lojban_tagger index 2\n").isRefused(1, "lojban_tagger index 2")  # version
    check readIndex("rictadni index 2\n").isRefused(1, "rictadni index 2")  # version, new name
    check readIndex("notes\tdatni\n").isRefused(1, "notes\tdatni")  # resource before header
    check readIndex(" " & HEADER_TAB).isRefused(1, " rictadni index 1")  # exact header
    check readIndex("(.nif26)\n").isRefused(1, "(.nif26)")  # other version of NIF


  test "reader takes `lojban_tagger index 1` too, and writer opens each file with NIF":
    # Ruling of D1 on #946: each reader still takes name before rename.
    var index: Index
    index.addTags("notes", [readTanru("datni").get])
    check index.toNif == TEXTS_CANONICAL[1]  # one form written
    for header in ["rictadni index 1", "lojban_tagger index 1"]:
      let loaded = readIndex(header & "\nnotes\tdatni\n")
      check loaded.is_loaded  # each name read
      if loaded.is_loaded: check loaded.index.toNif == index.toNif  # written back as NIF


  test "reader of NIF refuses text whole at first bad thing, by its number or its text":
    let good = "(dacti \"alpha\" (tcita \"datni\" 80))\n"
    for (text, offending) in [
      (HEADER & good & "(dacti \"aaa\" (tcita \"datni\"))\n", "aaa"),  # names unsorted
      (HEADER & good & good, "alpha"),  # names repeated
      (HEADER & good & "(dacti \"\" (tcita \"datni\"))\n", ""),  # empty name
      (HEADER & good & "(dacti \"b\\09c\" (tcita \"datni\"))\n", "b\\u{9}c"),  # tab in name
      (HEADER & good & "(dacti \"beta\")\n", "beta"),  # thing with no tag
      (HEADER & good & "(dacti \"beta\" (tcita \"datni+qqqqq\"))\n", "datni+qqqqq"),  # no gismu
      (HEADER & good & "(dacti \"beta\" (tcita \"bi\"))\n", "bi"),  # cmavo is no gismu of tag
      (HEADER & good & "(dacti \"beta\" (tcita \"datnyvei\"))\n", "datnyvei"),  # lujvo
      (HEADER & good & "(dacti \"beta\" (tcita \"\"))\n", ""),  # empty tag
      ("(.nif27)\n(.lang \"rictadni-2\")\n", "rictadni-2"),  # other version of form
    ]:
      check text.readIndex.isRefusedNif(offending)
    let text_cut = HEADER & "(dacti \"alpha\""  # file cut short, which reader places by its byte
    check $text_cut.len in readIndex(text_cut).problem and "`)`" in readIndex(text_cut).problem
    for node in ["(dacti)", "(dacti notes (tcita \"datni\"))", "(dacti \"beta\" \"datni\")",
        "(dacti \"beta\" (tcita))", "(dacti \"beta\" (tcita datni))",
        "(dacti \"beta\" (tcita \"datni\" \"\"))", "(dacti \"beta\" (tcita \"datni\" \"\" 5))",
        "(dacti \"beta\" (tcita \"datni\" \"a\" \"b\"))", "(dacti \"beta\" (tcita \"datni\" a))",
        "(dacti \"beta\" (tcita \"datni\" 5 \"a\"))", "(dacti \"beta\" (tcita \"datni\" \"a\" 0))",
        "(dacti \"beta\" (tcita \"datni\" \"a\" 100))",
        "(dacti \"beta\" (tcita \"datni\" \"a\" 5 5))", "(dacti \"beta\" (tcita \"datni\" 0))",
        "(dacti \"beta\" (tcita \"datni\" 100))", "(dacti \"beta\" (tcita \"datni\" 5 5))",
        "(dacti \"beta\" (stidi \"datni\"))", "(stidi \"cukta\" \"book\" 80)", "\"beta\"",
        "(stidi \"beta\" (tcita \"datni\"))"]:
      for at in 0..2:  # each place among two good things
        var nodes = @["(dacti \"alpha\" (tcita \"datni\"))", "(dacti \"gamma\" (tcita \"datni\"))"]
        nodes.insert(node, at)
        check readIndex(HEADER & nodes.join("\n") & "\n").isRefusedNif($(at + 1))  # by number


  test "reader refuses bad line by its number, ending in text read":
    let opening = HEADER_TAB & "alpha\tdatni\n"
    check readIndex(opening & "beta datni\n").isRefused(3, "beta datni")  # tab missing
    check readIndex(opening & "beta\tdatni\tvreji\n").isRefused(3, "beta\tdatni\tvreji")  # 2 tabs
    check readIndex(opening & "\tdatni\n").isRefused(3, "\tdatni")  # empty name
    check readIndex(opening & "\n\nbeta\tdatni\n").isRefused(3, "")  # blank line inside
    check readIndex(opening & "\n\n").isRefused(3, "")  # blank line before final line feed
    check readIndex(opening & "aaa\tdatni\n").isRefused(3, "aaa")  # names unsorted
    check readIndex(opening & "alpha\tvreji\n").isRefused(3, "alpha")  # names repeated
    check readIndex(opening & "beta\tdatni+qqqqq\n").isRefused(3, "datni+qqqqq")  # no gismu
    check readIndex(opening & "beta\tbi\n").isRefused(3, "bi")  # cmavo is no gismu of tag
    check readIndex(opening & "beta\tdatnyvei\n").isRefused(3, "datnyvei")  # lujvo is no tanru
    check readIndex(opening & "beta\tdatni+\n").isRefused(3, "datni+")  # empty part
    check readIndex(opening & "beta\t\n").isRefused(3, "beta")  # resource with no tag
    check readIndex(opening & "beta\t   \n").isRefused(3, "beta")  # spaces hold no tag
    randomize(SEED)
    let pool = poolSamples()
    for sample in served(pool):
      let
        lines = sample.index.toRows.spelledTab.splitLines
        at = 1 + sample.pick mod lines.high  # before any resource line, or before final line feed
        text = (lines[0..<at] & sample.bad & lines[at .. ^1]).join("\n")
      check readIndex(text).isRefused(at + 1, sample.bad)  # first bad line named, counted from 1


  test "name is any text but empty, tab, carriage return or line feed":
    check not isNameValid("")  # empty
    for character in '\0'..'\255':  # every byte, exhaustive
      let is_forbidden = character in {'\t', '\r', '\n'}
      check isNameValid($character) == not is_forbidden  # forbidden byte alone
      check isNameValid("a" & character & "b") == not is_forbidden  # forbidden byte inside
    for name in ["notes/plan.md", "https://lojban.org/?q=1", " ", "é", "datni vreji"]:
      check isNameValid(name)  # path, URL, title: any other text


  test "removing tag another resource holds leaves that resource whole":
    randomize(SEED)
    let shared = [readTanru("datni").get, readTanru("vreji").get, readTanru("datni+vreji").get]
    var pool = newSeqOfCap[tuple[index: Index, name: string, tag: Tag]](SAMPLES)
    for _ in 1..SAMPLES:
      var index: Index
      for n in 0..<rand(2..5): index.addTags($n, [shared.sample, shared.sample])
      pool.add (index, $rand(0..4), shared.sample)
    var count_shared = 0
    for sample in served(pool):
      var index = sample.index
      index.removeTags(sample.name, [sample.tag])
      check index.others(sample.name) == sample.index.others(sample.name)  # named resource alone
      let
        is_held_here = sample.index.resource(sample.name).isSome and
            sample.tag in sample.index.resource(sample.name).get.tags
        is_held_elsewhere =
            sample.index.resources.anyIt(it.name != sample.name and sample.tag in it.tags)
      if is_held_here and is_held_elsewhere: inc count_shared
    check count_shared >= FLOOR_SHARED  # removals of tag other resource shares are common
