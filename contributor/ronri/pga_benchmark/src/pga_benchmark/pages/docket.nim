## Render gap docket: every measurand at pin against both lower bounds, one tab per algebra.
##   Docket is monitoring page. It shows what library spends now, read from committed baselines.
##     It shows also how far each measurand sits from multivector and type optimised lower
##     bounds. It shows nothing baselines do not hold, so it is current exactly when they are.
##   Each measure of row is one deviation bar on one log axis whole page shares. Bar is library
##     over what it is measured against, so ×1 is at that and length reads as factor. Typed row is
##     measured against reference, and its count bars tick multivector lower bound. General row
##     counts against multivector lower bound, and times against dense form (`dense.nim`).
##     Time bar ends at median of run ratios, and each run is one tick on it.
##   Proposals close on it. Each proposal's evaluation overlays its changed functions. Docket
##     counts which operations would then stand at bound, one bar per count.
##   Rows carry CSS hooks rather than script: class per filter, custom property per sort key.
##     Dropdowns name them, and rules body generates read chosen option, by `:has()` on controls
##     alone. So one list here spells option and rule alike.
##     Search box is only script. Row hides while its words lack any word typed, as Architect chose
##     at cost of script. Script is Nim, `find.nim`, which driver compiles to JavaScript and passes
##     in; rule it applies is `search.isFound`.
##   Rules docket alone draws with ride in its body, `STYLE`; shell keeps rules pages share.
##     So change to docket's look moves docket's digest alone, and no other page needs publishing.
##     Cost: docket's look reads from two files.
##
##   Cost: every row renders once per page whatever filter reader picks.
##     Page of 150 rows of four algebras stays under one megabyte.

{.experimental: "strictFuncs".}

import std/[algorithm, json, math, options, sequtils, strutils, tables]

import ../markdown
import ./[shell, words]
from ../gaps import TOLERANCE
from ../report import isModuleLibrary, median


type  # Define rows of docket with their figures, and parts of page that shows them.
  Figures = object  ## Define one implementation's counts and bytes moved for one measurand.
    multiplies, divides, bytes, read, written, zeroed, intermediates, copied: int
    fills, count_intermediates, copies, checks: int
    is_inline: bool
  FiguresBound = object  ## Define multivector lower bound of one measurand, read and written split.
    multiplies, divides, bytes, read, written: int
    shape: string
    steps: seq[string]
    is_chain: bool
  Row = object  ## Define one measurand as docket shows it.
    id, measurand, symbol, expression, cite: string
    operation: string
      ## Name operation measurand applies: own id on general row, id less operand kinds on typed.
    operands: seq[string]
      ## List operand kinds of typed row as id spells them, as `round_point`; empty on general row.
    is_general: bool
    library, reference, dense: Option[Figures]
    bound: Option[FiguresBound]
    ns_library, ns_against, share_nan: float
      ## Hold library time, time of what row is timed against, and share of results carrying NaN.
      ##   Typed row is timed against reference, and general row against dense form.
    ns_runs_library, ns_runs_against: seq[float]
      ## List median of each run, in run order, paired by index.
  Axis = object
    ## Define log axis every deviation bar on page shares: whole powers of two, low to high.
    exponent_low, exponent_high: int
  Measure {.pure.} = enum  ## Define measures of row, each by class its bar takes.
    Multiplies = "multiplies", Bytes = "bytes", Time = "time"
  Deviation = object
    ## Define one deviation bar: library over lower bound it is measured against, and its marks.
    measure: Measure  ## Tell which measure bar shows.
    ratio: float  ## Give ratio of library over lower bound; zero where none reads.
    is_over_zero: bool
      ## Tell whether lower bound is zero and library spends above it, so bar runs to axis end.
    tick: float  ## Mark where multivector lower bound stands, as ratio; zero where none is marked.
    runs: seq[float]  ## List ratio of each run, in run order; empty where runs are not recorded.
    label, tip: string  ## Hold text beside bar, and text on hover.
  Tally = object  ## Define counts of one population of rows against bound.
    bounded, at_multiplies, at_bytes, chains: int
    sums_library, sums_bound, sums_reference: array[2, int]
    full: int
  Parity = object
    ## Define operations at multivector lower bound on one count, now against one proposal.
    ##   Each operation counts once, so each segment of its bar is exact, never difference of sums.
    bounded, bounded_proposal: int
      ## Count operations bounded now, and with proposal, less any whose function proposal drops.
    kept, gained, lost: int
      ## Count operations at bound now and with proposal, with proposal alone, and now alone.
  Sheet* = object  ## Define one algebra's documents docket reads.
    name*, title*: string  ## Name algebra briefly and in full, as `rga4d` and `Rigid 4D`.
    dimensions*: int  ## Count vector space dimensions.
    measurements_static*, measurements_runtime*: JsonNode  ## Hold committed baselines at pin.
  Overlay* = object  ## Define one proposal's changed functions per algebra, and where its page is.
    name*, title*, url*: string
      ## Hold proposal name, title and published URL; empty URL where unpublished.
    functions*: Table[string, JsonNode]
      ## Map algebra name to changed functions, as evaluation records them.


