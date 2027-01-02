## Drive mark workbench's build under testament: every gate, every page written and read back.

{.experimental: "strictFuncs".}

import std/[json, math, options, os, strformat, strutils, tables, unittest]

import ../../design/[checks, marks, parts, plain, rig_page]
import ../../src/dance_ontology/draw/[body, geometry, pose, route, style, terms]
from ../../design/page import document
from ../../design/rig_page {.all.} import cardsBody, HEAD_BODY
from ../../design/rig_recording import PATH_RIG
import ../../tools/[bundle, title]
from ../../src/dance_ontology/measure import TOLERANCE_ABS
from ../../src/dance_ontology/rotation import facing, QuarterTurns, seenAfter


const  #  Name where pages land, words title case keeps small, and each way couple face.
  OUT = "build/suites/design"
    ## Name directory where pages land; ignored by git, created here.
    ##   Apart from `build/design`, where `pages` writes each page dressed in its font faces.
    ##     Page written here carries none, and publishing reads that directory.
  SMALL = ["a", "an", "and", "as", "at", "but", "by", "for", "from", "in", "into",
           "nor", "of", "on", "or", "over", "so", "the", "to", "up", "with", "yet"]
    ## List words title case leaves lowercase where they fall inside title.

  #  Hold sixteen ways couple can face, each reached by fewest dancers turning on spot.
  #    Derived from model's facings (`rotation.Facing`), not listed.
  #      Quarter turn is 90 degrees, clockwise, as drawing counts its bearings.
  #    Domain of law that holds `parts.turnedFacing`, which Reference names facings by.
  ORIENTATIONS: array[Facing, tuple[lead_turn, follow_turn: Degrees]] = block:
    var found: array[Facing, Option[tuple[lead, follow: int]]]
    for movers in 0..2:
      for lead in [0, 1, -1, 2]:
        for follow in [0, 1, -1, 2]:
          let named = facing(seenAfter([QuarterTurns(lead), QuarterTurns(follow)]))
          if ord(lead != 0) + ord(follow != 0) == movers and found[named].isNone:
            found[named] = some((lead, follow))
    var each: array[Facing, tuple[lead_turn, follow_turn: Degrees]]
    for named in Facing:
      doAssert found[named].isSome, &"No turn on the spot reaches `{named.name}`."
      let (lead, follow) = found[named].get
      each[named] = (float(lead) * QUARTER, float(follow) * QUARTER)
    each


func isTitleCased(title: string): bool =
  ## Decide whether title reads in title case: every word capitalised but small ones inside it.
  ##   Read off words rather than off whole, so punctuation decides nothing.
  ##     Hyphenated word passes on its first letter, as `Hand-to-Hand` does.
  let words = title.split(' ')
  for i, word in words:
    let bare = word.strip(chars = {',', '.', ':', ';', '!', '?'})
    if bare.len == 0 or bare[0].isUpperAscii: continue
    if i > 0 and i < words.high and bare.toLowerAscii in SMALL: continue
    return false
  true


func titlePage(page: string): string =
  ## Read page's own name, at end of path that is its title.
  let opens = page.find("<title>")
  doAssert opens >= 0, "Page carries no title."
  let
    shuts = page.find("</title>", opens)
    named = page[opens+"<title>".len..<shuts]
  doAssert named.startsWith(toTitle("")), "Title opens with no path of work; got `" & named & "`."
  named[toTitle("").len..^1]


func pageIndex(name: string): int =
  ## Find index of page `name` in `PAGES`, which builds it.
  for i in 0..<PAGES.len:
    if PAGES[i].name == name: return i
  raiseAssert "No page of workbench by that name; got `" & name & "`."

var PAGES_WRITTEN: array[PAGES.len, string]
  ## Hold each page of `PAGES` as this run wrote it, empty until first law reads it.
  ##   Mutable global, so law that reads page builds it where no law of this run has.
  ##     So law runs alone by name, with no page of earlier run under it.


proc writtenPage(name: string): string =
  ## Build page `name` once each run, write it, and read back what it wrote.
  let index = pageIndex(name)
  if PAGES_WRITTEN[index].len == 0:
    createDir(OUT)
    buildPage(index, OUT)
    PAGES_WRITTEN[index] = readFile(OUT / name)
  PAGES_WRITTEN[index]


