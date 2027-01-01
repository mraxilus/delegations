## Generate gap list from committed baselines: one gap per measurand per algebra, causes first.
##   Gap is decided against reference where one exists, and against zero where target is
##   absolute. Absolute targets are zero fills, intermediates, checks, allocations and NaN share.
##   Time opens beyond `TOLERANCE`, since medians on shared machine wander. Identifiers come
##   from docket, which allots next number to any new key and reuses none. So `G017` names same
##   gap in every regeneration and every conversation about it.
##   Cause gaps are data. Each carries rule deciding it from documents and sentence saying
##   what closes it. So list closes by measurement and never by edit.
##
##   Cost: renders markdown with every line under `WIDTH` runes. It wraps prose and refuses
##     table gap that does not fit, since product is committed and form-checked.
##   Cost: measurand naming no library function (composed sandwich) has no counts. Its gap rests
##     on timing and reads `unmeasured` until bench is recorded.

{.experimental: "strictFuncs".}

import std/[algorithm, json, options, sequtils, strutils, tables, unicode]

import ./report


const  # Bound time over reference and width of list, and name kind of docket.
  TOLERANCE* = 1.25
    ## Bound factor library median may exceed reference median by before gap opens on time.
  WIDTH* = 100  ## Bound runes per line rendered list stays within, since form check reads it.
  KIND_DOCKET = "docket"  ## Name kind of docket file.


type  # Define gap with its values and verdict, and docket, causes and decisions over gaps.
  Status* {.pure.} = enum  ## Define verdict of one gap or cause.
    Over, Met, Unmeasured
  Values* = object
    ## Define one implementation's values of one gap; each absent where it or instrument is absent.
    multiplies*, divides*, bytes*, fills_zero*, intermediates*, checks*, allocations*: Option[int]
      ## Hold static measurements: counts read from emitted C; bytes moved are modelled.
    ns*, share_nan*: Option[float]  ## Hold runtime measurements, absent where none is recorded.
  Gap* = object  ## Define one measurand of one algebra with both implementations' values.
    key*: string  ## Spell docket key, as `<algebra>/<measurand id>`.
    id*: string  ## Name gap by docket identifier, e.g. `G017`.
    algebra*, measurand*: string  ## Name algebra, and measurand by id.
    library*, reference*: Values  ## Hold values of both implementations.
    bound*: Values
      ## Hold multivector lower bound, derived from algebra and never measured.
      ##   Absent where no rule is derived for measurand's shape.
    metrics_over*: seq[string]  ## List metrics library exceeds target on.
    status*: Status  ## Give verdict.
  Algebra* = object  ## Define one algebra's documents as read from `baseline/`.
    name*: string  ## Name algebra, e.g. `rga4d`.
    measurements_static*: JsonNode  ## Hold static measurements document.
    measurements_runtime*: JsonNode
      ## Hold runtime measurements document; nil where none is recorded.
  Docket* = object  ## Define identifier docket: next number and every key allotted so far.
    next*: int  ## Hold next number to allot.
    ids*: Table[string, string]  ## Map each gap key to its identifier.
  Rule* {.pure.} = enum  ## Define how cause is decided from documents.
    Terms, Time, FillsZero, Intermediates, Checks, Inline, Nan, Compound, Missing, Cayley
  Cause* = object  ## Define one design-level gap.
    id*: string  ## Name cause by stable identifier, `D01` onward, never renumbered.
    title*: string  ## Say what gap is, in one sentence.
    rule*: Rule  ## Name rule by which documents decide it.
    closes_when*: string  ## State condition closing it, in words.
  Decision* = object  ## Define cause with its verdict and evidence.
    cause*: Cause
    status*: Status
    evidence*: string


