## Hold workbook of Architect as data, and audit it against derived model and against its own notes.
##
## Workbook is source from which ontology grew, so it is evidence rather than truth.
##   Each cell is checked against move that physics gives for same pair of holds.
##   Each row of states is checked against rule that workbook writes in its second note.
##     Every disagreement is reported with its kind, and nothing is mended here.
##   Cost of keeping it as data: 16 cells here, and 265 rows in `workbook-states.json`.
##     All were read off PDF that Architect gave on 2026-12-26, and are read again if it changes.
##     Accepted -- audit is then test, and not memory of one reading.
##
##   |-------------------|-------------------------------------------------------------|
##   | Code              | Workbook's Own Words                                        |
##   |-------------------|-------------------------------------------------------------|
##   | `HOLDS_WORKBOOK`  | "frame hold", in order of its transitions                   |
##   | `Cell`            | one filled cell of its transitions: "collect" or "drop"     |
##   | `Row`             | one row of its states, under "hold" and "state"             |
##   | `Row.is_ticked`   | "validated"                                                 |
##   | `Wound`           | "Left modifier" with "Left level", and same of other arms   |
##   | `VARIANTS`        | "half-closed", "closed"                                     |
##   | `Helper.Drop`     | "drop"; "flick*" when led with momentum                     |
##   | `Compound.Place`  | "place*"                                                    |
##   | `Compound.Cut`    | "cut*"                                                      |
##   |-------------------|-------------------------------------------------------------|
##
## State is named by its arms, as `L-Lock-Low–to–l and R–to–r`.
##   Capital names arm of lead, and small letter arm of follow.
##   Modifier and its level follow arm that has one, and open arm shows nothing.
##     So height of open connection, facing and turns are in no name, and states have no column.
##     Rotations have columns for heights and turns, with two cells filled.
##     Level `above` stands in vocabulary alone.
##
## One hold of workbook is two frames here: `Left-to-left and Right-to-right`.
##   Its note leans to one state, whichever arm lies over other, and leaves it open.
##     Its rotations still list two apart: Left-to-left over Right-to-right, then other way.
##   Model keeps two, since one `cut` joins them (`frame.position`).
##
## Sheet of rotations has two filled cells, which `rotation.nim` records instead.

{.experimental: "strictFuncs".}

import std/[json, options, strutils]

import ./[frame, rotation, transition]



#[ Transcription ]#

type  #  Define parts of workbook, and what audit finds in them.
  Cell* = object  ## Define one filled cell of transitions.
    source* {.requiresInit.}, destination* {.requiresInit.}: string  ## Hold row and column.
    text* {.requiresInit.}: string  ## Hold helper that cell names, in its own words.

  Wound* = tuple[modifier: Modifier, level: Level]  ## Define how arm is modified, and how high.

  Row* = object  ## Define one row of states: arms that hold, and how each one is modified.
    hold*: array[Side, Option[Site]]
    wounds*: array[Dancer, array[Side, Option[Wound]]]  ## Hold modifier of each arm, if any.
    is_ticked*: bool  ## Say whether Architect ticked row as validated.

  KindFinding* {.pure.} = enum  ## Define way workbook and model relate, or row and its note.
    HoldMerged,  ## Report hold that is two frames of model, one for each arm on top.
    EdgeAbsent,  ## Report single move between two holds, cell empty.
    ReverseAbsent,  ## Report filled cell whose mirror cell is empty, though moves reverse.
    CompoundAbsent,  ## Report compound move between two holds, cell empty.
    HelperDiffers,  ## Report cell naming helper other than derived one.
    EdgeUnsupported,  ## Report filled cell that model gives no single move for.
    RowRepeated,  ## Report row that stands twice.
    RowDoubled,  ## Report row with two modifiers on one dancer, which second note leaves out.
    RowAbsent,  ## Report state that second note allows, and that has no row.
    RowSplit  ## Report row whose joined hands would be low and high at once.

  Finding* = object  ## Define one thing audit has to say about workbook.
    kind*: KindFinding
    subject*: string  ## Name hold, state or pair of holds finding concerns.
    detail*: string  ## Hold what model or note says, in ontology's vocabulary.

