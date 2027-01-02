## Render what evaluation measured, and edits it tried, for marginalia and proposal pages alike.
##   Both pages show proposed change against pin, so both render it one way:
##     - suites beside pin's own;
##     - functions whose counts moved;
##     - times of measurands those functions serve;
##     - edits as diff of lines against file each edit finds.
##   Proposal page shows code one block per file, closed, under its status and counts. Inside,
##     each definition change adds, removes or changes shows its signature and doc. Its body
##     folds (`definitions.nim`). So reader sees what each definition is before how it works.
##     Lines in no definition follow, diffed, as other lines.
##   Marginalia shows edits under list of files they touch, each with lines removed and added.
##     Each edit's summary names file and line, then signatures of routines, tests and suites
##     edit defines. Else it names signature of one it sits in. Body, pragmas and comments
##     leave signature.
##   Diff numbers each line on side it stands on: before edit and after it, in file as edit finds
##     it. Bases of proposal and earlier edits apply first. So number is one reader finds in
##     library carrying them. Unchanged run longer than twice context folds to count of lines.
##   Proposal page condenses what evaluation measured, as docket draws it but static. Per
##     algebra, it holds one row per function that moved. Each count and its time stand as bar
##     of proposal over pin on one log axis. Operations within spread and helpers moved are
##     counted.
##   Time counts cycles at one clock, and change can lower clock that core runs its code at. So
##     note under figures names each function most of whose rows did, with its ratio in wall time.
##   Spread is read from evaluations themselves, over each function that change left alone while
##     it moved others. Time of such function moves too, most likely since change moves code beside
##     it. So range of those ratios is what page can mark by mistake, and page states it beside
##     figures it qualifies. Only evaluations over runs in use count, since fewer runs
##     read wider range. Spread holds 99% of ratios, so about one time in hundred is marked as
##     moved by mistake.
##
##   Cost: measurand counts as touched where its library function moved. Measurand served by
##     composition of several functions is left out, as `pairTimes` leaves it out of median. So
##     note on clock leaves it out too, and text of P13 gives clock of its transforms by hand.
##   Cost: function whose code changed and whose counts did not counts as left alone. So real
##     change of its time widens spread.
##   Cost: diff takes table of common lengths over lines between shared head and tail.
##     So build of page holds about million counts where whole file of about thousand lines
##         changes.

{.experimental: "strictFuncs".}

import std/[algorithm, json, math, options, sequtils, strutils, tables]

import ../[changes, definitions, markdown]
import ./[shell, words]
from ../clock import CLOCK_APART
from ../evaluations import RUNS_EVALUATION


type  # Define spread of time ratios, and lines of diff page shows.
  Spread* = object
    ## Define range that holds 99% of time ratios of functions that change left alone.
    ##   Only evaluations over runs in use count, at algebras where change moved other function.
    low*, high*: float  ## Bound ratio at 0.5th and 99.5th percentile, each measurand alone.
    count*: int  ## Count ratios spread is read from; zero where spread is assumed.
  KindLine {.pure.} = enum  ## Define what edit does to one line of diff.
    Kept, Removed, Added
  LineDiffed = object  ## Define one line of diff, numbered on each side it stands on.
    kind: KindLine  ## Mark line kept on both sides, removed from before, or added after.
    text: string  ## Hold line as written.
    number_before: int  ## Locate line in file before edit; zero where line is added.
    number_after: int  ## Locate line in file after edit; zero where line is removed.
  Fate {.pure.} = enum  ## Define what change does to definition, each by its class in style.
    Added = "added", Changed = "changed", Removed = "removed"


const  # Assume spread where few functions are left alone, and fix context of diff.
  SPREAD_ASSUMED = Spread(low: 0.92, high: 1.08, count: 0)
    ## Set spread assumed where evaluations time too few functions that change left alone.
    ##   About twice as wide each way as such functions gave on 2027-01-01, ×0.95 to ×1.04,
    ##     since few ratios can miss tails. Page states it as assumed.
  CONTEXT = 3
    ## Count unchanged lines diff keeps beside each change; longer run folds.
    ##   As `git diff` keeps by default, so page reads as reviewer's own diff.
  LUT_MESSAGE_BY_FATE: array[Fate, Message] = [
    Fate.Added: Message.DefinitionAdded,
    Fate.Changed: Message.DefinitionChanged,
    Fate.Removed: Message.DefinitionRemoved,
  ]
    ## Name message of badge that definition takes.



#[ Figures ]#

func touched*(
  evaluation: JsonNode, baselines: Table[string, JsonNode], algebra: string
): seq[string] =
  ## List measurands whose library function evaluation changed, at one algebra.
  let
    changed = evaluation{"algebras", algebra, "functions"}
    measurands = baselines.getOrDefault(algebra){"measurands"}
  if changed.isNil or measurands.isNil: return
  for id, measurand in measurands.pairs:
    if changed.hasKey(measurand{"library"}.getStr): result.add id