const  # List operand kinds, sorts and filters that docket page offers, and bound its bars.
  SHARE_BAR_LEAST = 0.8
    ## Set least width of bar of any amount, in percent of its track, so no amount reads as none.
    ##   Takes 1 px of track of 125 px (intended).
  KINDS = ["point", "line", "plane", "motor", "flector", "round_point", "dipole", "circle",
    "sphere", "flat_point", "flat_line", "flat_plane", "scalar"]
    ## List operand kinds as typed measurand's id spells them, in order operand dropdown lists them.
  SORTS = [("bytes", Message.SortBytes), ("multiplies", Message.SortMultiplies),
    ("time", Message.SortTime), ("spread", Message.SortSpread), ("divides", Message.SortDivides),
    ("checks", Message.SortChecks)]
    ## Sort key and its option; row's rank under key is custom property `--o-<key>`.
  SHOWS = [("over", words(Message.ShowOver), false),
    ("over-multiplies", words(Message.ShowOverMultiplies), false),
    ("over-bytes", words(Message.ShowOverBytes), false),
    ("over-time", textTimeOver(TOLERANCE), false),
    ("at-bound", words(Message.ShowAtBound), false), ("chain", words(Message.ShowChain), false),
    ("checks", words(Message.ShowChecks), false), ("fills", words(Message.ShowFills), false),
    ("nan", words(Message.ShowNan), false), ("typed", words(Message.ShowTyped), true)]
    ## Pair row class with words of its option, and whether option shows only beside typed
    ##   measurands. Words stand here, since one of them holds value.
  LUT_MESSAGE_BY_MEASURE: array[Measure, Message] = [
    Measure.Multiplies: Message.MeasureMultiplies,
    Measure.Bytes: Message.MeasureBytes,
    Measure.Time: Message.MeasureTime,
  ]
    ## Name message beside bar of each measure.



#[ Reading ]#

func rowsDocket(sheet: Sheet, ids: JsonNode): seq[Row] =
  ## Read one row per catalogued measurand, docket order; `ids` is docket file whole.

  func figures(function: JsonNode): Option[Figures] =
    ## Read counts and bytes moved of one function; none where function is absent.
    if function.isNil or function.kind != JObject: return none(Figures)
    let
      totals = function{"total"}
      moved = function{"movement"}
    some(
      Figures(
        multiplies: totals{"multiplies"}.getInt,
        divides: totals{"divides"}.getInt,
        bytes: moved{"bytes_moved"}.getInt,
        read: moved{"bytes_read"}.getInt,
        written: moved{"bytes_written"}.getInt,
        zeroed: moved{"bytes_zeroed"}.getInt,
        intermediates: moved{"bytes_intermediates"}.getInt,
        copied: moved{"bytes_copied"}.getInt,
        fills: totals{"fills_zero"}.getInt,
        count_intermediates: totals{"intermediates"}.getInt,
        copies: totals{"copies"}.getInt,
        checks: totals{"checks"}.getInt,
        is_inline: function{"inline"}.getBool,
      ),
    )

  func figuresBound(bound: JsonNode, width: int): Option[FiguresBound] =
    ## Read bound with read and written bytes split out; none where no rule derived.
    ##   Scalar-valued shapes write one double; scale reads operand and one scalar.
    if bound.isNil or bound.kind != JObject: return none(FiguresBound)
    let
      steps = bound{"steps"}.getElems.mapIt(it.getStr)
      shape = bound{"shape"}.getStr
      last = if steps.len > 0: steps[^1] else: shape
      is_chain = bound{"is_chain"}.getBool
      bytes = bound{"bytes_moved"}.getInt
      (read, written) =
        if last == "Scale" and not is_chain: (width + 8, width)
        elif last in ["FormScalar", "NormSquared", "Norm", "NormPartSquared", "NormPart"]:
          (bytes - 8, 8)
        else: (bytes - width, width)
    some(
      FiguresBound(
        multiplies: bound{"multiplies"}.getInt,
        divides: bound{"divides"}.getInt,
        bytes: bytes,
        read: read,
        written: written,
        shape: shape,
        steps: steps,
        is_chain: is_chain,
      ),
    )

  func runsMedian(timing: JsonNode): seq[float] =
    ## Read median of each run in run order; empty where runs are not recorded.
    timing{"ns_runs"}.getElems.mapIt(it.getFloat)

  func split(id: string, count_operands: int): (string, seq[string]) =
    ## Split typed measurand's id into operation and operand kinds, as catalogue joins them.
    ##   One kind per operand, last first, longest kind where two end id alike.
    result[0] = id
    for _ in 1..count_operands:
      var kind = ""
      for candidate in KINDS:
        if result[0].endsWith("_" & candidate) and candidate.len > kind.len: kind = candidate
      if kind.len == 0: break
      result[0].setLen(result[0].len - kind.len - 1)
      result[1].insert(kind, 0)

  let
    width = 8 shl sheet.dimensions
    functions = sheet.measurements_static{"functions"}
    timings = sheet.measurements_runtime{"measurands"}
  for id, measurand in sheet.measurements_static{"measurands"}.pairs:
    let
      key_library = measurand{"library"}.getStr
      key_reference = measurand{"reference"}.getStr
      key_dense = measurand{"dense"}.getStr
      timing = timings{id}
      timing_library = if timing.isNil: nil else: timing{"library"}
      timing_against =
        if timing.isNil: nil
        elif key_reference.len > 0: timing{"reference"}
        else: timing{"dense"}
      is_timed_library = not timing_library.isNil and timing_library.kind == JObject
      is_timed_against = not timing_against.isNil and timing_against.kind == JObject
      (operation, operands) =
        if key_reference.len == 0: (id, newSeq[string]())
        else: split(id, measurand{"arity"}.getInt(2))
    result.add Row(
      id: ids{"ids", sheet.name & "/" & id}.getStr,
      measurand: id,
      symbol: measurand{"symbol"}.getStr,
      expression: measurand{"expression"}.getStr,
      cite: measurand{"cite"}.getStr,
      operation: operation,
      operands: operands,
      is_general: key_reference.len == 0,
      library: figures(functions{key_library}),
      reference:
        if key_reference.len == 0: none(Figures) else: figures(functions{key_reference}),
      dense: if key_dense.len == 0: none(Figures) else: figures(functions{key_dense}),
      bound: figuresBound(measurand{"bound"}, width),
      ns_library: if is_timed_library: timing_library{"ns_median"}.getFloat else: 0.0,
      ns_against: if is_timed_against: timing_against{"ns_median"}.getFloat else: 0.0,
      share_nan: if is_timed_library: timing_library{"share_nan"}.getFloat else: 0.0,
      ns_runs_library: if is_timed_library: runsMedian(timing_library) else: @[],
      ns_runs_against: if is_timed_against: runsMedian(timing_against) else: @[],
    )
  result.sort(proc (left, right: Row): int = cmp(left.id, right.id))