const CAUSES* = [
  Cause(
    id: "D01",
    rule: Rule.Terms,
    title: "Dense products spend every Cayley-table term where typed forms spend few.",
    closes_when: "no typed gap spends more multiplies than its reference.",
  ),
  Cause(
    id: "D02",
    rule: Rule.Time,
    title: "Library calls run slower than typed forms beyond the band.",
    closes_when: "no gap's library median exceeds " & $TOLERANCE & " times its reference's.",
  ),
  Cause(
    id: "D03",
    rule: Rule.FillsZero,
    title: "Operators zero-fill their full-width result before they write it.",
    closes_when: "no library function fills more than 8 bytes by `nimZeroMem`.",
  ),
  Cause(
    id: "D04",
    rule: Rule.Intermediates,
    title: "Operator chains build full-width intermediates.",
    closes_when: "no library function declares a local multivector.",
  ),
  Cause(
    id: "D05",
    rule: Rule.Checks,
    title: "Error-flag checks survive into release builds.",
    closes_when: "no library function branches on `nimErr_`. The pinned compiler with " &
        "`--panics:on` already emits none in either implementation. A user of the library must " &
        "know to pass it.",
  ),
  Cause(
    id: "D06",
    rule: Rule.Inline,
    title: "Sign and permutation operators cross the module boundary as calls.",
    closes_when: "every library operator that a measurand times and that spends no multiply, " &
        "add or subtract is inline.",
  ),
  Cause(
    id: "D07",
    rule: Rule.Nan,
    title: "The radius norm returns NaN where 𝐦 ∘ 𝐦 is negative.",
    closes_when: "every bench measurement's NaN share is zero.",
  ),
  Cause(
    id: "D08",
    rule: Rule.Compound,
    title: "A transform by motor spells three products, because it has no operator of its own.",
    closes_when: "every catalogued measurand spells one library function.",
  ),
  Cause(
    id: "D09",
    rule: Rule.Missing,
    title: "The library refuses norms that the reference carries.",
    closes_when: "the catalogue's missing list is empty.",
  ),
  Cause(
    id: "D10",
    rule: Rule.Cayley,
    title: "The library builds compile-time Cayley tables and drops some, by the audit's reading.",
    closes_when: "the project measures tables built against tables used. Nothing here " &
        "reads compile time.",
  ),
]
  ## Cause gaps in identifier order; gaps below them are data, these are their causes.



#[ Gaps ]#

func at(node: JsonNode, key: string): JsonNode =
  ## Read child by key; nil where node is nil or key absent.
  if node.isNil: nil else: node{key}


func valuesImplementation(
  functions, measurement: JsonNode; key: string; is_allocation_measured: bool
): Values =
  ## Read one implementation's values: counts of function keyed, runtime measurement's timing.
  if key.len > 0 and not functions.isNil and functions.hasKey(key):
    let function = functions[key]
    result.multiplies = some(function{"total", "multiplies"}.getInt)
    result.divides = some(function{"total", "divides"}.getInt)
    result.bytes = some(function{"movement", "bytes_moved"}.getInt)
    result.fills_zero = some(function{"total", "fills_zero"}.getInt)
    result.intermediates = some(function{"total", "intermediates"}.getInt)
    result.checks = some(function{"total", "checks"}.getInt)
  if not measurement.isNil and measurement.kind == JObject:
    result.ns = some(measurement{"ns_median"}.getFloat)
    result.share_nan = some(measurement{"share_nan"}.getFloat)
    if is_allocation_measured: result.allocations = some(measurement{"allocations"}.getInt)


func decide*(gap: var Gap) =
  ## Decide gap: relative metrics open above reference, absolute ones above zero.
  gap.metrics_over = @[]

  template relative(name: string, field: untyped) =
    ## Mark metric over where library exceeds reference, both measured.
    if gap.library.field.isSome and gap.reference.field.isSome and
        gap.library.field.get > gap.reference.field.get:
      gap.metrics_over.add name

  template absolute(name: string, field: untyped) =
    ## Mark metric over where library exceeds reference, absent reference read as zero.
    if gap.library.field.isSome and gap.library.field.get > gap.reference.field.get(0):
      gap.metrics_over.add name

  relative("multiplies", multiplies)
  relative("divides", divides)
  relative("bytes", bytes)
  absolute("fills_zero", fills_zero)
  absolute("intermediates", intermediates)
  absolute("checks", checks)
  absolute("allocations", allocations)
  if gap.library.share_nan.get(0.0) > 0.0: gap.metrics_over.add "nan"
  if gap.library.ns.isSome and gap.reference.ns.isSome and
      gap.library.ns.get > TOLERANCE * gap.reference.ns.get:
    gap.metrics_over.add "time"
  gap.status =
    if gap.metrics_over.len > 0: Status.Over
    elif gap.library.multiplies.isNone and gap.library.ns.isNone: Status.Unmeasured
    else: Status.Met