func spread*(
  evaluations: openArray[JsonNode], baselines: Table[string, JsonNode]
): Spread =
  ## Read spread from each function that change left alone while it moved others.
  ##   Evaluation over other count of runs reads other range of machine, so it is left out.
  ##   Algebra where nothing moved is left out too, since both builds there place code alike.
  ##     Its ratios read ×0.99 to ×1.01, where these read ×0.95 to ×1.04 (2027-01-01).
  var ratios: seq[float]
  for evaluation in evaluations:
    if evaluation{"taken", "runs"}.getInt != RUNS_EVALUATION: continue
    for algebra, measured in evaluation{"algebras"}.pairs:
      let
        moved = measured{"functions"}
        measurands = baselines.getOrDefault(algebra){"measurands"}
      if moved.isNil or moved.len == 0: continue
      for id, timing in measured{"times"}.pairs:
        let function = measurands{id, "library"}.getStr
        if function.len == 0 or moved.hasKey(function): continue  # no function names composition
        ratios.add timing[2].getFloat
  if ratios.len < 200: return SPREAD_ASSUMED  # 99% cuts at least one ratio from each end
  ratios.sort
  Spread(
    low: ratios[ratios.len div 200],
    high: ratios[ratios.len-1-ratios.len div 200],
    count: ratios.len,
  )



#[ Rendering ]#

func suitesPassed(evaluation: JsonNode, algebra: string): (int, int, Option[(int, int)]) =
  ## Read suites passed, suites run, and pair of pin where it differs.

  func passed(suites: JsonNode): (int, int) =
    ## Read suites passed, and suites run.
    (suites{"ok"}.getInt, suites{"ok"}.getInt + suites{"failed"}.getInt)

  let
    suites_pin = evaluation{"pin_suites", algebra}
    (ok, run) = passed(evaluation{"algebras", algebra, "suites"})
  (ok, run, if suites_pin.isNil or passed(suites_pin) == (ok, run): none((int, int))
    else: some(passed(suites_pin)))


func nanMoved(measured: JsonNode): (int, int) =
  ## Count measurands whose NaN results evaluation removed, and those it introduced.
  if measured{"nan"}.isNil: return
  for _, shares in measured{"nan"}.pairs:
    let (before, after) = (shares[0].getFloat, shares[1].getFloat)
    if before > 0 and after == 0: inc result[0]
    if before == 0 and after > 0: inc result[1]


func chipsVerdict*(
  evaluation: JsonNode, baselines: Table[string, JsonNode], spread: Spread
): string =
  ## Render one chip per algebra: suites, then median time over what evaluation touched.

  func medianTouched(
    evaluation: JsonNode, baselines: Table[string, JsonNode], algebra: string
  ): float =
    ## Read median time ratio over measurands evaluation touched at algebra; zero where none.
    var ratios: seq[float]
    let times = evaluation{"algebras", algebra, "times"}
    for id in touched(evaluation, baselines, algebra):
      if not times.isNil and times.hasKey(id): ratios.add times[id][2].getFloat
    if ratios.len == 0: return 0.0
    ratios.sort
    if ratios.len mod 2 == 1: ratios[ratios.len div 2]
    else: (ratios[ratios.len div 2-1] + ratios[ratios.len div 2]) / 2.0

  if evaluation.isNil: return chip(words(Message.EvaluationLacking), "fail")
  for algebra, measured in evaluation{"algebras"}.pairs:
    let
      failed = measured{"suites", "failed"}.getInt
      failed_pin = evaluation{"pin_suites", algebra, "failed"}.getInt
      (gone, came) = nanMoved(measured)
      (ok, run, pin) = suitesPassed(evaluation, algebra)
      kind = if failed > failed_pin or came > 0: "fail" else: "pass"
      median = medianTouched(evaluation, baselines, algebra)
    var text = textSuites(ok, run, pin, algebra)
    if measured{"functions"}.len > 0: text.add " · " & textMoved(measured{"functions"}.len)
    if gone > 0: text.add " · " & textNanGone(gone)
    if came > 0: text.add " · " & textNanNew(came)
    if median > 0:
      let side = if median < spread.low: "fast" elif median > spread.high: "slow" else: "flat"
      result.add chip(text & " · " & textRatio(median), kind & " " & side)
    else:
      result.add chip(text, kind)


func notesClock(
  evaluation: JsonNode, baselines: Table[string, JsonNode], algebra: string
): seq[string] =
  ## Say of each function that moved where change ran it at other clock than pin in most runs.
  ##   Loop whose code stands near step of clock can meet both clocks in each build. Then its
  ##     ratios in cycles and in wall time agree, and nothing is said.
  ##   Function speaks only where more than half of its rows did so, since one row can do so by
  ##     place of its loop alone.
  ##   Cost: step of host between builds can pass too, since it is 2.5% or more. So note gives both
  ##     clocks, and never why they differ.
  var
    measured_by_function: OrderedTable[string, seq[(float, float, float)]]
    rows_by_function: CountTable[string]
  let
    measured = evaluation{"algebras", algebra}
    measurands = baselines.getOrDefault(algebra){"measurands"}
  for id in touched(evaluation, baselines, algebra):
    let
      (clocks, timing) = (measured{"clocks_apart", id}, measured{"times", id})
      function = measurands{id, "library"}.getStr
    if timing.isNil: continue
    rows_by_function.inc function
    if clocks.isNil: continue
    let (before, after, ratio) = (clocks[0].getFloat, clocks[1].getFloat, clocks[2].getFloat)
    if abs(after / before - 1.0) <= CLOCK_APART: continue
    if abs(ratio / timing[2].getFloat - 1.0) <= CLOCK_APART: continue
    measured_by_function.mgetOrPut(function, @[]).add (before, after, ratio)
  for function, rows in measured_by_function.pairs:
    if 2 * rows.len <= rows_by_function[function]: continue
    let (before, after, ratio) = rows.sortedByIt(it[2])[rows.len div 2]  # Median of its rows.
    result.add textClock(code(function), before, after, ratio)