#[ Ratios ]#

func metric(figures: Option[Figures], is_bytes: bool): Option[int] =
  ## Read bytes or multiplies of figures; none where figures are absent.
  if figures.isNone: none(int)
  elif is_bytes: some(figures.get.bytes)
  else: some(figures.get.multiplies)


func metric(bound: Option[FiguresBound], is_bytes: bool): Option[int] =
  ## Read bytes or multiplies of bound; none where no rule derived.
  if bound.isNone: none(int)
  elif is_bytes: some(bound.get.bytes)
  else: some(bound.get.multiplies)


func target(row: Row, is_bytes: bool): (Option[int], bool) =
  ## Read what row's count is measured against, and whether that is reference.
  ##   Reference on typed row that carries one, multivector lower bound else.
  if not row.is_general and row.reference.isSome:
    (metric(row.reference, is_bytes), true)
  else:
    (metric(row.bound, is_bytes), false)


func ratioCount(row: Row, is_bytes: bool): float =
  ## Read library over what row's count is measured against.
  ##   One where both are zero.
  ##   Zero where either is absent or only lower bound is zero, so no ratio reads.
  let
    library = metric(row.library, is_bytes)
    target = target(row, is_bytes)[0]
  if library.isNone or target.isNone: 0.0
  elif target.get > 0: library.get / target.get
  elif library.get == 0: 1.0
  else: 0.0


func ratiosRuns(row: Row): seq[float] =
  ## Read library time over what row is timed against, run by run.
  ##   Runs pair by index, since one run times both.
  ##   Empty where runs are not recorded on both.
  if row.ns_runs_library.len != row.ns_runs_against.len: return
  for index, ns in row.ns_runs_library:
    if ns > 0 and row.ns_runs_against[index] > 0: result.add ns / row.ns_runs_against[index]


func ratioTime(row: Row): float =
  ## Read library time over what row is timed against.
  ##   Median of run ratios, or ratio of medians where runs are not recorded.
  ##   Zero where either is untimed.
  if row.ns_library <= 0 or row.ns_against <= 0: return 0.0
  let ratios = row.ratiosRuns
  if ratios.len > 0: median(ratios) else: row.ns_library / row.ns_against


func position(axis: Axis, ratio: float): float =
  ## Read where ratio sits on axis, in percent of its width, clamped to axis.
  let span = float(axis.exponent_high - axis.exponent_low)
  clamp(100.0 * (log2(ratio) - float(axis.exponent_low)) / span, 0.0, 100.0)



#[ Facts ]#

func tally(rows: openArray[Row], is_typed: bool): Tally =
  ## Count rows at bound and sum their spending; typed population counts rows with all three.
  for row in rows:
    if not is_typed and not row.is_general: continue
    if row.library.isNone or row.bound.isNone: continue
    let (library, bound) = (row.library.get, row.bound.get)
    inc result.bounded
    if library.multiplies <= bound.multiplies: inc result.at_multiplies
    if library.bytes <= bound.bytes: inc result.at_bytes
    if bound.is_chain: inc result.chains
    if is_typed and row.reference.isNone: continue
    inc result.full
    result.sums_library[0] += library.multiplies
    result.sums_library[1] += library.bytes
    result.sums_bound[0] += bound.multiplies
    result.sums_bound[1] += bound.bytes
    if row.reference.isSome:
      result.sums_reference[0] += row.reference.get.multiplies
      result.sums_reference[1] += row.reference.get.bytes


func countAtBound*(sheet: Sheet, ids: JsonNode): tuple[at_multiplies, bounded: int] =
  ## Count operations of algebra at multivector lower bound on multiplies, over those bounded.
  ##   Home quotes it for docket. `ids` is docket file whole.
  let tally = tally(rowsDocket(sheet, ids), false)
  (tally.at_multiplies, tally.bounded)


func htmlFacts(sheet: Sheet, rows: openArray[Row]): string =
  ## Render facts for both populations; typed toggle shows one.

  func shareFill(sheet: Sheet): int =
    ## Read share of library's modelled bytes that are zero fill, in percent.
    var total, zeroed: int
    for _, function in sheet.measurements_static{"functions"}.pairs:
      if not function{"module"}.getStr.isModuleLibrary: continue
      total += function{"movement", "bytes_moved"}.getInt
      zeroed += function{"movement", "bytes_zeroed"}.getInt
    if total == 0: 0 else: int(round(100.0 * float(zeroed) / float(total)))

  func bar(kind: string; amount, top: int; tip: string): string =
    ## Render one summed bar: width against greatest of its group, value, tip.
    let
      least = if amount > 0: SHARE_BAR_LEAST else: 0.0
      width = if top > 0: max(least, 100.0 * float(amount) / float(top)) else: 0.0
    "<div class=\"bar " & kind & "\" title=\"" & escapeHtml(tip) &
        "\"><div class=\"track\"><i style=\"width:" & width.fixed & "%\"></i></div>" &
        "<span class=\"v\">" & grouped(amount) & "</span></div>"

  let
    general = tally(rows, false)
    typed = tally(rows, true)
    ratios_general = rows.filterIt(it.is_general).mapIt(it.ratioTime).filterIt(it > 0).sorted
    ratios_typed = rows.filterIt(not it.is_general).mapIt(it.ratioTime).filterIt(it > 0).sorted
    fill = shareFill(sheet)
  result = "<dl class=\"facts\">"
  for (name_class, at_bound, bounded, message) in [
    ("typed-off", general.at_multiplies, general.bounded, Message.FactOperationsMultiplies),
    ("typed-off", general.at_bytes, general.bounded, Message.FactOperationsBytes),
    ("typed-only", typed.at_multiplies, typed.bounded, Message.FactMeasurandsMultiplies),
    ("typed-only", typed.at_bytes, typed.bounded, Message.FactMeasurandsBytes),
  ]:
    result.add "<div class=\"" & name_class & "\"><dt>" & grouped(at_bound) & "/" &
        grouped(bounded) & "</dt><dd>" & words(message) & "</dd></div>"
  result.add "<div><dt>" & textPercent(fill) & "</dt><dd>" & words(Message.FactFill) &
      "</dd></div>"
  for (ratios, name_class, is_dense) in [(ratios_general, "typed-off", true),
      (ratios_typed, "typed-only", false)]:
    if ratios.len == 0: continue
    let (median, compared) = textMedianOver(is_dense, ratios[ratios.len div 2], ratios[^1])
    result.add "<div class=\"" & name_class & "\"><dt>" & median & "</dt><dd>" & compared &
        "</dd></div>"
  result.add "</dl>"
  let sums = [(general, "typed-off"), (typed, "typed-only")]
  result.add "<div class=\"aggregate\"><div class=\"legend\"><span class=\"library\">" &
      words(Message.SumLibrary) & "</span><span class=\"bound\">" & words(Message.SideBound) &
      "</span><span class=\"reference typed-only\">" & words(Message.SideReference) &
      "</span></div>"
  for (label, index) in [(words(Message.SumMultiplies), 0), (words(Message.SumBytes), 1)]:
    for (tally, name_class) in sums:
      let top = max(
        [tally.sums_library[index], tally.sums_bound[index],
          tally.sums_reference[index]],
      )
      result.add "<div class=\"" & name_class & "\"><h4>" & label & "</h4><div class=\"bars\">" &
          bar("library", tally.sums_library[index], top, words(Message.SideLibrary)) &
          bar("bound", tally.sums_bound[index], top, words(Message.SideBound))
      if name_class == "typed-only":
        result.add bar(
          "reference", tally.sums_reference[index], top, words(Message.SideReference)
        )
      result.add "</div><p class=\"caption\">" &
          textSummed(tally.full, name_class == "typed-only") & "</p></div>"
  result.add "</div>"