func valuesBound(node: JsonNode): Values =
  ## Read multivector lower bound of one measurand; fields absent where document has none.
  ##   Bound spends no fill, no intermediate, no error check and no allocation by
  ##   construction. So those stand at zero rather than absent.
  if node.isNil or node.kind != JObject: return
  result.multiplies = some(node{"multiplies"}.getInt)
  result.divides = some(node{"divides"}.getInt)
  result.bytes = some(node{"bytes_moved"}.getInt)
  result.fills_zero = some(0)
  result.intermediates = some(0)
  result.checks = some(0)
  result.allocations = some(0)


func gapsAlgebra*(algebra: Algebra): seq[Gap] =
  ## Read one gap per catalogued measurand of algebra, decided.
  let measurands = algebra.measurements_static.at("measurands")
  if measurands.isNil: return
  let
    functions = algebra.measurements_static.at("functions")
    measured = algebra.measurements_runtime.at("taken").at("is_allocation_measured").getBool
  for id, measurand in measurands.pairs:
    var gap = Gap(key: algebra.name & "/" & id, algebra: algebra.name, measurand: id)
    let measurement = algebra.measurements_runtime.at("measurands").at(id)
    gap.library = valuesImplementation(
      functions,
      measurement.at("library"),
      measurand{"library"}.getStr,
      measured,
    )
    gap.reference = valuesImplementation(
      functions,
      measurement.at("reference"),
      measurand{"reference"}.getStr,
      measured,
    )
    gap.bound = valuesBound(measurand.at("bound"))
    gap.decide
    result.add gap



#[ Docket ]#

func toDocket*(node: JsonNode): Docket =
  ## Read docket from its document; empty docket where document is nil.
  result.next = 1
  if node.isNil: return
  result.next = max(1, node{"next"}.getInt(1))
  let ids = node{"ids"}
  if ids.isNil: return
  for key, id in ids.pairs: result.ids[key] = id.getStr


func toJson*(l: Docket): JsonNode =
  ## Write docket as document, keys sorted so file moves only where ids do.
  var ids = newJObject()
  for key in l.ids.keys.toSeq.sorted: ids[key] = %l.ids[key]
  %*{"schema": SCHEMA, "kind": KIND_DOCKET, "next": l.next, "ids": ids}


func assign*(gaps: var seq[Gap], docket: var Docket) =
  ## Give every gap its identifier, allotting next number to keys docket lacks.
  for gap in gaps.mitems:
    if gap.key notin docket.ids:
      docket.ids[gap.key] = "G" & align($docket.next, 3, '0')
      inc docket.next
    gap.id = docket.ids[gap.key]



#[ Cause ]#

func isLibrary(f: JsonNode): bool =
  ## Decide whether inspected function is library's, rather than reference's or dense form.
  f{"module"}.getStr.isModuleLibrary


func isOperator(f: JsonNode): bool =
  ## Decide whether function is spelled as operator rather than named helper.
  let symbol = f{"symbol"}.getStr
  symbol.len > 0 and symbol[0] notin IdentStartChars


func isLight(f: JsonNode): bool =
  ## Decide whether function spends no arithmetic term, i.e. signs and permutations only.
  f{"total", "multiplies"}.getInt == 0 and f{"total", "adds"}.getInt == 0 and
      f{"total", "subtractions"}.getInt == 0


func named(names: openArray[string], most = 6): string =
  ## Join names, first few spelled and rest counted, so evidence stays one sentence.
  if names.len <= most: return names.join(", ")
  names[0..<most].join(", ") & ", and " & $(names.len - most) & " more"


