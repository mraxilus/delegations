## Read source as suites compare it: what fix settles, and tokens of source in order.
##   Suites share these, so each fact of comparison stands once (Article II.9).
##   Module holds no suite, so its name opens without `test_` and no run imports it alone.

{.experimental: "strictFuncs".}

import std/sequtils
import ../../src/knoller/[declared, reports, tokens]


func isSettledBy*(source: string, reports: openArray[Report], fix: Fix): bool =
  ## Decide whether source is settled: check reports nothing, and fix keeps text and reports none.
  ##   Text decides beside reports, since fix may write without report.
  reports.len == 0 and fix.source == source and fix.fixed.len == 0

func names*(source: string): seq[string] = source.declarations.mapIt(it.name)
  ## Read declared names of source, in order.


func operators*(source: string): seq[string] =
  ## Read spelling of each operator token of source, in order.
  for t in source.tokens:
    if t.kind == KindToken.Operator: result.add t.spelling(source)

func spellings*(source: string): seq[string] = source.tokens.mapIt(it.spelling(source))
  ## Read spelling of each token of source, in order.


func spellingsCode*(source: string): seq[string] =
  ## Read spelling of each token of source but comments, in order.
  for t in source.tokens:
    if t.kind != KindToken.Comment: result.add t.spelling(source)