#[ Rows ]#

func htmlRow(row: Row, axis: Axis, order: array[SORTS.len, int]): string =
  ## Render one row as details: one deviation bar per measure, then breakdown.
  ##   Classes name every filter row passes, and custom properties its rank under every sort.

  func deviationCount(row: Row, is_bytes: bool): Deviation =
    ## Read deviation of one count: ratio, or excess where lower bound is zero.
    ##   Tick sits at multivector lower bound where typed row is measured against reference.
    let
      library = metric(row.library, is_bytes)
      (target, is_reference) = target(row, is_bytes)
      bound = if is_reference: metric(row.bound, is_bytes) else: none(int)
    result.measure = if is_bytes: Measure.Bytes else: Measure.Multiplies
    if library.isNone:
      result.label = words(Message.NoneFigure)
      result.tip = words(Message.FunctionLacking)
      return
    if target.isNone:
      result.label = words(Message.NoneFigure)
      result.tip = textSpentAlone(is_bytes, library.get)
      return
    result.tip = textSpent(is_bytes, library.get, target.get, is_reference, bound)
    if bound.isSome and bound.get > 0 and target.get > 0: result.tick = bound.get / target.get
    if target.get == 0 and library.get > 0:
      result.is_over_zero = true
      result.label = textOverZero(library.get)
    else:
      result.ratio = row.ratioCount(is_bytes)
      result.label = textRatio(result.ratio)

  func deviationTime(row: Row): Deviation =
    ## Read deviation of time, with each run's ratio.
    ##   Ratio is median run ratio over reference on typed row, and over dense form on general.
    ##   Nanoseconds alone where nothing else is timed.
    result.measure = Measure.Time
    if row.ns_library <= 0:
      result.label = words(Message.Untimed)
      result.tip = words(Message.RunLacking)
      return
    let ratio = row.ratioTime
    if ratio == 0:
      result.label = textNanoseconds(row.ns_library)
      result.tip = textTimeSpent(row.ns_library, 0.0, row.is_general, [])
      return
    let ratios = row.ratiosRuns
    result.ratio = ratio
    result.label = textRatio(ratio)
    if ratios.len > 1: result.runs = ratios
    result.tip = textTimeSpent(row.ns_library, row.ns_against, row.is_general, result.runs)

  func htmlDeviation(deviation: Deviation, axis: Axis): string =
    ## Render one deviation bar on shared axis.
    ##   Bar runs from ×1, tick sits at multivector lower bound, and one tick marks each run.
    ##   Bare label where no ratio reads.
    let origin = axis.position(1.0)
    var marks: string
    if deviation.is_over_zero:
      marks.add "<i class=\"open\" style=\"left:" & origin.fixed & "%;width:" &
          (100.0 - origin).fixed & "%\"></i>"
    elif deviation.ratio > 0:
      let at = axis.position(deviation.ratio)
      marks.add "<i" & (if deviation.ratio < 1.0: " class=\"below\"" else: "") & " style=\"left:" &
          min(origin, at).fixed & "%;width:" & abs(at - origin).fixed & "%\"></i>"
    if deviation.tick > 0:
      marks.add "<b style=\"left:" & axis.position(deviation.tick).fixed & "%\"></b>"
    for run in deviation.runs:
      marks.add "<s style=\"left:" & axis.position(run).fixed & "%\"></s>"
    let is_bare = deviation.ratio == 0 and not deviation.is_over_zero
    "<div class=\"deviation " & $deviation.measure & (if is_bare: " bare" else: "") &
        "\" title=\"" & escapeHtml(deviation.tip) & "\"><span class=\"k\">" &
        words(LUT_MESSAGE_BY_MEASURE[deviation.measure]) & "</span><div class=\"axis\">" & marks &
        "</div><span class=\"v\">" &
        escapeHtml(deviation.label) & "</span></div>"

  func detail(row: Row): string =
    ## Render row's breakdown: expression, citation, shape, time, and counts by cause.
    ##   Dense form stands beside library on general row, as reference does on typed one.
    let shape =
      if row.bound.isNone: words(Message.ShapeLacking)
      elif row.bound.get.is_chain: textChain(row.bound.get.steps.join(" → "))
      else: toData(row.bound.get.shape)
    result = "<div class=\"detail\"><p>" & code(row.expression) & " · " &
        toData(escapeHtml(row.cite)) & " · " & escapeHtml(shape) & "</p>"
    if row.library.isSome:
      let library = row.library.get
      result.add "<p>" & textMovement(
        library.fills,
        library.count_intermediates,
        library.copies,
        library.checks,
        library.divides,
        library.is_inline,
      ) & "</p>"
    if row.ns_library > 0:
      result.add "<p>" & textTimeMedian(
        max(1, row.ns_runs_library.len),
        row.ns_library,
        row.ns_against,
        row.is_general,
      ) & "</p>"
    result.add "<div class=\"table\"><table><tr><th></th>"
    for column in [Message.MeasureMultiplies, Message.BytesRead, Message.BytesWritten,
        Message.BytesFill, Message.BytesIntermediates, Message.BytesCopies, Message.MeasureBytes]:
      result.add "<th>" & words(column) & "</th>"
    result.add "</tr>"
    for (message, side, name_class) in [(Message.SideLibrary, row.library, ""),
        (Message.SideReference, row.reference, " class=\"typed-only\""),
        (Message.SideDense, row.dense, "")]:
      if side.isNone: continue
      let figures = side.get
      result.add "<tr" & name_class & "><td>" & words(message) & "</td><td>" &
          grouped(figures.multiplies) &
          "</td><td>" & grouped(figures.read) & "</td><td>" & grouped(figures.written) &
          "</td><td>" & grouped(figures.zeroed) & "</td><td>" & grouped(figures.intermediates) &
          "</td><td>" & grouped(figures.copied) & "</td><td>" & grouped(figures.bytes) &
          "</td></tr>"
    if row.bound.isSome:
      let bound = row.bound.get
      result.add "<tr><td>" & words(Message.SideBound) & "</td><td>" & grouped(bound.multiplies) &
          "</td><td>" & grouped(bound.read) & "</td><td>" & grouped(bound.written) &
          "</td><td>0</td><td>0</td><td>0</td><td>" & grouped(bound.bytes) & "</td></tr>"
    result.add "</table></div></div>"

  var
    classes = @["row", "operation-" & row.operation] &
        row.operands.deduplicate.mapIt("operand-" & it)
    is_at_bound = true
  if not row.is_general: classes.add "typed"
  for (is_bytes, name_class) in [(false, "over-multiplies"), (true, "over-bytes")]:
    let
      library = metric(row.library, is_bytes)
      target = target(row, is_bytes)[0]
    if library.isNone or target.isNone: is_at_bound = false
    elif library.get > target.get:
      is_at_bound = false
      classes.add name_class
  if row.ratioTime > TOLERANCE: classes.add "over-time"
  if classes.anyIt(it.startsWith("over-")): classes.add "over"
  if is_at_bound: classes.add "at-bound"
  if row.bound.isSome and row.bound.get.is_chain: classes.add "chain"
  if row.library.isSome and row.library.get.checks > 0: classes.add "checks"
  if row.library.isSome and row.library.get.fills > 0: classes.add "fills"
  if row.share_nan > 0: classes.add "nan"
  var ranks: seq[string]
  for index, (key, _) in SORTS: ranks.add "--o-" & key & ":" & $order[index]
  let
    nan =
      if row.share_nan > 0: chip(textNan(int(round(100 * row.share_nan))), "fail") else: ""
    found = (@[row.measurand, row.id, row.symbol, row.operation.replace('_', ' '),
      row.expression] & row.operands.mapIt(it.replace('_', ' '))).filterIt(it.len > 0)
  "<details class=\"" & classes.join(" ") & "\" style=\"" & ranks.join(";") &
      "\" data-find=\"" & escapeHtml(found.join(" ").toLowerAscii) &
      "\"><summary><span class=\"op\">" &
      "<span class=\"n\">" & toData(escapeHtml(row.measurand)) & "</span><span class=\"sub\">" &
      toData(escapeHtml(row.id) & " · " & escapeHtml(row.symbol)) & "</span>" & nan & "</span>" &
      htmlDeviation(deviationCount(row, false), axis) &
      htmlDeviation(deviationCount(row, true), axis) & htmlDeviation(deviationTime(row), axis) &
      "</summary>" & detail(row) & "</details>"