func keysTimed(document: JsonNode): seq[string] =
  ## Collect library function each measurand names, i.e. function its timed loop calls.
  let measurands = document.at("measurands")
  if measurands.isNil: return
  for _, measurand in measurands.pairs:
    let key = measurand{"library"}.getStr
    if key.len > 0 and key notin result: result.add key


func countFunctions(
  algebras: openArray[Algebra], metric: string, is_inline_rule: bool
): (int, int, string, int) =
  ## Count library functions exceeding zero on metric, or timed light operators not inline.
  ##   Return count, total, worst key and its value.
  ##   Inline rule weighs operators that measurand times alone.
  ##     It does so since printer such as `$(Basis)` spends no arithmetic yet costs no timed
  ##         loop call.
  ##   Cost: light operator that timed function reaches only through its own call goes uncounted.
  ##     Static document names top function of each measurand, and no callee.
  var value_worst = -1
  for algebra in algebras:
    let functions = algebra.measurements_static.at("functions")
    if functions.isNil: continue
    let timed = if is_inline_rule: algebra.measurements_static.keysTimed else: @[]
    for key, function in functions.pairs:
      if not function.isLibrary: continue
      if is_inline_rule and (not function.isOperator or key notin timed): continue
      inc result[1]
      let value =
        if is_inline_rule: (if function.isLight and not function{"inline"}.getBool: 1 else: 0)
        else: function{"total", metric}.getInt
      if value <= 0: continue
      inc result[0]
      if value > value_worst:
        value_worst = value
        result[2] = algebra.name & " `" & key & "`"
        result[3] = value


func gapsOver(gaps: openArray[Gap], metric: string): seq[Gap] =
  ## Select gaps open on metric.
  for gap in gaps:
    if metric in gap.metrics_over: result.add gap


func ratio(l, r: float): float =
  ## Read ratio guarding zero.
  if r == 0.0: (if l == 0.0: 1.0 else: 1.0e9) else: l / r


