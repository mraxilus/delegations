## Do once what somebody waits for in this project, so `koch check-costs` can count it.
##   Delegate waits on three verbs of `tools/build.nim`: `pages`, `inspect` and `gaps`.
##     Each probe does one step of verb that code of this project does, on small fixture.
##     Verb that times code waits by intent, so it has none (PROVENANCE.md, Costs of probes).
##   Reader waits on key press in search box of docket, and on tap on library map.
##     Probe holds rules of both alone. `probes_docket.nim` and its siblings count both in browser.
##   Each probe reads fixture alone: no file, time or random number.
##     So edit of proposal, shell or library moves no count, and edit of fixture does.
##     Cost: step that grows with real input alone, as with length of shell, moves no count here.

{.experimental: "strictFuncs".}

import std/[json, options, sequtils, strutils, tables]

import tallier/probes

import ../src/pga_benchmark/[gaps, inspector, proposals, report, trace]
import ../src/pga_benchmark/pages/[evaluation, hops, layers, proposal, search, shell]


const  # Fix sizes of fixtures, so each probe runs ten million instructions at most.
  COUNT_LINES = 60  ## Count lines of body of page; so many take about 1.7 million instructions.
  COUNT_BYTES = 3000  ## Count bytes of font face, so walk of page that holds it shows beside body.
  COUNT_FUNCTIONS = 9
    ## Count functions of emitted C.
    ##   Each calls one before at two sites, so walk of each call doubles with each one more.
  COUNT_ROWS = 581  ## Count rows of docket, as its page holds on 2026-12-28.
  COUNT_WRAPPERS = 8  ## Count wrappers that trace runs; so many take about 600,000 instructions.
  COUNT_STEPS = 45  ## Count instructions of wrapper in trace, middle of those of `rga4d` then.
  COUNT_MEMBERS = 60  ## Count members of lineage of box, most of any on library map then.


const  # Spell texts that probes read.
  SHELL = "<!DOCTYPE html><html lang=\"@LANGUAGE@\"><title>@TITLE@</title>" &
    "<style>.a::after { content: \"·\" } @font-face { src: url(@EMBED:x.ttf@) }</style>" &
    "<body>@BODY@</body></html>"
    ## Hold shell of page, with each token that `assemble` fills.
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
  CHANGE_SIGN = """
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
XE2X88XA7__u$2__OOZpgaZoperators(n_p1, ((&T3_)));
i_1 = ((NI) 0);
{
while (1) {
if ((!((i_1 < ((NI) 4))))) {
goto LA1;
}
(*T1_) = (((NF) T2_) * ((NF) T2_));
i_1 += ((NI) 1);
}
LA1: ;
}
if (NIM_UNLIKELY((*nimErr_))) {
  goto BeforeRet_;
}
}
  BeforeRet_: ;
}
"""
    ## Hold one function as compiler emits it, with spaces for tabs, which source may not hold.
    ##   Its number, that of its callee and type of multivector stand open.
    ##   It calls at two sites, so fold that walks each call doubles with each function past it.
  EMITTED_CYCLE = """
N_LIB_PRIVATE N_NIMCALL(void, XE2X88XA7__u$1__OOZpgaZoperators)($3* m_p0, $3* Result) {
XE2X88XA7__u$2__OOZpgaZoperators(m_p0, Result);
}
"""
    ## Hold function that calls at one site, so two of them close cycle.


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


func emitted(): string =
  ## Write functions that each call one before, down to two that call each other.
  result = EMITTED_CYCLE % ["0", "1", STEM] & EMITTED_CYCLE % ["1", "0", STEM]
  for k in 2..<COUNT_FUNCTIONS: result.add EMITTED % [$k, $(k - 1), STEM]


let  #  Build fixtures once, outside probes, so each probe counts its own step alone.
  PROPOSALS_BANDS = @[
    listed(1, []), listed(2, [1]), listed(3, []), listed(4, [1, 3]), listed(5, [2, 4])
  ]
    ## Hold links that cross in bands where cards stand in number order; turn over one layer clears.
    ##   Sixth proposal on P02 and P03 takes 34 million instructions, for 4 (2026-12-28, Nim 2.4.4).
  PROPOSALS_COLUMNS = @[
    listed(1, []), listed(2, []), listed(3, [1]), listed(4, [2]), listed(5, [4]), listed(6, [1, 5])
  ]
    ## Hold links that cross in columns where cards stand in number order; P01 to P06 skips layers.
    ##   No turn over one layer clears that crossing, so search takes turns over two.
  PROPOSAL_ARGUED = parseProposal(
    ARGUMENT,
    CHANGE_SIGN,
    %*{"status": "proposed", "builds_on": [], "claims": [{"kind": "suites"}]},
    "proposals/01-p1",
  )[0]
  EVALUATION = %*{
    "taken": {"date": "2026-12-28", "machine": "m", "pga": "681633c6aa36"},
    "claims": [{"kind": "suites", "passed": false, "detail": [
      {"reason": "suites", "algebra": "rga4d", "failed": 1}
    ]}],
    "pin_suites": {"rga4d": {"ok": 3, "failed": 0}},
    "algebras": {"rga4d": {
      "suites": {"ok": 2, "failed": 1},
      "functions": {"f(M)": {
        "before": {"multiplies": 10, "bytes_moved": 100},
        "after": {"multiplies": 5, "bytes_moved": 50},
      }},
      "times": {"a": [10.0, 5.0, 0.5]},
    }},
  }
    ## Hold evaluation of that proposal: claim that fails, and function that gains.
  BASELINES = {
    "rga4d": %*{"measurands": {"a": {"library": "f(M)", "symbol": "∧"}}}
  }.toTable
  FILES = {"pga/signs.nim": "let x = 1\nlet y = 2\nlet z = 1\n"}.toTable
  FIGURES = initTable[string, string]()  # Argument names no figure.
  FONT_FACES_HELD = {"x.ttf": "f".repeat(COUNT_BYTES).toDataUrl("x.ttf")}.toTable
  BODY = "<h1>P01</h1><p class=\"note\">𝐦̲ ∧ 𝐧̅ · word of text</p>\n".repeat(COUNT_LINES)
  ALGEBRAS = @[algebraMeasured()]
  EMITTED_ALL = emitted()
  TRACED = traced()
  TRACED_LINES = TRACED.lines.splitLines
  URLS = {"p1": "https://example.org/p1", "p2": ""}.toTable
  ROWS = toSeq(1..COUNT_ROWS).mapIt(
    "norm_weight_flat_" & $it & " g" & align($it, 3, '0') & " | norm weight flat (`|`(m)) point"
  )
  LINEAGE = toSeq(1..COUNT_MEMBERS).mapIt("map-box-" & $it & ":" & $(it mod 7 - 3)).join(" ")


