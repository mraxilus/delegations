## Do once what somebody waits for in this project, so `koch check-costs` can count it.
##   Delegate waits on three verbs of `tools/build.nim`: `pages`, `inspect` and `gaps`.
##     Each probe does one step of verb that its time goes to, on small fixture.
##     Verb that times code waits by intent, so it has none (PROVENANCE.md, Costs of probes).
##   Reader waits on one key press in search box of docket.
##     Probe holds its rule alone, since no check counts browser yet (#1951).
##   Each probe reads fixture alone: no file, time or random number.
##     So edit of proposal, shell or library moves no count, and edit of fixture does.
##     Cost: step that grows with real input alone, as with length of shell, moves no count here.

{.experimental: "strictFuncs".}

import std/[json, sequtils, strutils, tables]

import tallier/probes

import ../src/pga_benchmark/[gaps, inspector, proposals, report, trace]
import ../src/pga_benchmark/pages/[evaluation, layers, proposal, search, shell]


const  # Fix sizes of fixtures, so each probe runs less than few million instructions.
  COUNT_LINES = 60  ## Count lines of body of page; one more gives no new form.
  COUNT_FUNCTIONS = 12  ## Count functions of emitted C; one more gives no new form.
  COUNT_ROWS = 581  ## Count rows of docket, as its page holds on 2026-12-28.
  COUNT_WRAPPERS = 8  ## Count wrappers that trace runs; one more gives no new form.
  COUNT_STEPS = 45  ## Count instructions of wrapper in trace, middle of those of `rga4d` then.


const  # Spell texts that probes read.
  SHELL = "<!DOCTYPE html><html lang=\"@LANGUAGE@\"><title>@TITLE@</title>" &
    "<style>.a::after { content: \"·\" }</style><body>@BODY@</body></html>"
    ## Hold shell of page, with each token that `assemble` fills but that of font face.
  ARGUMENT = """
# P01: Sign of partner

**What it is.** One read of `sign` in 𝐦̲ ∧ 𝐧̅, in place of two.

**What it is for.** A result with *fewer* reads. See [the docket](https://example.org/docket).

**What it costs.** One more name.

## Problem

- First, the library reads `sign` twice.
- Second, no test holds the **count** of reads.

| Form | Time |
| --- | --- |
| Pin | 24.1 |
| Copy | 12.0 |

## Idea

Read `sign` once, and keep it.
"""
    ## Hold argument of proposal, with each form of block that arguments use most.
  CHANGE = """
# Read sign once

## Edit `pga/signs.nim`

```nim
let y = 2
```

```nim
let y = 3
```
"""
    ## Hold change of proposal, with one edit.
  STEM = "tyObject_Multivector__h"  ## Spell type of multivector as compiler emits it.
  EMITTED = """
N_LIB_PRIVATE N_NIMCALL(void, XE2X88XA7__u$1__OOZpgaZoperators)($3* m_p0, $3* n_p1, $3* Result) {
  NF* T1_;
NF T2_;
$3 T3_;
NIM_BOOL* nimErr_;
{
    nimErr_ = nimErrorFlag();
nimZeroMem(((void*) Result), sizeof($3));
T2_ = X5BX5D__u1__OOZpgaZmultivectors(m_p0, ((tyEnum_Basis__h) 1));
(*T1_) = ((((NF) T2_) * ((NF) T2_)) + (((NF) T2_) * ((NF) T2_)));
(*T1_) = (((NF) T2_) - ((NF) T2_));
XE2X88XA7__u$2__OOZpgaZoperators(m_p0, ((&T3_)));
if (NIM_UNLIKELY((*nimErr_))) {
  goto BeforeRet_;
}
}
  BeforeRet_: ;
}
"""
    ## Hold one function as compiler emits it, with spaces for tabs, which source may not hold.
    ##   Its number, that of its callee and type of multivector stand open.