func decideCause*(cause: Cause, algebras: openArray[Algebra], gaps: openArray[Gap]): Decision =
  ## Decide cause by its rule over documents and gaps, with evidence in one sentence.
  result.cause = cause
  case cause.rule
  of Rule.Terms:
    let open = gaps.gapsOver("multiplies")
    var
      worst: Gap
      excess_worst = 0
    for gap in open:
      let excess = gap.library.multiplies.get - gap.reference.multiplies.get
      if excess > excess_worst:
        excess_worst = excess
        worst = gap
    result.status = if open.len > 0: Status.Over else: Status.Met
    result.evidence =
      if open.len == 0: "no typed gap spends more than its reference."
      else:
        $open.len & " gaps. The widest is " & worst.key & ", which spends " &
            $worst.library.multiplies.get & " multiplies against " &
            $worst.reference.multiplies.get & "."
  of Rule.Time:
    var is_any_measured = false
    for a in algebras:
      if not a.measurements_runtime.isNil: is_any_measured = true
    if not is_any_measured:
      result.status = Status.Unmeasured
      result.evidence = "no bench recorded."
      return
    let open = gaps.gapsOver("time")
    var
      worst: Gap
      ratio_worst = 0.0
    for gap in open:
      let ratio_gap = ratio(gap.library.ns.get, gap.reference.ns.get)
      if ratio_gap > ratio_worst:
        ratio_worst = ratio_gap
        worst = gap
    result.status = if open.len > 0: Status.Over else: Status.Met
    result.evidence =
      if open.len == 0: "no gap's library median exceeds band."
      else:
        $open.len & " gaps. The worst is " & worst.key & ", at " &
            formatFloat(worst.library.ns.get, ffDecimal, 1) & " ns against " &
            formatFloat(worst.reference.ns.get, ffDecimal, 1) & " ns."
  of Rule.FillsZero, Rule.Intermediates, Rule.Checks, Rule.Inline:
    let
      metric =
        case cause.rule
        of Rule.FillsZero: "fills_zero"
        of Rule.Intermediates: "intermediates"
        of Rule.Checks: "checks"
        else: "inline"
      (count, total, worst, value) = countFunctions(algebras, metric, cause.rule == Rule.Inline)
    result.status = if count > 0: Status.Over else: Status.Met
    result.evidence =
      if count == 0 and cause.rule == Rule.Inline:
        "no library operator of " & $total & " that a measurand times."
      elif count == 0: "no library function of " & $total & "."
      elif cause.rule == Rule.Inline:
        $count & " of " & $total & " library operators that a measurand times, for example " &
            worst & "."
      else:
        $count & " of " & $total & " library functions. The most is " & worst & " with " &
            $value & "."
  of Rule.Nan:
    var
      is_any_measured = false
      names: seq[string]
    for gap in gaps:
      if gap.library.share_nan.isSome: is_any_measured = true
      if gap.library.share_nan.get(0.0) > 0.0: names.add gap.key
    result.status =
      if not is_any_measured: Status.Unmeasured
      elif names.len > 0: Status.Over
      else: Status.Met
    result.evidence =
      if not is_any_measured: "no bench recorded."
      elif names.len == 0: "every measurement finite."
      else: named(names) & "."
  of Rule.Compound:
    var names: seq[string]
    for a in algebras:
      let measurands = a.measurements_static.at("measurands")
      if measurands.isNil: continue
      for id, p in measurands.pairs:
        if p{"library"}.getStr.len == 0: names.add a.name & "/" & id
    result.status = if names.len > 0: Status.Over else: Status.Met
    result.evidence =
      if names.len == 0: "every measurand names one function." else: named(names) & "."
  of Rule.Missing:
    var names: seq[string]
    for a in algebras:
      let missing = a.measurements_static.at("missing")
      if missing.isNil: continue
      for id, p in missing.pairs: names.add a.name & "/" & id & " `" & p{"symbol"}.getStr & "`"
    result.status = if names.len > 0: Status.Over else: Status.Met
    result.evidence = if names.len == 0: "nothing missing." else: named(names) & "."
  of Rule.Cayley:
    result.status = Status.Unmeasured
    result.evidence = "no emitted C reaches it. The audit read `cayleys.nim`."



#[ Rendering ]#

func wrap*(text: string, width = WIDTH, indent = ""): seq[string] =
  ## Break text at spaces into lines of at most width runes, continuation lines indented.
  var line = ""
  for word in strutils.splitWhitespace(text):
    let candidate = if line.len == 0: word else: line & " " & word
    if line.len > 0 and candidate.runeLen > width:
      result.add line
      line = indent & word
    else:
      line = candidate
  if line.len > 0: result.add line


func cell(l, r: Option[int]): string =
  ## Render count cell as `library/reference`, dash where absent.
  if l.isNone and r.isNone: return "–"
  (if l.isSome: $l.get else: "–") & "/" & (if r.isSome: $r.get else: "–")


func rowsBoundLower*(algebra: Algebra, gaps: openArray[Gap]): seq[string] =
  ## Render multivector lower bound of each operation once, keyed by spelling and shape.
  ##   Bound rests on operation and arity, and never on operand kinds. So one row serves
  ##   every measurand that spells same operation. Row also carries what library spends on
  ##   that operation's general measurand. So distance reads across. Shape of several steps
  ##   names chain, whose bound sums those steps.
  let
    measurands = algebra.measurements_static.at("measurands")
    functions = algebra.measurements_static.at("functions")
  if measurands.isNil: return
  var seen: seq[string]
  for id, measurand in measurands.pairs:
    let bound = measurand.at("bound")
    if bound.isNil or bound.kind != JObject: continue
    let
      symbol = measurand{"symbol"}.getStr
      alias = measurand{"alias"}.getStr
      expression = measurand{"expression"}.getStr
      shape = bound{"shape"}.getStr
      key = symbol & "|" & alias & "|" & expression & "|" & shape
    if key in seen: continue
    seen.add key
    let spelling =
      if symbol.len > 0: symbol elif alias.len > 0: alias else: expression
    var spent = "–"
    let function_library = functions.at(measurand{"library"}.getStr)
    if not function_library.isNil:
      spent = $function_library{"total", "multiplies"}.getInt & "/" &
          $function_library{"movement", "bytes_moved"}.getInt
    result.add "| `" & spelling & "` | " & shape & " | " &
        $bound{"multiplies"}.getInt & " | " & $bound{"divides"}.getInt & " | " &
        $bound{"roots"}.getInt & " | " & $bound{"bytes_moved"}.getInt & " | " & spent & " |"