func tableFunctions*(evaluation: JsonNode): string =
  ## Render functions evaluation moved: multiplies, bytes and fills, pin then changed.

  func transition(before, after: JsonNode; field: string): string =
    ## Render one count at pin, then changed; word where function is on one side alone.
    let
      was =
        if before.isNil or before.kind != JObject: words(Message.SideNew)
        else: grouped(before{field}.getInt)
      now =
        if after.isNil or after.kind != JObject: words(Message.SideGone)
        else: grouped(after{field}.getInt)
    was & " → " & now

  for algebra, measured in evaluation{"algebras"}.pairs:
    let changed = measured{"functions"}
    if changed.isNil or changed.len == 0: continue
    result.add "<div class=\"table\"><table><caption>" & textMovedAt(algebra) &
        "</caption><tr><th>" & words(Message.ColumnFunction) & "</th><th>" &
        words(Message.ColumnMultiplies) & "</th><th>" & words(Message.ColumnBytesMoved) &
        "</th><th>" & words(Message.ColumnFills) & "</th></tr>"
    for key, pair in changed.pairs:
      let (before, after) = (pair{"before"}, pair{"after"})
      result.add "<tr><td>" & code(key) & "</td><td>" &
          transition(before, after, "multiplies") & "</td><td>" &
          transition(before, after, "bytes_moved") & "</td><td>" &
          transition(before, after, "fills_zero") & "</td></tr>"
    result.add "</table></div>"


func tableTimes*(evaluation: JsonNode, baselines: Table[string, JsonNode], spread: Spread): string =
  ## Render measurands evaluation touched, pin's time then changed time, per algebra.
  for algebra, measured in evaluation{"algebras"}.pairs:
    let ids = touched(evaluation, baselines, algebra)
    if ids.len == 0: continue
    result.add "<div class=\"table\"><table><caption>" & textTimesAt(algebra) &
        "</caption><tr><th>" & words(Message.ColumnMeasurand) & "</th><th>" &
        words(Message.ColumnPin) & "</th><th>" & words(Message.ColumnChanged) & "</th><th>" &
        words(Message.ColumnRatio) & "</th></tr>"
    for id in ids:
      let timing = measured{"times", id}
      if timing.isNil: continue
      let
        ratio = timing[2].getFloat
        side = if ratio < spread.low: "fast" elif ratio > spread.high: "slow" else: "flat"
      result.add "<tr class=\"" & side & "\"><td>" & toData(escapeHtml(id)) & "</td><td>" &
          timing[0].getFloat.decimal(1) & "</td><td>" & timing[1].getFloat.decimal(1) &
          "</td><td>" &
          textRatio(ratio) & "</td></tr>"
    result.add "</table></div>"
    let notes = notesClock(evaluation, baselines, algebra)
    if notes.len > 0: result.add "<p class=\"note\">" & notes.join(" ") & "</p>"


func tableNan*(evaluation: JsonNode): string =
  ## Render measurands whose share of NaN results evaluation moved, pin's then changed, per algebra.
  for algebra, measured in evaluation{"algebras"}.pairs:
    let shares = measured{"nan"}
    if shares.isNil or shares.len == 0: continue
    result.add "<div class=\"table\"><table><caption>" & textNanAt(algebra) &
        "</caption><tr><th>" & words(Message.ColumnMeasurand) & "</th><th>" &
        words(Message.ColumnPin) & "</th><th>" & words(Message.ColumnChanged) & "</th></tr>"
    for id, pair in shares.pairs:
      result.add "<tr><td>" & toData(escapeHtml(id)) & "</td><td>" &
          pair[0].getFloat.decimal(3) & "</td><td>" & pair[1].getFloat.decimal(3) & "</td></tr>"
    result.add "</table></div>"