template holdPage(name: string) =
  ## Build page `name` of `PAGES`, write it, and hold what it wrote to every gate.
  ##   Template, not routine, so each `check` fails law that holds it.
  let written = writtenPage(name)
  check written.len > 0  # written and read back (IX.5)
  # Title is whole path of page, and same path stands above its short heading (GUIDE.md, How to
  #   build home pages). No mock-up is published.
  check "<title>Delegations › Síncopa › Dance Ontology › " in written
  check "Mockup" notin titlePage(written)
  check written.find(LINKS_PATH) in 0..<written.find("<h1>" & titlePage(written) & "</h1>")
  # Every published title reads in title case, so published set is one consistent form.
  #   Rig viewer shipped with sentence for title while every page beside it was cased.
  check isTitleCased(titlePage(written))
  # Rule 26 ranks move's stages, and markup can only rank them through `keyTimes`.
  #   Without it, browser spreads frames evenly, so turn, settle and reset all read at one speed.
  #   Every animated element carries its own clock, on every page.
  #     Otherwise none of that ranking survives being written out.
  check written.count("<animate") == written.count("keyTimes=")
  # Prose on every page follows Simplified Technical English (Article VI.8).
  #   Two of its rules can be counted: sentence's words and paragraph's sentences.
  #   Read here because page's prose is written by hand, so nothing else can hold it.
  #   Failure names sentence to split, since rule is about that sentence and not about page.
  for said in written.longSentences:
    checkpoint "sentence over " & $WORDS & " words: " & said
    fail()
  for said in written.longParagraphs:
    checkpoint "paragraph over " & $SENTENCES & " sentences, opening: " & said
    fail()


func pointsDrawn(path_data: string): seq[Point] =
  ## Read back points one drawn run was smoothed from: `M`, each `Q`'s control, closing `L`.
  for step in path_data.split({'M', 'Q', 'L'}):
    let says = step.splitWhitespace
    if says.len >= 2:
      result.add (parseFloat(says[0]), parseFloat(says[1]))


func bowedFrame(figure, shade: string; frame: int; swell: float): string =
  ## Bow one frame of moving figure's half reach in `shade` by `swell` off its own chord.
  var parts = figure.split("<path ")
  for i, part in parts:
    if &"stroke=\"{shade}\"" notin part:
      continue
    const opens = "attributeName=\"d\" values=\""
    let
      at = part.find(opens) + opens.len
      shuts = part.find('"', at)
    var frames = part[at..<shuts].split(';')
    let
      run = pointsDrawn(frames[frame])
      span = distance(run[0], run[^1])
      across: Point = ((run[0].y - run[^1].y) / span, (run[^1].x - run[0].x) / span)
    var bowed: seq[Point]
    for k, point in run:
      let lift = swell * sin(PI * float(k) / float(run.high))
      bowed.add (point.x + across.x * lift, point.y + across.y * lift)
    frames[frame] = smoothed(bowed)
    parts[i] = part[0..<at] & frames.join(";") & part[shuts .. ^1]
  parts.join("<path ")


func drawnThrough(figure: string, shades: array[2, string], point: Point): string =
  ## Pull still figure's reach smoothly aside until its middle runs through `point`.
  const opens = "d=\""
  var
    parts = figure.split("<path ")
    found: array[2, int]
    halves: array[2, seq[Point]]
  for k, shade in shades:
    for i, part in parts:
      if &"stroke=\"{shade}\"" in part:
        let at = part.find(opens) + opens.len
        (found[k], halves[k]) = (i, pointsDrawn(part[at..<part.find('"', at)]))
  let
    reach = halves[0] & halves[1][1 .. ^1]
    middle = reach[halves[0].high]
  var pulled: seq[Point]
  for k, along in reach:
    let pull = sin(PI * float(k) / float(reach.high))
    pulled.add (along.x + (point.x - middle.x) * pull, along.y + (point.y - middle.y) * pull)
  let runs = [pulled[0..halves[0].high], pulled[halves[0].high .. ^1]]
  for k in 0..1:
    let
      part = parts[found[k]]
      at = part.find(opens) + opens.len
    parts[found[k]] = part[0..<at] & smoothed(runs[k]) & part[part.find('"', at) .. ^1]
  parts.join("<path ")


proc refusal(built: Parts): string =
  ## Say what check of single-hand turns refuses figures for; nothing where it passes them.
  try:
    checkSingleTurns(built)
  except AssertionDefect as refused:
    result = refused.msg



suite "Internal: Mark workbench":
  test "reference.html":
    holdPage("reference.html")


  test "every page the workbench writes has a law of its own":
    #  Check laws above, which name their page by literal.
    #    They are read off this file and held to `PAGES`, so page added there is built here too.
    var held: seq[string]
    for line in readFile(currentSourcePath()).splitLines:
      let opening = line.strip
      if opening.startsWith("holdPage(\"") and opening.endsWith("\")"):
        held.add opening["holdPage(\"".len..<opening.len-"\")".len]
    var pages: seq[string]
    for page in PAGES: pages.add page.name
    check held == pages