func cellNs(l, r: Option[float]): string =
  ## Render timing cell to one decimal, dash where absent.
  if l.isNone and r.isNone: return "–"
  (if l.isSome: formatFloat(l.get, ffDecimal, 1) else: "–") & "/" &
      (if r.isSome: formatFloat(r.get, ffDecimal, 1) else: "–")


func word(s: Status): string =
  ## Render status in lowercase.
  toLowerAscii($s)


func renderHeader(algebra: Algebra): string =
  ## Render one paragraph naming what algebra's documents measured, on what, and when.
  let
    section_algebra = algebra.measurements_static.at("algebra")
    taken_static = algebra.measurements_static.at("taken")
  result = "This algebra has " & $section_algebra{"dimensions"}.getInt & " dimensions, a " &
      (if section_algebra{"is_conformal"}.getBool: "conformal" else: "rigid") & " metric and a " &
      $section_algebra{"sizeof_multivector"}.getInt &
      "-byte multivector. The inspector took the counts on " & taken_static{"date"}.getStr &
      ", on " & taken_static{"machine"}.getStr & ", with nim `" & taken_static{"nim"}.getStr &
      "`, pga `" & taken_static{"pga"}.getStr & "` and flags `" & taken_static{"flags"}.getStr &
      "`."
  if algebra.measurements_runtime.isNil:
    result.add " Nobody measured the times, because no bench ran."
  else:
    let
      taken_runtime = algebra.measurements_runtime.at("taken")
      count_runs = taken_runtime{"runs"}.getInt(1)
    result.add " The bench ran " & (if count_runs > 1: $count_runs & " times " else: "") &
        "on " & taken_runtime{"date"}.getStr & ", on " & taken_runtime{"machine"}.getStr &
        ", over " & $taken_runtime{"rounds"}.getInt & " rounds of " &
        $taken_runtime{"objects"}.getInt & " objects" &
        (if count_runs > 1: " each. Each time is the median of those runs." else: ".") &
        (if taken_runtime.hasKey("clock"): " The bench states each time at " &
          formatFloat(taken_runtime["clock"].getFloat, ffDecimal, 0) & " GHz, whatever clock the " &
          "processor ran at." else: "") &
        (if taken_runtime.hasKey("measured_at"): " It ran at pga `" &
          taken_runtime{"measured_at"}.getStr & "`, which emits the same C as the pin." else: "") &
        " The allocation gauge was " &
        (if taken_runtime{"is_allocation_measured"}.getBool: "live" else: "off") & "."