#[ Page ]#

func htmlProposals(sheets: openArray[Sheet], overlays: openArray[Overlay]): string =
  ## Render how far each proposal moves operations to multivector bound, one bar per count.
  ##   One block per proposal, its link once, then one line per algebra it was evaluated on.
  ##   Bar spans operations bounded now: at bound both ways, then brought to it, then taken off
  ##     it. So change stands out of grey. Exact counts stand beside, as `37 → 39 of 39`.

  func parities(sheet: Sheet, overlay: JsonNode): array[2, Parity] =
    ## Count general operations at bound on multiplies, then on bytes.
    ##   Count each now, and with overlay's functions in place.
    let functions = sheet.measurements_static{"functions"}
    for _, measurand in sheet.measurements_static{"measurands"}.pairs:
      let
        key = measurand{"library"}.getStr
        bound = measurand{"bound"}
      if measurand{"reference"}.getStr.len > 0 or bound.isNil or key.len == 0 or
          not functions.hasKey(key): continue
      let
        changed = overlay{key}
        after = if changed.isNil: nil else: changed{"after"}
        is_dropped = not changed.isNil and (after.isNil or after.kind != JObject)
        limits = [bound{"multiplies"}.getInt, bound{"bytes_moved"}.getInt]
        spent_now = [functions[key]{"total", "multiplies"}.getInt,
          functions[key]{"movement", "bytes_moved"}.getInt]
        spent_proposal =
          if changed.isNil or is_dropped: spent_now
          else: [after{"multiplies"}.getInt, after{"bytes_moved"}.getInt]
      for index in 0..<limits.len:
        let
          is_at_bound_now = spent_now[index] <= limits[index]
          is_at_bound_proposal = not is_dropped and spent_proposal[index] <= limits[index]
        inc result[index].bounded
        if not is_dropped: inc result[index].bounded_proposal
        if is_at_bound_now and is_at_bound_proposal: inc result[index].kept
        elif is_at_bound_proposal: inc result[index].gained
        elif is_at_bound_now: inc result[index].lost

  func htmlCount(parity: Parity; is_bytes: bool; title_algebra: string): string =
    ## Render one count as bar over operations bounded now, segment per fate, counts beside.
    ##   Label names both totals where proposal drops operation, else one.
    let
      (now, proposal) = (parity.kept + parity.lost, parity.kept + parity.gained)
      label = textParity(now, parity.bounded, proposal, parity.bounded_proposal)
      tip = textParityWhole(
        title_algebra,
        is_bytes,
        now,
        parity.bounded,
        proposal,
        parity.bounded_proposal,
        parity.gained,
        parity.lost,
      )
      name = words(if is_bytes: Message.MeasureBytes else: Message.MeasureMultiplies)
    var
      marks: string
      at = 0.0
    for (name_class, count) in [("kept", parity.kept), ("gained", parity.gained),
        ("lost", parity.lost)]:
      if count == 0: continue
      let width = 100.0 * float(count) / float(parity.bounded)
      marks.add "<i class=\"" & name_class & "\" style=\"left:" & at.fixed & "%;width:" &
          width.fixed & "%\"></i>"
      at += width
    "<div class=\"count\" title=\"" & escapeHtml(tip) & "\"><span class=\"k\">" & name &
        "</span><div class=\"track\">" & marks & "</div><span class=\"v\">" & label &
        "</span></div>"

  if overlays.len == 0: return ""
  result = "<section class=\"block\"><h2>" & words(Message.ParityTitle) &
      "</h2><p class=\"note\">" & words(Message.ParityNote) &
      "</p><div class=\"legend\"><span class=\"kept\">" & words(Message.ParityKept) &
      "</span><span class=\"gained\">" & words(Message.ParityGained) &
      "</span><span class=\"lost\">" & words(Message.ParityLost) &
      "</span></div><div class=\"parities\"><div class=\"parity parity-head\" " &
      "aria-hidden=\"true\"><span>" & words(Message.ColumnProposal) &
      "</span><div class=\"line\"><span>" & words(Message.ParityAlgebra) & "</span><span>" &
      words(Message.ParityMultiplies) & "</span><span>" & words(Message.ParityBytes) &
      "</span></div></div>"
  for overlay in overlays:
    var lines: string
    for sheet in sheets:
      if sheet.name notin overlay.functions: continue
      let parities = parities(sheet, overlay.functions[sheet.name])
      lines.add "<div class=\"line\"><span>" & sheet.title & "</span>" &
          htmlCount(parities[0], false, sheet.title) &
          htmlCount(parities[1], true, sheet.title) & "</div>"
    if lines.len == 0: continue
    let title =
      if overlay.url.len > 0:
        "<a href=\"" & escapeHtml(overlay.url) & "\">" & toData(escapeHtml(overlay.title)) & "</a>"
      else: toData(escapeHtml(overlay.title))
    result.add "<div class=\"parity\"><p>" & title & "</p><div class=\"lines\">" & lines &
        "</div></div>"
  result.add "</div></section>"


