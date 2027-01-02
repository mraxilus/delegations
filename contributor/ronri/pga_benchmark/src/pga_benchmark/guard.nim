## Compare static and machine measurements against their committed baselines.
##   Any count grown is finding.
##   Gate is monotone: growth in any gated count or in bytes moved fails. Shrink is noticed
##   and never fails, so baseline moves by choice (`baseline` verb) and never by drift.
##   Counts of another build are not comparable.
##     So headers must name same algebra, compiler commit and flags.
##     Date and machine are ignored, as counts are theirs to vary by nothing.
##   Machine measurements take zero band (VII.12), since same build runs same instructions.
##     Wrapper reaching no shared object runs no code processor selects.
##     So header names C compiler and tracer too (VII.11).
##     Wrapper reaching shared object is finding.
##       It is so since its band would need readings of runner and delegate that no record holds.
##   Static count of measurand's library function stands beside each machine finding.
##     It stands there since it names line of C (VII.10).
##   Wrapper whose copy, later in same C file on same operands, reads other counts is finding:
##     its count moves with code around it, as when gcc's limits over whole file decide what it
##     inlines.
##   Figures of tallier are held to these instruments too, at every measurand (`batches.nim`).
##     Its inspector reads same build as baseline does, so any other count is finding.
##     Its counters see copy or fill that calls C library, and no copy that compiler writes inline.
##       So count above zero is finding where wrapper reaches no shared object.
##     Its times take no verdict, since code around loop and load of host move them.
##
##   Cost: findings render as `path:line: message; got value`, so `guard` reads as koch does.

{.experimental: "strictFuncs".}

import std/[algorithm, json, options]

import ./report


const BOUNDED* = ["multiplies", "adds", "divides", "roots", "bytes_moved"]
  ## List lower bound fields gate holds.
  ##   Bound is derived rather than measured, so gate holds it to equality.
  ##   It moves only where derivation moves, which is change to read, not drift.


type  # Define finding of gate, and verdict of one comparison.
  Finding* = object  ## Define one gate failure, located at file and line.
    path*: string  ## Locate file failing, project-relative.
    line*: int  ## Locate line failing, counted from one; zero where whole document fails.
    message*: string  ## State failure, ending with value got.
  Verdict* = object  ## Define outcome of one comparison.
    findings*: seq[Finding]  ## List growths and mismatches; any one fails gate.
    improvements*: seq[string]  ## List shrinks, reported and never failing.


const  # Name fields both documents must agree on, and counts gate holds.
  HEADER_CONFIG = ["name", "dimensions", "is_conformal", "sizeof_multivector"]
    ## List fields of `algebra` both documents must agree on.
  HEADER_TAKEN = ["nim", "flags"]
    ## List fields of `taken` both static documents must agree on; others describe run, not build.
  HEADER_MACHINE = ["nim", "flags", "flags_machine", "compiler_c", "tracer"]
    ## List fields of `taken` both machine documents must agree on: build whole, and tool counting.
  HEADER_BATCHES = ["nim", "pga", "flags", "clock"]
    ## List fields of `taken` that figures of tallier share with `bench`; its own flag is apart.
    ##   Clock is one that each time is stated at, so no ratio reads two (`clock.nim`).
  WORKS* = ["instructions", "bytes_read", "bytes_written"]
    ## List counts of machine's work gate holds, each with zero band.


func render*(f: Finding): string =
  ## Render finding as `path:line: message`, line `0` where whole document fails.
  f.path & ":" & $f.line & ": " & f.message


func text(node: JsonNode, keys: varargs[string]): string =
  ## Read nested field as text; empty where absent.
  let n = node{keys}
  if n.isNil: "" elif n.kind == JString: n.getStr else: $n


func checkHeaders(
  baseline, current: JsonNode; kind: string; fields_taken: openArray[string]; path: string
): seq[Finding] =
  ## Check both documents are of kind, of one algebra, and of one build; mismatch is finding.
  for (node, party) in [(baseline, "Baseline"), (current, "Current")]:
    let why = checkSchema(node, kind)
    if why.len > 0:
      result.add Finding(path: path, message: party & " document unusable; " & why)
  if result.len > 0: return
  for field in HEADER_CONFIG:
    let
      before = text(baseline, "algebra", field)
      after = text(current, "algebra", field)
    if before != after:
      result.add Finding(
        path: path,
        message: "Algebra `" & field & "` differs; got `" & after & "`, baseline `" & before & "`.",
      )
  for field in fields_taken:
    let
      before = text(baseline, "taken", field)
      after = text(current, "taken", field)
    if before != after:
      result.add Finding(
        path: path,
        message: "Build `" & field & "` differs; got `" & after & "`, baseline `" & before & "`.",
      )