func render*(
  algebras: openArray[Algebra], gaps: openArray[Gap], decided: openArray[Decision]
): string =
  ## Render whole list as markdown; raise where any line outruns width.
  var lines: seq[string]
  lines.add "# Gaps"
  lines.add ""
  lines.add wrap(
    "The driver writes this file. To make it again, run `nim r tools/build.nim gaps`, which " &
    "reads `baseline/*.json`. Do not edit it by hand. Every gap keeps its number, " &
    "because `baseline/docket.json` holds the numbers and the driver reuses none. The " &
    "pinned compiler emits C for the `bench` entry, and the inspector counts that C. A " &
    "cell gives the library value first and the reference value second.",
  )
  lines.add ""
  lines.add wrap(
    "A gap is over where the library spends more than its reference. It is also over where " &
    "the library spends a zero fill, an intermediate, an error check, an allocation or " &
    "a NaN. Time is over where the library median is more than " & $TOLERANCE &
    " times the reference median. A gap is met in every other case. Bytes moved " &
    "are modelled for each call, and runtime measurements are medians of the last bench " &
    "that ran by hand.",
  )
  lines.add ""
  lines.add wrap(
    "Each operation carries two lower bounds, and the library stands above both. The " &
    "multivector lower bound is what the algebra demands of any implementation over a " &
    "dense multivector. It is derived from the axioms, and it is never measured. The type " &
    "optimised lower bound is the typed reference, which is measured rather than derived. " &
    "Work that reaches the first bound changes no type, and work that reaches the second " &
    "changes every one.",
  )
  lines.add ""
  lines.add wrap(
    "Each algebra below carries a table of multivector lower bounds. That bound spends no " &
    "zero fill, no intermediate, no error check and no allocation, and it moves its " &
    "operands read once plus its result written once. It rests on the operation alone, so " &
    "one row serves every measurand that spells that operation. The last column is what " &
    "the library spends there, as multiplies over bytes moved. An operation whose shape " &
    "carries no rule is absent, rather than present without ground.",
  )
  lines.add ""
  lines.add wrap(
    "A shape of several steps names a chain, which the library composes from several " &
    "operators. The bound of a chain sums what each step demands, and a step that carries " &
    "no rule adds nothing. Such a bound is an estimate of that chain, and never a proved " &
    "minimum, because a special routine can share work between steps. Every other bound in " &
    "these tables is derived from the axioms alone.",
  )
  lines.add ""
  lines.add "## Causes"
  lines.add ""
  for d in decided:
    lines.add wrap(
      "- **" & d.cause.id & ", " & d.status.word & ".** " & d.cause.title & " Evidence: " &
      d.evidence & " Closes when " & d.cause.closes_when,
      indent = "  ",
    )
  for algebra in algebras:
    lines.add ""
    lines.add "## " & algebra.name
    lines.add ""
    lines.add wrap(algebra.renderHeader)
    var
      counts: array[Status, int]
      own: seq[Gap]
    for gap in gaps:
      if gap.algebra == algebra.name:
        inc counts[gap.status]
        own.add gap
    lines.add wrap(
      "Gaps: " & $own.len & ". Over " & $counts[Status.Over] & ", met " &
      $counts[Status.Met] & ", unmeasured " & $counts[Status.Unmeasured] & ".",
    )
    lines.add ""
    lines.add "| Id | Measurand | Mul | Div | Bytes | Int | Chk | ns | Status |"
    lines.add "|----|-----------|-----|-----|-------|-----|-----|----|--------|"
    for gap in own:
      lines.add "| " & gap.id & " | " & gap.measurand & " | " &
          cell(gap.library.multiplies, gap.reference.multiplies) & " | " &
          cell(gap.library.divides, gap.reference.divides) & " | " &
          cell(gap.library.bytes, gap.reference.bytes) & " | " &
          cell(gap.library.intermediates, gap.reference.intermediates) & " | " &
          cell(gap.library.checks, gap.reference.checks) & " | " &
          cellNs(gap.library.ns, gap.reference.ns) & " | " & gap.status.word & " |"
    let bounds = rowsBoundLower(algebra, own)
    if bounds.len > 0:
      lines.add ""
      lines.add "### Multivector lower bound"
      lines.add ""
      lines.add "| Op | Shape | Mul | Div | Roots | Bytes | Library mul/bytes |"
      lines.add "|----|-------|-----|-----|-------|-------|-------------------|"
      for row in bounds: lines.add row
  for line in lines:
    if line.runeLen > WIDTH:
      raise newException(ValueError, "Rendered line outruns width; got `" & line & "`.")
  lines.join("\n") & "\n"


func generate*(algebras: openArray[Algebra], docket: Docket): (string, Docket) =
  ## Generate list and grown docket from documents.
  var gaps: seq[Gap]
  for a in algebras: gaps.add a.gapsAlgebra
  var grown = docket
  gaps.assign(grown)
  var decided: seq[Decision]
  for d in CAUSES: decided.add d.decideCause(algebras, gaps)
  (render(algebras, gaps, decided), grown)