const  #  Hold holds, transitions and states of workbook, in its own order.
  HOLDS_WORKBOOK*: array[7, string] = [
    "Free",
    "Left to left",
    "Left to right",
    "Right to left",
    "Right to right",
    "Left-to-left and Right-to-right",
    "Left-to-right and Right-to-left",
  ]
  VARIANTS*: array[2, tuple[name, hold: string]] = [
    ("half-closed", "Left to right"),
    ("closed", "Left-to-left and Right-to-right"),
  ]  ## Give other names that vocabulary has for two of its holds.
  CELLS*: array[16, Cell] = [
    Cell(source: "Free", destination: "Left to left", text: "collect"),
    Cell(source: "Free", destination: "Left to right", text: "collect"),
    Cell(source: "Free", destination: "Right to left", text: "collect"),
    Cell(source: "Free", destination: "Right to right", text: "collect"),
    Cell(source: "Left to left", destination: "Free", text: "drop"),
    Cell(source: "Left to left", destination: "Left-to-left and Right-to-right", text: "collect"),
    Cell(source: "Left to right", destination: "Free", text: "drop"),
    Cell(source: "Left to right", destination: "Left-to-right and Right-to-left", text: "collect"),
    Cell(source: "Right to left", destination: "Free", text: "drop"),
    Cell(source: "Right to left", destination: "Left-to-right and Right-to-left", text: "collect"),
    Cell(source: "Right to right", destination: "Free", text: "drop"),
    Cell(source: "Right to right", destination: "Left-to-left and Right-to-right", text: "collect"),
    Cell(source: "Left-to-left and Right-to-right", destination: "Left to left", text: "drop"),
    Cell(source: "Left-to-left and Right-to-right", destination: "Right to right", text: "drop"),
    Cell(source: "Left-to-right and Right-to-left", destination: "Left to right", text: "drop"),
    Cell(source: "Left-to-right and Right-to-left", destination: "Right to left", text: "drop"),
  ]  ## Hold every filled cell of transitions, read row by row.
  JOINER_HANDS = "–to–"  ## Join two hands of connection in name of state.
  JOINER_LINKS = " and "  ## Join two connections there.
  STATES_WORKBOOK = staticRead("workbook-states.json")
    ## Hold names of rows, and of ticked ones, as workbook writes them.



#[ Holds and Moves ]#

func framesWorkbook*(name: string): seq[Frame] =
  ## Read hold of workbook as frames of model: two where forearms overlap, and one elsewhere.
  ##   Reading is by hand, and not through `describe`, so audit compares workbook with model.
  ##     Through model's own names, one fault in `describe` would move row and audit alike.
  ##       Audit would then agree with itself.
  ##     Cost: seven holds kept by hand, as sixteen cells are.
  func held(left, right: Option[Site]; over = none(Side)): Frame =
    ## Hold frame by hand that each lead hand takes.
    Frame(hold: [left, right], over: over)
  case name
  of "Free": @[held(none(Site), none(Site))]
  of "Left to left": @[held(some(Site.LeftHand), none(Site))]
  of "Left to right": @[held(some(Site.RightHand), none(Site))]
  of "Right to left": @[held(none(Site), some(Site.LeftHand))]
  of "Right to right": @[held(none(Site), some(Site.RightHand))]
  of "Left-to-left and Right-to-right":
    @[
      held(some(Site.LeftHand), some(Site.RightHand), some(Side.Left)),
      held(some(Site.LeftHand), some(Site.RightHand), some(Side.Right)),
    ]
  of "Left-to-right and Right-to-left": @[held(some(Site.RightHand), some(Site.LeftHand))]
  else: @[]


func nameWorkbook*(target: Frame): Option[string] =
  ## Get workbook's name for hold of frame, where workbook has one.
  for name in HOLDS_WORKBOOK:
    if target in framesWorkbook(name): return some(name)
  none(string)


func readHelper*(word: string): Option[Helper] =
  ## Read one move from workbook, including its synonym.
  ##   `trace` is absent, since it slides hand along partner, and needs place on body.
  ##   `place` and `cut` are absent because they are compound moves (`readCompound`).
  case word.strip()
  of "collect": some(Helper.Collect)
  of "drop", "flick": some(Helper.Drop)
  else: none(Helper)