func compare*(baseline, current: JsonNode; path: string): Verdict =
  ## Compare current document against baseline at path; growth or mismatch is finding.
  result.findings = checkHeaders(baseline, current, "static", HEADER_TAKEN, path)
  if result.findings.len > 0: return
  let
    before = baseline{"functions"}
    after = current{"functions"}
  if before.isNil or after.isNil:
    result.findings.add Finding(path: path, message: "Document holds no functions; got none.")
    return
  for key, _ in before.pairs:
    if not after.hasKey(key):
      result.findings.add Finding(path: path, message: "Function absent now; got `" & key & "`.")
  for key, node in after.pairs:
    if not before.hasKey(key):
      result.findings.add Finding(
        path: path,
        message: "Function absent from baseline; got `" & key & "`.",
      )
      continue
    var metrics: seq[(string, int, int)]
    for metric in METRICS_GATED:
      metrics.add (
        metric, before[key]{"total", metric}.getInt, node{"total", metric}.getInt
      )
    metrics.add (
      "bytes_moved",
      before[key]{"movement", "bytes_moved"}.getInt,
      node{"movement", "bytes_moved"}.getInt,
    )
    for (metric, was, now) in metrics:
      if now > was:
        result.findings.add Finding(
          path: path,
          message: "Total `" & metric & "` of `" & key & "` grew; got `" & $now &
              "`, baseline `" & $was & "`.",
        )
      elif now < was:
        result.improvements.add(
          "Total `" & metric & "` of `" & key & "` shrank; got `" & $now & "`, baseline `" &
          $was & "`.",
        )
  # Bounds are derived, so they never drift: any move means derivation itself changed.
  let
    bounds_before = baseline{"measurands"}
    bounds_after = current{"measurands"}
  if not bounds_before.isNil and not bounds_after.isNil:
    for id, node in bounds_before.pairs:
      let was = node{"bound"}
      if was.isNil: continue
      let now = bounds_after{id, "bound"}
      if now.isNil:
        result.findings.add Finding(
          path: path,
          message: "Lower bound absent now; got `" & id & "`.",
        )
        continue
      for metric in BOUNDED:
        let
          value_was = was{metric}.getInt
          value_now = now{metric}.getInt
        if value_was != value_now:
          result.findings.add Finding(
            path: path,
            message: "Lower bound `" & metric & "` of `" & id & "` moved; got `" & $value_now &
                "`, baseline `" & $value_was & "`.",
          )


func messageMachine(work, id, verb: string; now, was: int; statics: JsonNode): string =
  ## Spell machine finding or notice, static count of measurand's library function beside it.
  let
    key = statics{"measurands", id, "library"}.getStr
    function = statics{"functions", key}
  if key.len == 0 or function.isNil:
    return "Machine `" & work & "` of `" & id & "` " & verb & "; got `" & $now &
        "`, baseline `" & $was & "`, and no static function names it."
  "Machine `" & work & "` of `" & id & "` " & verb & "; got `" & $now & "`, baseline `" & $was &
      "`, beside static `" & key & "` of `" & $function{"total", "fills_zero"}.getInt &
      "` fills, `" & $function{"total", "copies"}.getInt & "` copies and `" &
      $function{"movement", "bytes_moved"}.getInt & "` bytes moved."


func compareMachine*(baseline, current, statics: JsonNode; path: string): Verdict =
  ## Compare current machine document against baseline at path.
  ##   Static document of same inspect stands beside it.
  ##   Growth, mismatch, or wrapper reaching shared object is finding.
  result.findings = checkHeaders(baseline, current, "machine", HEADER_MACHINE, path)
  if result.findings.len > 0: return
  let
    before = baseline{"measurands"}
    after = current{"measurands"}
  if before.isNil or after.isNil:
    result.findings.add Finding(path: path, message: "Document holds no measurands; got none.")
    return
  for id, _ in before.pairs:
    if not after.hasKey(id):
      result.findings.add Finding(path: path, message: "Measurand absent now; got `" & id & "`.")
  for id, node in after.pairs:
    if node{"is_shared_reached"}.getBool:
      result.findings.add Finding(
        path: path,
        message: "Wrapper reaches shared object, whose code processor may select, so band of " &
            "its counts is zero no longer; got `" & id & "`.",
      )
    if node{"is_copy_apart"}.getBool:
      result.findings.add Finding(
        path: path,
        message: "Copy of wrapper reads other counts, so its count moves with code around it; " &
            "got `" & id & "`.",
      )
    if not before.hasKey(id):
      result.findings.add Finding(
        path: path,
        message: "Measurand absent from baseline; got `" & id & "`.",
      )
      continue
    for work in WORKS:
      let
        was = before[id]{work}.getInt
        now = node{work}.getInt
      if now > was:
        result.findings.add Finding(
          path: path,
          message: messageMachine(work, id, "grew", now, was, statics),
        )
      elif now < was:
        result.improvements.add messageMachine(work, id, "shrank", now, was, statics)



#[ Figures Of Tallier ]#