func listed(number: int; bases: openArray[int]): Proposal =
  ## Build undecided proposal at number, which builds on those of numbers given.
  let citation = "P" & align($number, 2, '0')
  parseProposal(
    "# " & citation & ": Title of " & $number & "\n",
    "",
    %*{"status": "proposed", "builds_on": bases.mapIt("p" & $it), "claims": []},
    "proposals/" & align($number, 2, '0') & "-p" & $number,
  )[0]


func algebraMeasured(): Algebra =
  ## Build documents of one algebra: operator measured with its reference form, and timed.
  let
    counts = Counts(multiplies: 81, checks: 178, fills_zero: 1)
    counts_reference = Counts(multiplies: 12)
  var functions = newJObject()
  for (key, counted, bytes) in [
    ("∧(Multivector,Multivector)", counts, 512), ("wedge(Point,Point)", counts_reference, 112),
  ]:
    functions[key] = %*{
      "symbol": "∧", "module": "pga/operators", "params": [], "returns": "", "inline": false,
      "own": nodeCounts(counted), "total": nodeCounts(counted),
      "movement": {"bytes_moved": bytes},
    }
  let algebra = nodeAlgebra("rga4d", 4, false, 128)
  result = Algebra(
    name: "rga4d",
    measurements_static: document(
      "static", algebra,
      %*{"date": "2026-12-28", "machine": "m", "nim": "n", "pga": "p", "flags": "f"},
    ),
    measurements_runtime: document(
      "runtime", algebra,
      %*{
        "date": "2026-12-28", "machine": "m", "rounds": 3, "objects": 64,
        "is_allocation_measured": true,
      },
    ),
  )
  result.measurements_static["functions"] = functions
  result.measurements_static["missing"] = newJObject()
  result.measurements_static["measurands"] = %*{"wedge_point_point": {
    "symbol": "∧", "library": "∧(Multivector,Multivector)", "reference": "wedge(Point,Point)",
  }}
  result.measurements_runtime["measurands"] = %*{"wedge_point_point": {
    "library": {"ns_median": 24.1, "ns_min": 24.0, "allocations": 0, "share_nan": 0.0},
    "reference": {"ns_median": 1.3, "ns_min": 1.2, "allocations": 0, "share_nan": 0.0},
  }}


func traced(): tuple[entries, symbols, lines: string] =
  ## Write what `inspect` reads of one traced build: entries, symbols, and lines of trace.
  ##   Binary loads `0x100000` past addresses of its file.
  result.entries = SYMBOL_DRIVER & "\t101000\n"
  result.symbols = "0000000000001000 0000000000000100 T " & SYMBOL_DRIVER & "\n"
  for k in 0..<COUNT_WRAPPERS:
    let entry = 0x2000 + 0x1000 * k
    result.entries.add "measurand_" & $k & "\t" & toHex(0x100000 + entry, 6) & "\n"
    result.symbols.add toHex(entry, 16) & " 0000000000000400 t wrapper" & $k & "_u0__machine\n"
    result.lines.add "I  00101010,4\n S 1ffefff000,8\n"
    for step in 0..<COUNT_STEPS:
      result.lines.add "I  " & toHex(0x100000 + entry + 4 * step, 8) & ",4\n"
      if step mod 3 == 0: result.lines.add " L 00200000,8\n"
      if step mod 5 == 0: result.lines.add " S 00300000,8\n"
  result.lines.add "I  00101020,4\n"