func readCompound*(word: string): Option[Compound] =
  ## Read one compound move from workbook, which stars both.
  case word.strip()
  of "place": some(Compound.Place)
  of "cut": some(Compound.Cut)
  else: none(Compound)


func textCell*(source, destination: string): Option[string] =
  ## Get text of one cell of transitions, where cell is filled.
  for cell in CELLS:
    if cell.source == source and cell.destination == destination: return some(cell.text)
  none(string)



#[ Names of States ]#

func name*(row: Row): string =
  ## Name state as workbook does: `L-Lock-Low–to–l and R–to–r`.
  func arm(letter: string, wound: Option[Wound]): string =
    ## Name arm, with its modifier and level where it has one.
    result = letter
    if wound.isSome: result.add "-" & $wound.get.modifier & "-" & $wound.get.level
  for side in Side:
    if row.hold[side].isNone: continue
    if result.len > 0: result.add JOINER_LINKS
    let
      site = row.hold[side].get
      wound = row.wounds[Dancer.Follow][if site == Site.LeftHand: Side.Left else: Side.Right]
    result.add nameBrief(side).arm(row.wounds[Dancer.Lead][side])
    result.add JOINER_HANDS & toLowerAscii(nameBrief(site).arm(wound))
  if result.len == 0: result = "Free"


func readRow*(name: string): Option[Row] =
  ## Read name of state back into its arms, where it is one.
  func wound(modifier, level: string): Option[Wound] =
    ## Read modifier with its level, where both are ones that workbook has.
    for own in Modifier:
      for height in [Level.High, Level.Low]:
        if cmpIgnoreCase($own, modifier) == 0 and cmpIgnoreCase($height, level) == 0:
          return some((own, height))
  var row: Row
  if name == "Free": return some(row)
  for link in name.split(JOINER_LINKS):
    let ends = link.split(JOINER_HANDS)
    if ends.len != 2: return none(Row)
    var sides: array[Dancer, Side]
    for who in Dancer:
      let words = ends[ord(who)].split('-')
      if words.len notin [1, 3] or toUpperAscii(words[0]) notin ["L", "R"]: return none(Row)
      sides[who] = if toUpperAscii(words[0]) == "L": Side.Left else: Side.Right
      if words.len == 1: continue
      row.wounds[who][sides[who]] = wound(words[1], words[2])
    row.hold[sides[Dancer.Lead]] =
      some(if sides[Dancer.Follow] == Side.Left: Site.LeftHand else: Site.RightHand)
  if row.name == name: some(row) else: none(Row)


proc constructRows(): seq[Row] {.compileTime.} =
  ## Read every row of states, in order of workbook.
  let states = parseJson(STATES_WORKBOOK)
  for state in states["states"]:
    var row = readRow(state.getStr).get
    for ticked in states["validated"]:
      if ticked == state: row.is_ticked = true
    # Tick stands on first of two rows that repeat.
    for earlier in result:
      if earlier.name == row.name: row.is_ticked = false
    result.add row

const ROWS* = constructRows()  ## Hold every row of states, in order of workbook.


func isDoubled*(row: Row): bool =
  ## Test whether one dancer has two modifiers.
  for who in Dancer:
    if row.wounds[who][Side.Left].isSome and row.wounds[who][Side.Right].isSome: return true


func isSplit*(row: Row): bool =
  ## Test whether one connection is modified low at one end and high at other.
  ##   Joined hands are in one place, so they are at one height.
  for side in Side:
    if row.hold[side].isNone: continue
    let
      own = row.wounds[Dancer.Lead][side]
      other =
        row.wounds[Dancer.Follow][
          if row.hold[side].get == Site.LeftHand: Side.Left else: Side.Right]
    if own.isSome and other.isSome and own.get.level != other.get.level: return true


func rowsNoted*(): seq[Row] =
  ## List every state that second note of workbook allows: one modifier at most for each dancer.
  const levels_modified = [Level.High, Level.Low]
  func ways(held: array[Side, bool]): seq[array[Side, Option[Wound]]] =
    ## List ways arms of one dancer are modified: none, or one that holds.
    result.add default(array[Side, Option[Wound]])
    for side in Side:
      if not held[side]: continue
      for modifier in Modifier:
        for level in levels_modified:
          var wounds: array[Side, Option[Wound]]
          wounds[side] = some((modifier, level))
          result.add wounds

  for name in HOLDS_WORKBOOK:
    let
      hold = framesWorkbook(name)[0].hold
      by_lead = [hold[Side.Left].isSome, hold[Side.Right].isSome]
      by_follow = [some(Site.LeftHand) in hold, some(Site.RightHand) in hold]
    for lead in ways(by_lead):
      for follow in ways(by_follow): result.add Row(hold: hold, wounds: [lead, follow])