const  # Spell fixed markup of docket page: legend, method and style.
  LEGEND = "<div class=\"legend\"><span class=\"mark-bar\">" & words(Message.LegendBar) &
      "</span><span class=\"mark-origin typed-off\">" & words(Message.LegendOriginGeneral) &
      "</span><span class=\"mark-origin typed-only\">" & words(Message.LegendOriginTyped) &
      "</span><span class=\"mark-tick typed-only\">" & words(Message.SideBound) &
      "</span><span class=\"mark-runs\">" & words(Message.LegendRuns) & "</span></div>"
    ## Draw legend of deviation bars, same for every algebra.
  METHOD = "<section class=\"block\"><details><summary>" & words(Message.MethodTitle) &
      "</summary><pre class=\"formula\">" & words(Message.Method) & "</pre><p class=\"note\">" &
      textMethodNote("<code>nim r tools/build.nim show ∧</code>") & "</p></details></section>"
    ## Explain method, same for every algebra.
  STYLE = """
.overview { display: grid; grid-template-columns: minmax(0, 1fr) minmax(0, 1.4fr);
  gap: 20px 32px; padding-block: 18px; align-items: start; }
.parities { display: grid; grid-template-columns: minmax(0, 1fr); }
.parity { display: grid; grid-template-columns: minmax(0, 15rem) minmax(0, 1fr); gap: 4px 22px;
  padding: 10px 6px; border-bottom: 1px solid var(--rule); align-items: start; }
.parity-head { color: var(--muted); font-size: 0.74rem; text-transform: uppercase;
  letter-spacing: 0.06em; padding-block: 6px; }
.parity .lines { display: grid; gap: 6px; grid-template-columns: minmax(0, 1fr); }
.parity .line { display: grid; grid-template-columns: 7rem minmax(0, 1fr) minmax(0, 1fr);
  gap: 4px 22px; align-items: center; }
.parity .count { display: grid; grid-template-columns: minmax(0, 1fr) 8rem; gap: 8px;
  align-items: center; }
.parity .count .k { display: none; }
.parity .count .v { font-family: var(--mono); font-size: 0.78rem; color: var(--ink-2);
  font-variant-numeric: tabular-nums; }
.parity .track { height: 8px; }
.parity .track i { border-radius: 0; }
.parity .track i:last-child { border-radius: 0 4px 4px 0; }
.parity .track i + i { border-left: 2px solid var(--bg); }
.parity .kept, .legend .kept::before { background: var(--muted); }
.parity .gained, .legend .gained::before { background: var(--bound); }
.parity .lost, .legend .lost::before { background: var(--library); }
@media (max-width: 860px) {
  .overview, .parity, .parity .line { grid-template-columns: minmax(0, 1fr); }
  .parity-head { display: none; }
  .parity .count { grid-template-columns: 6.4rem minmax(0, 1fr) 8rem; }
  .parity .count .k { display: block; color: var(--muted); font-size: 0.8rem; }
}
"""
    ## Hold rules docket alone draws with, carried in its body.
    ##   Parity bars grey what proposal leaves, so blue gain and orange loss stand out.
    ##     Blue and orange measured 24.7 apart to colour-blind eye, green and red 3.8. Unit is ΔE
    ##     in OKLab ×100, from palette validator of `dataviz` skill, light theme, 2026-10-19.
    ##   Trap: class shell styles for other page reshapes docket, as `.summary div` for proposal
    ##     card outranks `.bar`. `Internal: Pages` trips on it.