func htmlEvidence*(
  evaluation: JsonNode, baselines: Table[string, JsonNode], spread: Spread
): string =
  ## Render what evaluation moved, condensed, per algebra.
  ##   Suites and functions moved come first, then each operation that gains or loses.
  ##   Operation shows as bars of proposal over pin on one log axis; rest is counted.
  ##   Axis spans ×1/16 to ×16 around pin, so bar left of line is gain and right is loss.
  const (exponent_low, exponent_high) = (-4, 4)

  func position(ratio: float): float =
    ## Place ratio on axis, in percent of its width, clamped.
    clamp(100.0 * (log2(ratio) - float(exponent_low)) / float(exponent_high - exponent_low),
        0.0, 100.0)

  func bar(ratio: float; label, tip: string): string =
    ## Render one bar of proposal over pin, or label alone where no ratio reads.
    if ratio <= 0:
      return "<div class=\"deviation bare\" title=\"" & escapeHtml(tip) & "\">" &
          "<div class=\"axis\"></div><span class=\"v\">" & label & "</span></div>"
    let
      (origin, at) = (position(1.0), position(ratio))
      side = if ratio < 1.0: "gain" elif ratio > 1.0: "loss" else: "flat"
    "<div class=\"deviation\" title=\"" & escapeHtml(tip) & "\"><div class=\"axis\"><i class=\"" &
        side & "\" style=\"left:" & min(origin, at).fixed & "%;width:" & abs(at - origin).fixed &
        "%\"></i></div><span class=\"v\">" & label & "</span></div>"

  func count(pair: JsonNode, field: string): (float, string, string) =
    ## Read one count of function: proposal over pin, label and tip; new or gone where one side
    ##   lacks it. Count that falls to zero reads at end of axis.
    let (before, after) = (pair{"before"}, pair{"after"})
    if before.isNil or before.kind != JObject:
      return (0.0, words(Message.SideNew), words(Message.FunctionNew))
    if after.isNil or after.kind != JObject:
      return (0.0, words(Message.SideGone), words(Message.FunctionGone))
    let
      (was, now) = (before{field}.getInt, after{field}.getInt)
      tip = textPinProposal(was, now)
    if was == 0: return (0.0, grouped(was) & " → " & grouped(now), tip)
    if now == 0: return (pow(2.0, float(exponent_low)), grouped(was) & " → 0", tip)
    (now / was, textRatio(now / was), tip)

  func titleAlgebra(algebra: string): string =
    ## Name algebra in full, as `Conformal 5D` for `cga5d`.
    textAlgebra(algebra.startsWith("cga"), parseInt(algebra[3 .. ^2]))

  if evaluation.isNil:
    return "<p class=\"note\">" & words(Message.EvaluationUnmeasured) & "</p>"
  result = "<p class=\"note\">" & textBars(spread.low, spread.high) & "</p>"
  for algebra, measured in evaluation{"algebras"}.pairs:
    let
      measurands = baselines.getOrDefault(algebra){"measurands"}
      moved = if measured{"functions"}.isNil: newJObject() else: measured{"functions"}
      (gone, came) = nanMoved(measured)
      (ok, run, pin) = suitesPassed(evaluation, algebra)
    var facts = @[textSuites(ok, run, pin), textMoved(moved.len)]
    if gone > 0: facts.add textNanGone(gone)
    if came > 0: facts.add textNanNew(came)
    result.add "<div class=\"evidence-algebra\"><p class=\"caption\"><strong>" &
        titleAlgebra(algebra) & "</strong> · " & facts.join(" · ") & "</p>"

    # One row per function moved that serves operations, kept where any count or time moved.
    var functions: OrderedTable[string, seq[string]]  # Function, operations it serves.
    for id in touched(evaluation, baselines, algebra):
      functions.mgetOrPut(measurands{id}{"library"}.getStr, @[]).add id
    var
      rows: seq[(float, string)]  # Time ratio, row.
      flat = 0
    for function, operations in functions.pairs:
      let
        pair = moved{function}
        (multiplies, label_multiplies, tip_multiplies) = count(pair, "multiplies")
        (bytes, label_bytes, tip_bytes) = count(pair, "bytes_moved")
      var ratios: seq[float]
      for id in operations:
        let timing = measured{"times", id}
        if not timing.isNil: ratios.add timing[2].getFloat
      ratios.sort
      let
        time = if ratios.len == 0: 0.0 else: ratios[ratios.len div 2]
        is_moved = multiplies != 1.0 or bytes != 1.0 or
            (time > 0 and (time < spread.low or time > spread.high))
      if not is_moved:
        flat += operations.len
        continue
      rows.add (time, "<tr><td>" & code(function) & "<span class=\"serves\">" &
          toData(operations.mapIt(escapeHtml(it)).join(", ")) & "</span></td><td>" &
          bar(multiplies, label_multiplies, tip_multiplies) & "</td><td>" &
          bar(bytes, label_bytes, tip_bytes) & "</td><td>" &
          bar(time, if time > 0: textRatio(time) else: words(Message.Untimed),
            textOperations(ratios.len)) & "</td></tr>")
    rows.sort(proc (a, b: (float, string)): int = cmp(a[0], b[0]))
    if rows.len > 0:
      result.add "<div class=\"table\"><table><tr><th>" & words(Message.ColumnServed) &
          "</th><th>" & words(Message.ColumnMultiplies) & "</th><th>" &
          words(Message.ColumnBytesMoved) & "</th><th>" & words(Message.ColumnTime) &
          "</th></tr>" & rows.mapIt(it[1]).join & "</table></div>"
    var notes: seq[string]
    if rows.len == 0: notes.add words(Message.MovedNone)
    if flat > 0: notes.add textFlat(flat)
    notes.add notesClock(evaluation, baselines, algebra)
    let others = block:
      var names: seq[string]
      for function, _ in moved.pairs:
        if function notin functions: names.add code(function)
      names
    if others.len > 0: notes.add textMovedOther(others.join(", "))
    if notes.len > 0: result.add "<p class=\"note\">" & notes.join(" ") & "</p>"
    result.add "</div>"