#[ Audit ]#

func auditHolds(): seq[Finding] =
  ## Report holds that model splits by which arm lies over other.
  for name in HOLDS_WORKBOOK:
    let frames = framesWorkbook(name)
    if frames.len < 2: continue
    result.add Finding(
      kind: KindFinding.HoldMerged,
      subject: name,
      detail: "one hold of the workbook is " & $frames.len & " frames of the model, one `cut` " &
          "apart: `" & frames[0].describe & "` and `" & frames[1].describe & "`",
    )


func auditCells(): seq[Finding] =
  ## Report cells that disagree with move that model gives.
  for cell in CELLS:
    let
      subject = cell.source & " -> " & cell.destination
      named = readHelper(cell.text)
    for source in framesWorkbook(cell.source):
      for destination in framesWorkbook(cell.destination):
        let helper = classify(source, destination)
        if helper.isNone:
          result.add Finding(
            kind: KindFinding.EdgeUnsupported,
            subject: subject,
            detail: "no move joins these frames; the shortest transition is " &
                $route(source, destination).len & " moves",
          )
        elif named != helper:
          result.add Finding(
            kind: KindFinding.HelperDiffers,
            subject: subject,
            detail: "cell says '" & cell.text & "'; the model derives " & manner(helper.get),
          )


func auditEdges(): seq[Finding] =
  ## Report moves and compound moves between two holds that workbook leaves blank.
  for source_name in HOLDS_WORKBOOK:
    for destination_name in HOLDS_WORKBOOK:
      if source_name == destination_name or textCell(source_name, destination_name).isSome: continue
      let
        source = framesWorkbook(source_name)[0]
        destination = framesWorkbook(destination_name)[0]
        subject = source_name & " -> " & destination_name
        helper = classify(source, destination)
        named = compound(source, destination)
        reversed = textCell(destination_name, source_name)
      if helper.isSome and reversed.isSome:
        result.add Finding(
          kind: KindFinding.ReverseAbsent,
          subject: subject,
          detail: "the sheet fills the opposite cell with '" & reversed.get &
              "'; every move reverses, so this one is " & manner(helper.get),
        )
      elif helper.isSome:
        result.add Finding(
          kind: KindFinding.EdgeAbsent,
          subject: subject,
          detail: "the model derives " & manner(helper.get),
        )
      elif named.isSome:
        result.add Finding(
          kind: KindFinding.CompoundAbsent,
          subject: subject,
          detail: "the vocabulary stars `" & named.get.name & "`, and the model derives it here: " &
              phraseCompound(source, destination),
        )


func auditRows(): seq[Finding] =
  ## Report rows of states that break second note, or that no two joined hands can take.
  var names: seq[string]
  for row in ROWS:
    let name = row.name
    if name in names:
      result.add Finding(
        kind: KindFinding.RowRepeated, subject: name, detail: "the sheet holds this row twice")
    names.add name
    if row.isDoubled:
      result.add Finding(
        kind: KindFinding.RowDoubled,
        subject: name,
        detail: "the row gives one dancer two modifiers, which note 2 of the sheet leaves out",
      )
    if row.isSplit:
      result.add Finding(
        kind: KindFinding.RowSplit,
        subject: name,
        detail: "the joined hands are in one place, so they cannot be low and high at once",
      )
  for row in rowsNoted():
    if row.name in names: continue
    result.add Finding(
      kind: KindFinding.RowAbsent,
      subject: row.name,
      detail: "note 2 of the sheet allows this state, and no row holds it" &
          (if row.isSplit: ", though its joined hands would be low and high at once" else: ""),
    )


func audit*(): seq[Finding] = auditHolds() & auditCells() & auditEdges() & auditRows()
  ## Report everything model has to say about workbook.