func bodyDocket*(
  sheets: openArray[Sheet]; ids: JsonNode; overlays: openArray[Overlay]; pin, script: string
): string =
  ## Render docket body: header, one tab per algebra, controls, proposals against bound, method.
  ##   `script` is search box's JavaScript, compiled from `find.nim`; empty leaves page without.

  func sortKeys(row: Row): array[SORTS.len, float] =
    ## Read row's key under every sort, in order of `SORTS`.
    ##   Below zero where row has none, so such row sorts last.

    func above(value, base: Option[int]): float =
      ## Read how far value stands above base, as ratio of both plus one.
      ##   Below zero where either is absent.
      if value.isNone or base.isNone: -1.0 else: float(value.get + 1) / float(base.get + 1)

    let runs = row.ratiosRuns
    [above(metric(row.library, true), target(row, true)[0]),
      above(metric(row.library, false), target(row, false)[0]),
      (if row.ratioTime > 0: row.ratioTime else: -1.0),
      (if runs.len > 1: max(runs) / min(runs) else: -1.0),
      (if row.library.isSome: float(row.library.get.divides) else: -1.0),
      (if row.library.isSome: float(row.library.get.checks) else: -1.0)]

  func ranks(rows: openArray[Row], keys: openArray[float]): Table[string, int] =
    ## Rank rows by key, largest first; ties, and rows keyed below zero, in docket order.
    var keyed: seq[(float, string)]
    for index, row in rows: keyed.add (keys[index], row.id)
    keyed.sort(proc (left, right: (float, string)): int =
      if left[0] == right[0]: cmp(left[1], right[1]) else: cmp(right[0], left[0]))
    for rank, (_, id) in keyed: result[id] = rank

  func fitAxis(every: openArray[seq[Row]]): Axis =
    ## Fit axis to every ratio on page: ×1 inside, whole powers of two, ×1/8 to ×1024 at most.
    ##   Past those, one far ratio would press every other bar into few pixels (intended).
    var low, high = 0.0
    for rows in every:
      for row in rows:
        for ratio in @[row.ratioCount(false), row.ratioCount(true), row.ratioTime] &
            row.ratiosRuns:
          if ratio <= 0: continue
          low = min(low, log2(ratio))
          high = max(high, log2(ratio))
    Axis(exponent_low: clamp(int(floor(low)), -3, -1), exponent_high: clamp(int(ceil(high)), 1, 10))

  func renderControls(sheets: openArray[Sheet], every: openArray[seq[Row]]): (string, string) =
    ## Render legend and four dropdowns, with `:has()` rules that read them.
    ##   Dropdowns are sort, show, operation and operand.
    ##   Option of last two carries class of each algebra it matches, so rule hides it on others.
    ##   Operation no general row applies shows beside typed ones alone.
    ##   Operand filter holds only while typed measurands show, since its dropdown hides else.

    func option(value, label: string; classes: seq[string]; is_selected = false): string =
      ## Render one option, with its classes and whether it is chosen at rest.
      "<option value=\"" & value & "\"" &
          (if classes.len > 0: " class=\"" & classes.join(" ") & "\"" else: "") &
          (if is_selected: " selected" else: "") & ">" & escapeHtml(label) & "</option>"

    var
      operations: Table[string, tuple[symbol: string, algebras: seq[string], is_general: bool]]
      kinds: Table[string, seq[string]]
    for index, sheet in sheets:
      for row in every[index]:
        let key = row.operation
        if key notin operations: operations[key] = ("", newSeq[string](), false)
        if operations[key].symbol.len == 0: operations[key].symbol = row.symbol
        if row.is_general: operations[key].is_general = true
        if sheet.name notin operations[key].algebras: operations[key].algebras.add sheet.name
        for kind in row.operands:
          if sheet.name notin kinds.mgetOrPut(kind, @[]): kinds[kind].add sheet.name
    let names_operation = operations.keys.toSeq.sorted
    var html = "<div class=\"controls\">" & LEGEND & "<label class=\"control\">" &
        words(Message.ControlFind) & " <input type=\"search\" id=\"find\" placeholder=\"" &
        toData("wedge, ∧, G060") &
        "\" autocomplete=\"off\"></label><label class=\"control\">" &
        words(Message.ControlSort) & " <select id=\"sort\">"
    for index, (key, message) in SORTS: html.add option(key, words(message), @[], index == 0)
    html.add option("docket", words(Message.SortDocket), @[]) & "</select></label><label " &
        "class=\"control\">" & words(Message.ControlShow) & " <select id=\"show\">" &
        option("all", words(Message.ShowAll), @[], true)
    for (name_class, label, is_typed_only) in SHOWS:
      html.add option(name_class, label, if is_typed_only: @["typed-only"] else: @[])
    html.add "</select></label><label class=\"control\">" & words(Message.ControlOperation) &
        " <select id=\"operation\">" & option("all", words(Message.OperationEvery), @[], true)
    for name in names_operation:
      let entry = operations[name]
      html.add option(name, toData(strip(name & " " & entry.symbol)),
        entry.algebras.mapIt("in-" & it) &
        (if entry.is_general: @[] else: @["typed-only"]))
    html.add "</select></label><label class=\"control typed-only\">" &
        words(Message.ControlOperand) & " <select id=\"operand\">" &
        option("all", words(Message.OperandAny), @[], true)
    for kind in KINDS:
      if kind notin kinds: continue
      html.add option(kind, toData(kind.replace('_', ' ')), kinds[kind].mapIt("in-" & it))
    html.add "</select></label></div>"
    var rules: string
    for (key, _) in SORTS:
      rules.add ".controls:has(#sort option[value=\"" & key & "\"]:checked)~.algebra " &
          "details.row { order: var(--o-" & key & "); }\n"
    for (name_class, _, _) in SHOWS:
      rules.add ".controls:has(#show option[value=\"" & name_class & "\"]:checked)~.algebra " &
          "details.row:not(." & name_class & ") { display: none; }\n"
    for name in names_operation:
      rules.add ".controls:has(#operation option[value=\"" & name & "\"]:checked)~.algebra " &
          "details.row:not(.operation-" & name & ") { display: none; }\n"
    for kind in KINDS:
      if kind notin kinds: continue
      rules.add "header:has(#typed:checked)~.controls:has(#operand option[value=\"" & kind &
          "\"]:checked)~.algebra details.row:not(.operand-" & kind & ") { display: none; }\n"
    for sheet in sheets:
      rules.add ".tabs:has(#algebra-" & sheet.name & ":checked)~.controls " &
          ":is(#operation, #operand) option:not(.in-" & sheet.name &
          ", [value=\"all\"]) { display: none; }\n"
    (html, rules)

  func htmlHead(axis: Axis): string =
    ## Render column heads: each measure named over labels of shared axis at powers of two.

    func scale(axis: Axis, name_class: string): string =
      ## Render labels of axis, every octave or every other where octaves are many.
      ##   Label off every fourth octave is minor, which narrow screen hides.
      let step = if axis.exponent_high - axis.exponent_low > 6: 2 else: 1
      result = "<span class=\"scale" & name_class & "\">"
      for exponent in axis.exponent_low..axis.exponent_high:
        if exponent mod step != 0: continue
        let label =
          case exponent
          of -1: "×½"
          of -2: "×¼"
          else: (if exponent < 0: "×1/" & $(1 shl -exponent) else: "×" & $(1 shl exponent))
        result.add "<i" & (if exponent mod 4 != 0: " class=\"minor\"" else: "") & " style=\"left:" &
            axis.position(pow(2.0, float(exponent))).fixed & "%\">" & label & "</i>"
      result.add "</span>"

    result = "<div class=\"head\" aria-hidden=\"true\"><span>" & words(Message.ColumnOperation) &
        "</span>"
    for column in [Message.ColumnMultiplies, Message.ColumnBytesMoved, Message.ColumnTime]:
      result.add "<span class=\"deviation-head\" data-words=\"" & words(Message.Scale) &
          "\"><span class=\"name\">" & words(column) & "</span>" & scale(axis, "") & "</span>"
    result.add "</div>"

  var every: seq[seq[Row]]
  for sheet in sheets: every.add rowsDocket(sheet, ids)
  let
    axis = fitAxis(every)
    taken = sheets[0].measurements_runtime{"taken"}
    count_runs = taken{"runs"}.getInt(1)

  # Name each date runs were taken on; algebras follow their date where dates differ.
  var dates: seq[(string, seq[string])]
  for sheet in sheets:
    let date = sheet.measurements_runtime{"taken", "date"}.getStr
    var index = 0
    while index < dates.len and dates[index][0] != date: inc index
    if index == dates.len: dates.add (date, @[])
    dates[index][1].add sheet.title
  let text_dates = dates.mapIt(if dates.len > 1: textDateFor(it[0], it[1]) else: it[0]).join(", ")

  result = "<div class=\"page\" style=\"--origin:" & axis.position(1.0).fixed & "%;--octaves:" &
      $(axis.exponent_high - axis.exponent_low) & "\"><header><h1>" &
      words(Message.ViewPerformance) & "</h1><p class=\"meta\">" & htmlPin(pin) & " · " &
      textTimed(
        escapeHtml(text_dates),
        pinMeasured(taken),
        escapeHtml(taken{"machine"}.getStr),
        count_runs,
        taken{"clock"}.getFloat,
      ) & " · " & words(Message.CountsExact) & "</p><label class=\"toggle\"><input " &
      "type=\"checkbox\" id=\"typed\"> " & words(Message.TypedShow) & "</label></header><nav " &
      "class=\"tabs\" aria-label=\"" & words(Message.AlgebrasNamed) & "\">"
  for index, sheet in sheets:
    result.add "<label><input type=\"radio\" name=\"algebra\" id=\"algebra-" & sheet.name & "\"" &
        (if index == 0: " checked" else: "") & "> " & sheet.title & "</label>"
  result.add "</nav>"
  let (controls, rules_controls) = renderControls(sheets, every)
  var rules = "<style>"
  for sheet in sheets:
    rules.add ".tabs:has(#algebra-" & sheet.name & ":checked)~.algebra:not(.algebra-" & sheet.name &
        ") { display: none; }\n"
  result.add rules & rules_controls & STYLE & "</style>"
  for index, sheet in sheets:
    result.add "<section class=\"algebra algebra-" & sheet.name & "\"><div class=\"overview\">" &
        htmlFacts(sheet, every[index]) & "</div></section>"
  result.add controls & htmlHead(axis)
  for index, sheet in sheets:
    let
      rows = every[index]
      keys = rows.mapIt(sortKeys(it))
    var order: array[SORTS.len, Table[string, int]]
    for index_sort in 0..<SORTS.len: order[index_sort] = ranks(rows, keys.mapIt(it[index_sort]))
    result.add "<section class=\"algebra algebra-" & sheet.name & "\"><div class=\"rows\" " &
        "data-words=\"" & words(Message.RowsShown) & "\">"
    for row in rows:
      var ranks_row: array[SORTS.len, int]
      for index_sort in 0..<SORTS.len: ranks_row[index_sort] = order[index_sort][row.id]
      result.add htmlRow(row, axis, ranks_row)
    result.add "</div></section>"
  result.add htmlProposals(sheets, overlays) & METHOD & "</div>"
  if script.len > 0: result.add "<script>" & script & "</script>"