let  #  Build fixtures once, outside probes, so each probe counts its own step alone.
  PROPOSALS_BANDS = @[
    listed(1, []), listed(2, [1]), listed(3, []), listed(4, [1, 3]), listed(5, [2, 4])
  ]
    ## Hold links that cross in bands alone where cards stand in number order.
    ##   One proposal more took 53 million instructions for 6 million (2026-12-28, Nim 2.4.4).
  PROPOSALS_COLUMNS = @[
    listed(1, []), listed(2, []), listed(3, [2]), listed(4, [1]), listed(5, [1, 3])
  ]
    ## Hold links that cross in columns alone where cards stand in number order; one skips layer.
  PROPOSAL = parseProposal(
    ARGUMENT, CHANGE,
    %*{"status": "proposed", "builds_on": [], "claims": [{"kind": "suites"}]},
    "proposals/01-p1",
  )[0]
  FILES = {"pga/signs.nim": "let x = 1\nlet y = 2\nlet z = 1\n"}.toTable
  BODY = "<h1>P01</h1><p class=\"note\">𝐦̲ ∧ 𝐧̅ · word of text</p>\n".repeat(COUNT_LINES)
  ALGEBRAS = @[algebraMeasured()]
  EMITTED_ALL = toSeq(1..COUNT_FUNCTIONS).mapIt(EMITTED % [$it, $(it - 1), STEM]).join("\n")
    ## Hold functions that each call one before, so count of last one folds in every other.
  TRACED = traced()
  TRACED_LINES = TRACED.lines.splitLines
  URLS = {"p1": "https://example.org/p1", "p2": ""}.toTable
  ROWS = toSeq(1..COUNT_ROWS).mapIt(
    "norm_weight_flat_" & $it & " g" & align($it, 3, '0') & " | norm weight flat (`|`(m)) point")


var FOUND = 0  ## Count what probes found, so compiler drops none; mutable since they write it.


proc drawLayersBands() {.apart.} =
  ## Draw proposals in layers, as `pages` does, where search must order cards of bands.
  ##   That search takes most of verb, and it starts only where links cross.
  FOUND += int("class=\"segment" in htmlLayers(PROPOSALS_BANDS, URLS))


proc drawLayersColumns() {.apart.} =
  ## Draw proposals in layers, as `pages` does, where search must order cards of columns.
  FOUND += int("class=\"segment" in htmlLayers(PROPOSALS_COLUMNS, URLS))


proc renderProposal() {.apart.} =
  ## Render argument, claims and edits of one proposal, as `pages` does for each.
  let html = htmlProposal(
    PROPOSAL, PROPOSALS_BANDS, nil, FILES, initTable[string, string](),
    initTable[string, JsonNode](), Spread(low: 0.9, high: 1.1), URLS, "681633c6aa36", "")
  FOUND += int("signs.nim" in html)


proc assemblePage() {.apart.} =
  ## Put body in shell, box its marked letters, escape it and digest it, as `pages` does for each.
  let page = assemble(SHELL, "Title", BODY, initTable[string, string]())
  FOUND += int("class=\"mark" in page and page.digestPage.len > 0)


proc readEmitted() {.apart.} =
  ## Split emitted C into functions and count each with what it calls, as `inspect` does.
  FOUND += functionsIn(EMITTED_ALL).totals.len


proc readTrace() {.apart.} =
  ## Read work of each wrapper from trace of its build, as `inspect` does.
  var tally = initTally(TRACED.entries.parseEntries, TRACED.symbols.parseSymbols)
  for line in TRACED_LINES: tally.read(line)
  FOUND += tally.works.len


proc listGaps() {.apart.} =
  ## List gaps of one algebra, as `gaps` does.
  FOUND += int("wedge_point_point" in generate(ALGEBRAS, toDocket(nil))[0])


proc pressKey() {.apart.} =
  ## Decide which rows of docket show after one key press in its search box.
  ##   Press is one that ends word, so each row holds first word and is read whole for second.
  for row in ROWS: FOUND += int(row.isFound("weight 581"))


proc main() =
  ## Run each probe once, and leave by failure where one does not find what its fixture holds.
  ##   Else broken step would only look cheaper, and that is no finding.
  for probe in [
    drawLayersBands, drawLayersColumns, renderProposal, assemblePage, readEmitted, readTrace,
    listGaps, pressKey,
  ]:
    let before = FOUND
    probe()
    if FOUND == before: quit "Each probe must find what its fixture holds."


main()