func checkListed(measurands, taken: JsonNode; path: string): seq[Finding] =
  ## Hold that baseline knows each measurand tallier took, else its figure stands beside none.
  for id, _ in taken.pairs:
    if not measurands.hasKey(id):
      result.add Finding(path: path, message: "Measurand absent from baseline; got `" & id & "`.")


func checkInspected*(baseline, inspected: JsonNode; path: string): seq[Finding] =
  ## Hold work that inspector of tallier read to machine baseline at path, wrapper by wrapper.
  ##   Both read one build, so document of another build is refused, as `compareMachine` refuses it.
  ##     Count that differs either way is finding then.
  result = checkHeaders(baseline, inspected, "machine", HEADER_MACHINE, path)
  if result.len > 0: return
  let
    measurands = baseline{"measurands"}
    works = inspected{"measurands"}
  if measurands.isNil or measurands.len == 0 or works.isNil:
    return @[Finding(path: path, message: "Document holds no measurands; got none.")]
  result = checkListed(measurands, works, path)
  for id, node in measurands.pairs:
    if not works.hasKey(id):
      result.add Finding(path: path, message: "Tallier read no wrapper of `" & id & "`.")
      continue
    for work in WORKS:
      let
        ours = node{work}.getInt
        theirs = works[id]{work}.getInt
      if ours != theirs:
        result.add Finding(
          path: path,
          message: "Tallier reads other `" & work & "` of `" & id & "`; got `" & $theirs &
              "`, baseline `" & $ours & "`.",
        )


func checkCounted*(counted, runtime, machine: JsonNode; path: string): seq[Finding] =
  ## Hold counts tallier took of each measurand to allocations of `bench` and to reach of machine.
  ##   Count tallier could not take is finding, since absent count is no zero.
  ##   Wrapper that reaches shared object proves no copy, so silence of tallier there is no finding.
  ##     `compareMachine` refuses such wrapper already.
  for field in HEADER_BATCHES:
    let
      before = text(runtime, "taken", field)
      after = text(counted, "taken", field)
    if before != after:
      result.add Finding(
        path: path,
        message: "Build `" & field & "` differs; got `" & after & "`, baseline `" & before & "`.",
      )
  if result.len > 0: return
  let
    measurands = runtime{"measurands"}
    taken = counted{"measurands"}
  if measurands.isNil or measurands.len == 0 or taken.isNil:
    return @[Finding(path: path, message: "Document holds no measurands; got none.")]
  result = checkListed(measurands, taken, path)
  for id, node in measurands.pairs:
    let counts = counted{"measurands", id}
    if counts.isNil:
      result.add Finding(path: path, message: "Tallier counted no round of `" & id & "`.")
      continue
    for count in ["blocks", "copies", "fills"]:
      let figure = counts{count}
      if figure.isNil or figure.kind notin {JInt, JFloat}:
        result.add Finding(path: path, message: "Tallier took no `" & count & "` of `" & id & "`.")
        continue
      let
        is_none =
          if count == "blocks": node{"library", "allocations"}.getInt == 0
          else: not machine{"measurands", id, "is_shared_reached"}.getBool
        is_counted = figure.getFloat > 0.0
      if is_none and is_counted:
        result.add Finding(
          path: path,
          message: "Tallier counts `" & count & "` of `" & id & "`, where this project reads" &
              " none; got `" & $figure.getFloat & "`.",
        )
      elif count == "blocks" and not is_none and not is_counted:
        result.add Finding(
          path: path,
          message: "Tallier counts no `blocks` of `" & id & "`, where `bench` reads some; got `0`.",
        )


func hostApart*(timed: openArray[JsonNode], runtime: JsonNode): Option[string] =
  ## Read host of first run that is not host of `bench`, none where one host timed all.
  ##   Host is its system, cores and processor, so two of one model pass as one (`report.nim`).
  for run in timed:
    let host = run.text("taken", "machine")
    if host != runtime.text("taken", "machine"): return some(host)


func ratiosTimed*(
  timed: openArray[JsonNode], runtime: JsonNode
): seq[tuple[ratio: float, id: string]] =
  ## Divide time tallier read of each measurand by time of `bench`, least ratio first.
  ##   Time is least over runs, since load of host adds time and takes none.
  ##     So burst that spares one run moves no ratio, and burst over every run stays in it.
  ##   Measurand that one of runs lacks takes no ratio.
  ##   Times of two hosts give none at all, since their ratio tells hosts apart and not programs.
  ##     Between two Xeons, median read 1.33 at cga4d, where one host reads 1.02 (2026-12-25).
  if hostApart(timed, runtime).isSome: return
  for id, node in runtime{"measurands"}.pairs:
    var times: seq[float]
    for run in timed:
      let ns = run{"measurands", id, "ns_median"}
      if not ns.isNil: times.add ns.getFloat
    if times.len == 0 or times.len < timed.len: continue
    result.add (times.min / node{"library", "ns_median"}.getFloat, id)
  result.sort