suite "Internal: The single-hand turns, checked as drawn":
  #  Check of single-hand turns reads each reach off figures Reference places.
  #    So each law draws one figure of them wrong and asks `checks.checkSingleTurns` to refuse it.
  #    Found by audit of project (issue 698).
  #      Check of rule 14 measured straight lines it built itself, so no drawing could fail it.
  #      Check of rule 22 measured reaches it routed itself.
  #    Each law covers every kind of figure its rule holds.
  #      Transition and whole round, which move, or position, edge's still and round's still.
  test "a moving reach drawn bowed is refused as a wrap (rule 14)":
    #  Fail against check that built its own lines, as on 2026-10-23: it passed both figures.
    #    Transition and whole round of follow turning on spot, Left to left, at frame six.
    #      Frame six is halfway through first turn.
    for key in ["tr_fa_0_0_1", "rd_fa_0"]:
      var built = singleParts()
      built[key] = bowedFrame(built[key], DEEP[Arm.Left], frame = 6, swell = 4.0)
      checkpoint key
      check "bows off its chord" in refusal(built)


  test "a settled reach drawn through the lead's chevron is refused (rule 22)":
    #  Fail against check that routed its own reaches, as on 2026-10-23: it passed all three.
    #    Left to left as follow turns on spot: position, edge's own still, and whole round's still.
    #      Each is read at quarter it stands.
    #    Chevron is mark of every settled reach.
    for (key, quarter) in [("st_fa_0_1", 1), ("tr_fa_0_1_2_still", 1), ("rd_fa_0_still", 0)]:
      let
        standing = quarterPose(Manner.FollowAxis, quarter)
        apex = pointsChevron(standing.place[Dancer.Lead], standing.facing[Dancer.Lead])[1]
      var built = singleParts()
      built[key] = drawnThrough(built[key], [DEEP[Arm.Left], INK[Arm.Left]], apex)
      checkpoint key
      check "ran through a mark" in refusal(built)



suite "Internal: Every page this project publishes":
  test "viewer's title reads in title case, as every other does":
    #  Check viewer, written by its own module rather than by workbench above.
    #    So its title is held here to same reading, and is not only one nothing checks.
    check isTitleCased(TITLE)


  test "each page has its whole path as title, and only page to read links it above its heading":
    #  Hold path as `koch name-pages` prints it: hook on publish reads neither its words nor order.
    #    Each address is first one of its `README.md`, as koch takes it.
    #    Law of Reference holds it there, and drive holds heading that script of Explorer writes.
    func addressFirst(readme: string): string =
      ## Read first address of published page in text.
      let at = readme.find("https://claude.ai/artifact/")
      readme[at..<readme.find(AllChars - Letters - Digits - {':', '/', '.'}, at)]
    let
      (repository, domain, home) = (readFile("../../../README.md").addressFirst,
        readFile("../README.md").addressFirst, readFile("README.md").addressFirst)
    check repository != domain and domain != home and home != repository
    check LINKS_PATH == "<nav><a href=\"" & repository & "\" lang=\"en\">Delegations</a>" &
        "<span aria-hidden=\"true\"> › </span><a href=\"" & domain & "\">Síncopa</a>" &
        "<span aria-hidden=\"true\"> › </span>" &
        "<a href=\"" & home & "\">Dance Ontology</a></nav>"
    check toTitle("Explorer") == "Delegations › Síncopa › Dance Ontology › Explorer"
    # Page that person uses as program shows no path over its name: its title alone holds steps.
    #   Drive looks for path that script of page writes, or that stands outside `HEAD_BODY`.
    let simulation = document(TITLE, HEAD_BODY)
    check "<title>" & toTitle(TITLE) & "</title>" in simulation
    check "<h1>" & TITLE & "</h1>" in simulation
    check simulation.count(" › ") == toTitle(TITLE).count(" › ")
    for address in [repository, domain, home]: check address notin simulation
    let explorer = folded(readFile("pages/app/index.html"), "script();", "app")
    check "<title>" & toTitle("Explorer") & "</title>" in explorer
    check "<div id=\"app\">" in explorer
    check explorer.count(" › ") == toTitle("Explorer").count(" › ")
    for address in [repository, domain, home]: check address notin explorer


  test "viewer's prose keeps each sentence and each paragraph inside its bound":
    #  Check viewer, written by its own module rather than by workbench above.
    #    So its prose is held here to same two bounds as each page of `PAGES`.
    #      Those are `plain.WORDS` and `plain.SENTENCES`.
    #    Read off markup page carries: header and panel (`rig_page.HEAD_BODY`), then cards.
    #      Cards (`rig_page.cardsBody`) are cut from Reference this run writes.
    #      They are laid beside stills recording keeps.
    #      Wrapper, style sheets and scripts hold no prose.
    #    Regression of finding E-15 of issue 698, as found on 2026-10-22 in audit of project.
    #      Third paragraph of viewer's header held seven sentences, one of them 26 words long.
    #      No law read viewer's prose.
    let written = HEAD_BODY &
        cardsBody(writtenPage("reference.html"), foldRecording(parseFile(PATH_RIG)))
    # Bounds below say nothing of markup that holds no paragraph.
    check written.prose.len > 0
    for said in written.longSentences:
      checkpoint "sentence over " & $WORDS & " words: " & said
      fail()
    for said in written.longParagraphs:
      checkpoint "paragraph over " & $SENTENCES & " sentences, opening: " & said
      fail()