func diffLines(before, after: seq[string]; first_before, first_after: int): seq[LineDiffed] =
  ## Compare lines through longest common subsequence; removal stands before addition it pairs with.
  ##   `first_before` and `first_after` number first line of each side; zero leaves side bare.

  func lineNumber(first, index: int): int =
    ## Give number of line `index` of side opening at `first`; zero where side is bare.
    if first > 0: first + index else: 0

  # Trim head and tail both sides share, so table spans changed middle alone.
  var head, tail = 0
  while head < before.len and head < after.len and before[head] == after[head]: inc head
  while tail < before.len - head and tail < after.len - head and
      before[^(tail+1)] == after[^(tail+1)]:
    inc tail
  let
    (count_before, count_after) = (before.len - head - tail, after.len - head - tail)
    width = count_after + 1

  # Count longest common subsequence of each pair of suffixes of middle.
  var lengths = newSeq[int]((count_before + 1) * width)
  for i in countdown(count_before - 1, 0):
    for j in countdown(count_after - 1, 0):
      lengths[i * width + j] =
        if before[head+i] == after[head+j]: lengths[(i+1)*width+j+1] + 1
        else: max(lengths[(i+1)*width+j], lengths[i*width+j+1])

  # Walk from start: keep shared line, else remove or add toward longer common suffix.
  for index in 0..<head:
    result.add LineDiffed(
      kind: KindLine.Kept,
      text: before[index],
      number_before: lineNumber(first_before, index),
      number_after: lineNumber(first_after, index),
    )
  var (i, j) = (0, 0)
  while i < count_before or j < count_after:
    if i < count_before and j < count_after and before[head+i] == after[head+j]:
      result.add LineDiffed(
        kind: KindLine.Kept,
        text: before[head+i],
        number_before: lineNumber(first_before, head + i),
        number_after: lineNumber(first_after, head + j),
      )
      inc i
      inc j
    elif i < count_before and
        (j == count_after or lengths[(i+1)*width+j] >= lengths[i*width+j+1]):
      result.add LineDiffed(
        kind: KindLine.Removed,
        text: before[head+i],
        number_before: lineNumber(first_before, head + i),
      )
      inc i
    else:
      result.add LineDiffed(
        kind: KindLine.Added,
        text: after[head+j],
        number_after: lineNumber(first_after, head + j),
      )
      inc j
  for index in 0..<tail:
    result.add LineDiffed(
      kind: KindLine.Kept,
      text: before[before.len-tail+index],
      number_before: lineNumber(first_before, before.len - tail + index),
      number_after: lineNumber(first_after, after.len - tail + index),
    )


func toLines(text: string): seq[string] =
  ## Split text into lines, one closing line break dropped; empty text holds none.
  if text.len == 0: return
  (if text.endsWith("\n"): text[0 .. ^2] else: text).splitLines


func textCounts(lines: seq[LineDiffed]): string =
  ## Count lines removed and added, as `-2 +5`.
  "<span class=\"removed\">-" & grouped(lines.countIt(it.kind == KindLine.Removed)) &
      "</span> <span class=\"added\">+" & grouped(lines.countIt(it.kind == KindLine.Added)) &
      "</span>"


func htmlDiff(lines: seq[LineDiffed], language = ""): string =
  ## Render diff as numbered lines, each unchanged run past context folded to its count.
  ##   Lines of Nim take marks of their tokens, as fenced Nim does.

  func cellLine(number: int): string =
    ## Render line number, or empty cell where side holds no such line.
    "<td class=\"ln\">" & (if number > 0: $number else: "") & "</td>"

  # Show each change with context beside it; lone hidden line shows, since its fold is no shorter.
  var is_shown = newSeq[bool](lines.len)
  for index, line in lines:
    if line.kind == KindLine.Kept: continue
    for near in max(0, index - CONTEXT) .. min(lines.len - 1, index + CONTEXT):
      is_shown[near] = true
  for index in 0..<lines.len:
    if (index == 0 or is_shown[index-1]) and (index == lines.len - 1 or is_shown[index+1]):
      is_shown[index] = true

  # Render rows, folding each hidden run.
  result = "<div class=\"diff\"><table>"
  var index = 0
  while index < lines.len:
    if not is_shown[index]:
      var last = index
      while last + 1 < lines.len and not is_shown[last+1]: inc last
      let count = last - index + 1
      result.add "<tr class=\"fold\"><td colspan=\"4\">" & textUnchanged(count) & "</td></tr>"
      index = last + 1
      continue
    let (row, sign) = case lines[index].kind
      of KindLine.Kept: ("kept", " ")
      of KindLine.Removed: ("removed", "-")
      of KindLine.Added: ("added", "+")
    result.add "<tr class=\"" & row & "\">" & cellLine(lines[index].number_before) &
        cellLine(lines[index].number_after) & "<td class=\"sign\">" & sign &
        "</td><td class=\"text\">" & toData(
          if language == "nim": renderNim(lines[index].text) else: escapeHtml(lines[index].text)
        ) & "</td></tr>"
    inc index
  result.add "</table></div>"