var FOUND = 0  ## Count what probe found, so compiler drops none; mutable since each writes it.


func isUncrossed(html: string): bool =
  ## Tell whether figure draws lines and no hop, as search leaves links of both fixtures.
  "class=\"segment" in html and "class=\"hop\"" notin html


proc drawLayersBands() {.apart.} = FOUND = int(htmlLayers(PROPOSALS_BANDS, URLS).isUncrossed)
  ## Draw proposals in layers, as `pages` does, where search must order cards of bands.
  ##   That search is largest part of verb, and it starts only where links cross.


proc drawLayersColumns() {.apart.} = FOUND = int(htmlLayers(PROPOSALS_COLUMNS, URLS).isUncrossed)
  ## Draw proposals in layers, as `pages` does, where search must turn two layers of columns.


proc renderProposal() {.apart.} =
  ## Render argument, claims, evidence and edits of one proposal, as `pages` does for each.
  let html = htmlProposal(
    PROPOSAL_ARGUED, PROPOSALS_BANDS, EVALUATION, FILES, FIGURES, BASELINES,
    Spread(low: 0.9, high: 1.1, count: 30), URLS, "681633c6aa36", ""
  )
  FOUND = ["class=\"claims\"", "rga4d: 1 test failed", "signs.nim", "×0.50"].countIt(it in html)


proc assemblePage() {.apart.} =
  ## Put body in shell, box its marked letters, embed font face that is encoded, and digest it.
  ##   So `pages` does for each page.
  let page = assemble(SHELL, "Title", BODY, FONT_FACES_HELD)
  FOUND = int('@' notin page.replace("@font-face")) * page.count("class=\"mark") *
      int(page.digestPage.len > 0)


proc readEmitted() {.apart.} =
  ## Split emitted C into functions, and count each with what it calls, as `inspect` does.
  ##   Fold of callees that walks each call again takes minutes of that verb.
  FOUND = functionsIn(EMITTED_ALL).totals.len


proc readTrace() {.apart.} =
  ## Read work of each wrapper from trace of its build, as `inspect` does.
  var tally = initTally(TRACED.entries.parseEntries, TRACED.symbols.parseSymbols)
  for line in TRACED_LINES: tally.read(line)
  FOUND = tally.works.countIt(it[1].instructions == COUNT_STEPS)


proc listGaps() {.apart.} =
  ## List gaps of one algebra, as `gaps` does.
  FOUND = generate(ALGEBRAS, toDocket(nil))[0].count("| G001 | wedge_point_point |")


proc pressKey() {.apart.} =
  ## Decide which rows of docket show after one key press in its search box.
  ##   Press is one that ends word, so each row holds first word and is read whole for second.
  let words = toWords("weight 581")
  FOUND = ROWS.countIt(it.isFound(words))


proc tapMap() {.apart.} =
  ## Read lineage of box that reader taps on library map, then pick box that arrow walks to.
  let
    members = LINEAGE.toMembers
    places = members.mapIt((x: float(it.hop), y: float(it.hop)))
  FOUND = members.len * int(places.nearest((x: 0.0, y: 0.0), 1).isSome)


proc main() =
  ## Run each probe once, and leave by failure where one finds other than its fixture holds.
  ##   Else broken step would only look cheaper, and that is no finding.
  for (probe, expected) in {
    drawLayersBands: 1,
    drawLayersColumns: 1,
    renderProposal: 4,
    assemblePage: 2 * COUNT_LINES,  # line holds two marked letters
    readEmitted: COUNT_FUNCTIONS,
    readTrace: COUNT_WRAPPERS,
    listGaps: 1,
    pressKey: 1,
    tapMap: COUNT_MEMBERS,
  }:
    probe()
    if FOUND != expected:
      quit "Probe must find what its fixture holds; got `" & $FOUND & "` for `" & $expected & "`."


main()