suite "Internal: The clock of each move (rule 26)":
  test "frame whose picture holds its place is never spent on turning":
    #  Read stage of each frame off place of picture, as key compares it, never off raw bearing.
    #    `pose.relative` reads one picture as 0 and as 360 degrees, either side of seam.
    #      So `checks.stage` spent six frames of lead's moves on turning.
    #      And rule 26 printed re-framing at 36 per cent of turn where it is 40.
    #    Law walks each quarter of each manner, as Reference draws it.
    var frames = 0
    for manner in Manner:
      let description = MANNERS[manner]
      for quarter in 0..<QUARTERS_ROUND:
        let walk = turnWalk(
          quarterPose(manner, quarter),
          description.who,
          description.about,
          QUARTER,
          on = Anchor.Lead,
        )
        for i in 0..<walk.poses.high:
          let (before, after) = (walk.poses[i], walk.poses[i+1])
          if placeComparable(before) != placeComparable(after): continue
          inc frames
          if stage(before, after) == Stage.Turning:
            checkpoint(&"turning where place holds: `{manner}`, quarter `{quarter}`, frame `{i}`")
            fail()
    check frames > 0



suite "Internal: The sixteen facings, drawn":
  # Glossary agrees sixteen facings, and model holds them (`rotation.Facing`).  Reference
  #     names facings through `parts.turnedFacing`, so law holds it over all sixteen.
  test "each drawn facing reads back as the facing it is named for":
    for named, orientation in ORIENTATIONS:
      check turnedFacing(orientation.lead_turn, orientation.follow_turn) == some(named)


  test "facing turned off quarter by one place of its key names no facing":
    #  Read bearing as quarter only where its key falls on quarter, at tolerance (Article IV.5).
    #    `parts.onQuarter` took any bearing within millionth of quarter as on it: bound of its own,
    #        90 millionths of degree.
    #    Key is coarser of tolerance and last place `pose.relative` keeps, so offset is twice that.
    const place_relative = 1e-6  #  Set last place of degree `pose.relative` keeps.
    let offset = Degrees(2.0 * max(place_relative, TOLERANCE_ABS))
    for quarter in 0..3:
      let turn = float(quarter) * QUARTER
      checkpoint(&"quarter `{quarter}`")
      check turnedFacing(0'deg, turn).isSome
      check turnedFacing(0'deg, turn + offset).isNone
      check turnedFacing(turn - offset, 0'deg).isNone



suite "Internal: The rests and the chains, named by model":
  #  Hold Reference to naming each chain's rest through `parts.facingRest`; law reads written page
  #      back (Article IX.5).
  test "the Reference heads each section of a chain with the name of that chain":
    #  Hold that cross-name chain stands in C and moves in F; same-name chain stands in D
    #      and moves in G.
    #    Headings of C, D and G also name facing their chain rests at.
    #    Red with G headed `Hand-to-hand chain`, name of cross-name hold, as audit of #698
    #        found it.
    let page = writtenPage("reference.html")
    check page.contains(
      "<h2>C &middot; The cross-name chain, " & facingRest(HAND_TO_HAND).name & " at rest</h2>",
    )
    check page.contains(
      "<h2>D &middot; The same-name chain, " & facingRest(PAIRED).name & " at rest</h2>",
    )
    check page.contains("<h2>F &middot; The cross-name chain, moving</h2>")
    check page.contains(
      "<h2>G &middot; The same-name chain, " & facingRest(PAIRED).name & ", moving</h2>",
    )


  test "the Reference names every card by its section's letter and two digits":
    #  Name card A01 to G08, so no card reads as decision `D1` of sign-off (Architect,
    #      2026-10-04).  Red with cards named A1 to G8, read 2026-10-04: 57 of 107 had one digit.
    let page = writtenPage("reference.html")
    var
      names: seq[string]
      at = page.find("<figcaption><code>")
    while at >= 0:
      let
        first = at + "<figcaption><code>".len
        last = page.find("</code>", first)
      names.add page[first..<last]
      at = page.find("<figcaption><code>", last)
    check names.len > 0
    for name in names:
      if not (name.len == 3 and name[0] in {'A'..'G'} and name[1..2].allCharsInSet(Digits)):
        checkpoint "card named `" & name & "`"
        fail()
