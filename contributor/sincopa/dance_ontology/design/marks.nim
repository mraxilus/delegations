## Build Reference: parts, checks, page, file.
##
##   Build refuses to write page whose claims fail.
##     Checks run between building page's parts and writing it.
##     Several figures are asserted during their own construction.
##     Cost of refusing whole build: one broken rule stops page, not just card it is about.
##       Accepted -- workbench that publishes half-checked page is worse than one that stops.
##   Page is build product under `build/design/`, never committed.
##     Repository reads only registered file kinds.
##     It is published at fixed URL listed in `../README.md`.
##     Republishing rebuilt file to that URL is whole release step.
##     Project stands behind it, so its title is name of work, then page's own name.
##   `tests/suites/test_marks.nim` drives `buildPage` for every page, so every gate runs under
##       `nim r koch test` (Article IX.6).
##   Each chain's parts are built once in process and kept (`LUT_PARTS_BY_KIND`).
##     Reference places both chains, and their checks read them, so no figure is built twice.
##     Routing is most of what build costs.
##     Check of single-hand turns reads every reach it measures off figures.
##       Yet it routes each settled place once more.
##       One decimal of markup cannot carry turning, so turning is read on that route.
##       Every drawn still is held to it.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, os, strformat, tables, unicode]

import ./[checks, parts, reference_page]


type PartsKind {.pure.} = enum  ## Define each set of parts built once in process.
  Single, Hand, Reference


# Mutable: filled as parts build, one run long.
var LUT_PARTS_BY_KIND: array[PartsKind, Option[Parts]]
  ## Hold parts built so far, by kind, so none is routed twice.

proc once(kind: PartsKind, build: proc (): Parts {.nimcall.}): Parts =
  ## Build parts of `kind` on first asking, and keep them.
  if LUT_PARTS_BY_KIND[kind].isNone:
    LUT_PARTS_BY_KIND[kind] = some(build())
  LUT_PARTS_BY_KIND[kind].get

proc singleParts*(): Parts = once(PartsKind.Single, singleTurnParts)
  ## Build single-hand turns' parts once; `tests/suites/test_marks.nim` reads them too.

proc handParts(): Parts = once(PartsKind.Hand, handTurnParts)
  ## Build hand-to-hand chain's parts once.

proc reference(): Parts = referenceParts(singleParts(), handParts())
  ## Build Reference's parts from both chains' own.


proc checkReference() =
  ## Check everything Reference places: drawing, ledger, both chains, then rulings.
  ##   Each chain's checks read that chain's own parts, never Reference's merged ones:
  ##     `checkHandTurns` walks every figure it is given, so merged parts would widen its law.
  checkFrame()
  checkRules()
  checkSingleTurns(singleParts())
  checkHandTurns(handParts())
  checkRulings()


const PAGES* = [
  (name: "reference.html",
   parts_of: proc (): Parts {.nimcall.} = once(PartsKind.Reference, reference),
   check: checkReference,
   render: proc (parts: Parts): string {.nimcall.} = reference_page.render(parts)),
]  ## List each page: its file, its figures, its checks, its layout.
  ##   List though it holds one page.
  ##     Law of `tests/suites/test_marks` holds each page here to law of its own.
  ##     So page added here cannot go unbuilt there.
  ##   Rejected: `checkReference` and `render` called straight from `buildPage`, which leaves that
  ##       law nothing to read.


proc buildPage*(page_index: int, directory_out: string) =
  ## Check page `page_index` of `PAGES`, then write it into `directory_out`.
  let
    page = PAGES[page_index]
    built = page.parts_of()
  echo &"{page.name}: {built.len} pieces"
  page.check()
  let
    html = page.render(built)
    path = directory_out / page.name
  writeFile(path, html)
  echo &"  written {html.runeLen} characters to {path}"


proc buildPages(directory_out: string) =
  ## Check and rebuild every page into `directory_out`.
  for i in 0..<PAGES.len:
    buildPage(i, directory_out)


when isMainModule:
  doAssert paramCount() == 1, "Usage: marks <dir>; got `" & $paramCount() & "` arguments."
  buildPages(paramStr(1))