func htmlEdits*(change: Change, files: Table[string, string]): string =
  ## Render files change touches, then each edit open as diff, under summary naming where it lands.
  ##   `files` is library as change finds it: pin, with bases of proposal applied.
  ##   Summary names signatures edit defines or sits in.
  const declarations = ["func ", "proc ", "iterator ", "template ", "macro ", "method ",
    "converter ", "suite ", "test "]
    ## List words opening declaration whose signature summary shows.

  func spacesLeading(line: string): int =
    ## Count spaces line opens with.
    line.len - line.strip(trailing = false).len

  func isDeclaration(line: string): bool =
    ## Tell whether line opens routine, test or suite.
    let stripped = line.strip(trailing = false)
    declarations.anyIt stripped.startsWith(it)

  func signature(lines: openArray[string], first: int): (string, int) =
    ## Read declaration opening at `first`, continued while its brackets stay open.
    ##   Drop body, pragmas and comment, and fold whitespace.
    ##   Return signature and last line read.

    func depthAfter(text: string, depth: int): int =
      ## Count brackets left open after text, outside strings and backticks.
      result = depth
      var is_quoted, is_ticked = false
      for c in text:
        if c == '"' and not is_ticked: is_quoted = not is_quoted
        elif c == '`' and not is_quoted: is_ticked = not is_ticked
        elif is_quoted or is_ticked: continue
        elif c in {'(', '[', '{'}: inc result
        elif c in {')', ']', '}'}: dec result

    var
      text = lines[first].strip
      depth = depthAfter(text, 0)
      last = first
    while depth > 0 and last + 1 < lines.len:
      inc last
      text.add " " & lines[last].strip
      depth = depthAfter(lines[last], depth)
    var
      cut = text.len
      level = 0
      is_quoted, is_ticked = false
    for index, c in text:
      if c == '"' and not is_ticked: is_quoted = not is_quoted
      elif c == '`' and not is_quoted: is_ticked = not is_ticked
      elif is_quoted or is_ticked: continue
      elif c in {'(', '[', '{'}: inc level
      elif c in {')', ']', '}'}: dec level
      elif level == 0 and c == '#':
        cut = index
        break
      elif level == 0 and c == '=' and index > 0 and text[index-1] == ' ' and
          (index + 1 == text.len or text[index+1] == ' '):
        cut = index
        break
    var clean = text[0..<cut]
    while "{." in clean and ".}" in clean:
      let
        opening = clean.find("{.")
        closing = clean.find(".}", opening)
      if closing < 0: break
      clean = clean[0..<opening] & clean[closing+2 .. ^1]
    clean = clean.splitWhitespace.join(" ").replace("( ", "(").replace(" )", ")")
      .replace(";)", ")").replace(",)", ")")
    (clean.strip(chars = {' ', ':'}), last)

  func declared(text: string): seq[string] =
    ## Read signature of each declaration text holds, less those nested in another.
    let lines = text.splitLines
    var
      index = 0
      open_at = -1
    while index < lines.len:
      let line = lines[index]
      if line.strip.len > 0 and open_at >= 0 and line.spacesLeading <= open_at: open_at = -1
      if line.isDeclaration and open_at < 0:
        let (found, last) = signature(lines, index)
        result.add found
        open_at = line.spacesLeading
        index = last
      inc index

  func enclosing(source, quote: string; at: int): Option[string] =
    ## Read signature of declaration that line `at` of source sits in; none at top level.
    if at <= 0: return none(string)
    let lines = source.splitLines
    var level = high(int)
    for line in quote.splitLines:
      if line.strip.len > 0:
        level = line.spacesLeading
        break
    var index = at - 2
    while index >= 0 and level > 0:
      let line = lines[index]
      if line.strip.len > 0 and not line.strip.startsWith("#") and line.spacesLeading < level:
        if line.isDeclaration: return some(signature(lines, index)[0])
        if line.strip[0] in {')', ']', '}'}:
          # Header closing at its own indent, as `): untyped =`; its opening line is next above
          #   at same indent.
          var opening = index - 1
          while opening >= 0 and
              (lines[opening].strip.len == 0 or lines[opening].spacesLeading > line.spacesLeading):
            dec opening
          if opening >= 0 and lines[opening].isDeclaration:
            return some(signature(lines, opening)[0])
        level = line.spacesLeading
      dec index
    none(string)

  func htmlSignatures(label: Message, signatures: openArray[string]): string =
    ## Render signatures under label; empty where none.
    if signatures.len == 0: return ""
    result = "<span class=\"signatures\"><span class=\"label\">" & words(label) & "</span>"
    for found in signatures: result.add code(found)
    result.add "</span>"

  # Diff each edit against file as it finds it, earlier edits applied.
  var
    current = files
    paths: seq[string]
    diffs: Table[string, seq[LineDiffed]]
    sections: seq[string]
  for edit in change.edits:
    let
      before = current.getOrDefault(edit.path)
      is_applied = applyChange(current, Change(edits: @[edit]), "").len == 0
    var lines: seq[LineDiffed]
    case edit.kind
    of KindEdit.Add:
      lines = diffLines(@[], toLines(edit.replacement), 0, 1)
      sections.add "<details class=\"edit\" open><summary><span class=\"where\">" &
          textAdds(code(edit.path)) & " · " & textCounts(lines) & "</span>" &
          htmlSignatures(Message.EditDefines, declared(edit.replacement)) & "</summary>"
    of KindEdit.Replace:
      lines = diffLines(toLines(before), toLines(edit.replacement), 1, 1)
      let changed = block:  # Signatures absent from file it replaces: new or changed.
        let kept = declared(before)
        declared(edit.replacement).filterIt(it notin kept)
      sections.add "<details class=\"edit\" open><summary><span class=\"where\">" &
          textReplaces(code(edit.path), code(edit.digest)) & " · " & textCounts(lines) &
          "</span>" & htmlSignatures(Message.EditDefines, changed) & "</summary>"
    of KindEdit.Quote:
      let
        at = if is_applied: before.lineQuoted(edit.quote) else: 0
        where = if at > 0: edit.path & ":" & $at else: edit.path  # quote gone from file
        defined = declared(edit.replacement)
        context =
          if defined.len > 0: htmlSignatures(Message.EditDefines, defined)
          else:
            let inside = enclosing(before, edit.quote, at)
            if inside.isSome: htmlSignatures(Message.EditInside, [inside.get]) else: ""
      lines = diffLines(toLines(edit.quote), toLines(edit.replacement), at, at)
      sections.add "<details class=\"edit\" open><summary><span class=\"where\">" & code(where) &
          " · " & textCounts(lines) & "</span>" & context & "</summary>"
    sections[^1].add htmlDiff(lines) & "</details>"
    if edit.path notin diffs: paths.add edit.path
    diffs.mgetOrPut(edit.path, @[]).add lines

  # List files touched, each with lines removed and added, above edits.
  result = "<ul class=\"files\">"
  for path in paths: result.add "<li>" & code(path) & " " & textCounts(diffs[path]) & "</li>"
  result.add "</ul>" & sections.join


func htmlCode*(change: Change, files: Table[string, string]): string =
  ## Render change one block per file, closed, under its status and counts. Inside, each
  ##   definition change adds, removes or changes shows signature and doc, and folds body.
  ##   Lines in no definition follow, diffed, as other lines.
  ##   `files` is library as change finds it: pin, with bases of proposal applied.
  ##   Edit that misfits still shows, under note. `drive` names misfit of active proposal, never
  ##     of frozen one, which applies at no pin.
  var
    after = files
    notes: Table[string, seq[(string, string)]]  # Label and note of each whole file, by path.
    unfit: Table[string, seq[(Edit, int)]]  # Quote edit that misfits, and its count of quote.
  for edit in change.edits:
    let held = after.getOrDefault(edit.path)
    if applyChange(after, Change(edits: @[edit]), "").len == 0: continue
    if edit.kind == KindEdit.Quote:
      unfit.mgetOrPut(edit.path, @[]).add (edit, held.count(edit.quote))
      continue
    # Whole file stands against file that change finds: its diff then holds what changed since.
    let note =
      if edit.kind == KindEdit.Add:
        (words(Message.FileHeld), words(Message.FileHeldNote))
      elif edit.path notin after: (words(Message.FileLacking), words(Message.FileLackingNote))
      else: (words(Message.DigestMoved), textDigestMoved(code(edit.digest), code(held.digest)))
    notes.mgetOrPut(edit.path, @[]).add note
    after[edit.path] = edit.replacement
  var paths: seq[string]
  for edit in change.edits:
    if edit.path notin paths: paths.add edit.path

  for path in paths:
    let
      lines_before = toLines(files.getOrDefault(path))
      lines_after = toLines(after.getOrDefault(path))
      before = splitDefinitions(lines_before)
      later = splitDefinitions(lines_after)
      status =  # Follows notes: addition over held file replaces it; quote alone finds none.
        if path notin files:
          if change.edits.anyIt(it.path == path and it.kind != KindEdit.Quote): Message.FileAdded
          else: Message.FileAbsent
        elif change.edits.anyIt(it.path == path and it.kind != KindEdit.Quote):
          Message.FileReplaced
        else: Message.FileEdited
    var
      sections: seq[string]
      tally: array[Fate, int]
      is_covered_before = newSeq[bool](lines_before.len)
      is_covered_after = newSeq[bool](lines_after.len)
    for definition in before:
      for index in definition.first ..< definition.first + definition.head.len +
          definition.doc.len + definition.body.len:
        is_covered_before[index] = true
    for definition in later:
      for index in definition.first ..< definition.first + definition.head.len +
          definition.doc.len + definition.body.len:
        is_covered_after[index] = true

    # Keep definitions that differ, each with how it changed.
    var shown: seq[(Fate, Definition, Definition)]  # What change does, before, after.
    for pair in pairDefinitions(before, later):
      let
        old = if pair.before >= 0: before[pair.before] else: Definition()
        now = if pair.after >= 0: later[pair.after] else: Definition()
      if pair.before >= 0 and pair.after >= 0 and old.head == now.head and old.doc == now.doc and
          old.body == now.body:
        continue
      let fate =
        if pair.before < 0: Fate.Added
        elif pair.after < 0: Fate.Removed
        else: Fate.Changed
      inc tally[fate]
      shown.add (fate, old, now)

    func isBare(definition: Definition): bool =
      ## Tell whether definition is one line of import or statement, with no doc or body.
      definition.kind in ["import", "statement"] and definition.head.len == 1 and
          definition.doc.len == 0 and definition.body.len == 0

    var index = 0
    while index < shown.len:
      let (fate, old, now) = shown[index]
      let
        definition = if fate == Fate.Removed: old else: now
        start_old = old.first + old.head.len + old.doc.len + 1  # Line body opens on.
        start_now = now.first + now.head.len + now.doc.len + 1
      var
        section = "<div class=\"definition " & $fate & "\">"
        labels: seq[string]  # Change, where file holds more than additions, then context.
      if status != Message.FileAdded:
        labels.add "<span class=\"badge " & $fate & "\">" & words(LUT_MESSAGE_BY_FATE[fate]) &
            "</span>"

      # Run of bare lines added or removed together shows as one block of its source lines.
      var last = index
      if fate != Fate.Changed and definition.isBare:
        while last + 1 < shown.len and shown[last+1][0] == fate and
            (if fate == Fate.Added: shown[last+1][2] else: shown[last+1][1]).isBare and
            (if fate == Fate.Added: shown[last+1][2] else: shown[last+1][1]).context ==
                definition.context:
          inc last
      if definition.context.len > 0: labels.add textUnder(code(definition.context))
      if labels.len > 0: section.add "<p class=\"where\">" & labels.join(" ") & "</p>"
      if last > index:
        let
          source = if fate == Fate.Added: lines_after else: lines_before
          final = (if fate == Fate.Added: shown[last][2] else: shown[last][1]).first
          lines = source[definition.first .. final]
        section.add(
          if fate == Fate.Added: renderFence(lines, "nim", definition.first + 1)
          else: htmlDiff(diffLines(lines, @[], definition.first + 1, 0), "nim")
        )
        sections.add section & "</div>"
        index = last + 1
        continue

      # Signature and doc: diffed where they changed, else as code.
      if fate == Fate.Changed and (old.head != now.head or old.doc != now.doc):
        section.add htmlDiff(diffLines(old.head & old.doc, now.head & now.doc, old.first + 1,
            now.first + 1), "nim")
      elif fate == Fate.Removed:
        section.add htmlDiff(diffLines(old.head & old.doc, @[], old.first + 1, 0), "nim")
      else:
        section.add renderFence(now.head & now.doc, "nim", now.first + 1)

      # Body folds under count of its lines, and of lines it removes and adds.
      if old.body.len > 0 or now.body.len > 0:
        let (label, content) =
          if fate == Fate.Added:
            (textBody(now.body.len), renderFence(now.body, "nim", start_now))
          elif fate == Fate.Removed:
            (textBody(old.body.len), htmlDiff(diffLines(old.body, @[], start_old, 0), "nim"))
          elif old.body == now.body:
            (textBody(now.body.len, is_unchanged = true), renderFence(now.body, "nim", start_now))
          else:
            let lines = diffLines(old.body, now.body, start_old, start_now)
            ((if now.body.len == 0: words(Message.BodyRemoved) else: textBody(now.body.len)) &
                " · " & textCounts(lines), htmlDiff(lines, "nim"))
        section.add "<details class=\"body\"><summary>" & label & "</summary>" & content &
            "</details>"
      sections.add section & "</div>"
      inc index

    # Lines in no definition: comments, markers and `when` lines, numbered where they stand.
    var
      rest_before, rest_after: seq[string]
      numbers_before, numbers_after: seq[int]
    for index, line in lines_before:
      if not is_covered_before[index] and line.strip.len > 0:
        rest_before.add line
        numbers_before.add index + 1
    for index, line in lines_after:
      if not is_covered_after[index] and line.strip.len > 0:
        rest_after.add line
        numbers_after.add index + 1
    var rest = diffLines(rest_before, rest_after, 1, 1)
    for line in rest.mitems:
      if line.number_before > 0: line.number_before = numbers_before[line.number_before - 1]
      if line.number_after > 0: line.number_after = numbers_after[line.number_after - 1]
    if rest.anyIt(it.kind != KindLine.Kept):
      sections.add "<div class=\"definition other\"><p class=\"where\">" &
          "<span class=\"badge\">" & words(Message.LinesOther) & "</span> " &
          textLinesOther(code("when")) & "</p>" & htmlDiff(rest, "nim") & "</div>"

    # Each quote edit that misfits shows as written, with no line numbers, after all else.
    for (edit, count) in unfit.getOrDefault(path):
      sections.add "<div class=\"definition other\"><p class=\"where\">" &
          "<span class=\"badge\">" & words(Message.EditWritten) & "</span> " &
          (if count == 1: words(Message.EditPartial) else: textQuoted(count)) & "</p>" &
          htmlDiff(diffLines(toLines(edit.quote), toLines(edit.replacement), 0, 0), "nim") &
          "</div>"

    var parts: seq[string]
    if status == Message.FileAdded: parts.add textDefinitions(tally[Fate.Added])
    else:
      if tally[Fate.Changed] > 0: parts.add textChanged(tally[Fate.Changed])
      if tally[Fate.Added] > 0: parts.add textAdded(tally[Fate.Added])
      if tally[Fate.Removed] > 0: parts.add textRemoved(tally[Fate.Removed])
    for (label, _) in notes.getOrDefault(path): parts.add label
    if path in unfit: parts.add textWritten(unfit[path].len)
    let noted = notes.getOrDefault(path).mapIt("<p class=\"note\">" & it[1] & "</p>").join
    result.add "<details class=\"file\"><summary>" & code(path) & " <span class=\"status\">" &
        words(status) & "</span> <span class=\"tally\">" & parts.join(" · ") & "</span> " &
        textCounts(diffLines(lines_before, lines_after, 1, 1)) & "</summary>" &
        "<div class=\"definitions\">" & noted & sections.join & "</div></details>"
