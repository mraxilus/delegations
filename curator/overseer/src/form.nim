## Enforce form of source (I.4, X.1, X.2, X.9, VIII.5): width, whitespace, ends, banners, tables.
##   Per line:
##     No CR, no tab, and no trailing whitespace.
##     At most `LINE_MAX` visible characters (`width` of knoller), where breaking can fix it.
##   Per file: non-empty; ends with exactly one newline.
##   Knoller holds these rules (`form.checkForm` there), which read text alone.
##     So every kind takes one copy of them.
##   This module adds width exemption of this repository, and renders each report with its
##       article (`toFinding`).
##   Per Nim banner, first tier `#[ Title ]#` or second tier `#[[ Title ]]#`: X.2 exactly.
##     X.2 holds as knoller reads it (`checkBanners`) and its fixer writes it:
##       Three blank lines before first tier, two before second, and one after either.
##       Second tier following its parent at once keeps its own two.
##   Per table in comment of Nim: columns align in each row of ASCII alone (I.4).
##     Knoller reads and writes it (`alignment.nim` there), and reading holds row with symbol.
##   Kind of other syntax takes no rule of banner or table.
##   Fixers of these rules are knoller's (`form.nim`, `STEPS_FORM` there).
##     `koch fix` runs them on Nim source alone, through knoller's chain.
##   Static pass runs no X.9 yet, which knoller holds (`checkComments`).
##     `koch fix` lands first, so each project clears its gaps by one command on its own branch.
##     Pull request after it wires `fixes.checkFormatting` into static pass (CURATOR.md, duty 3).
##
##   Cost: two-space indent unverified; indent width depends on syntax and stays with review.
##   Cost: `LICENSE.md` exempt from width; third-party text stays verbatim (XI.3 spirit).
##   Cost: each `atlas.lock` exempt from width, as Architect ruled on D1 of #821.
##     Atlas writes it, copying each nimble line behind six spaces with each quote escaped.
##     So lock line runs nine runes past its source, and nimble file it copies holds width.
##   Cost: each file of log of claims (`isLog`) exempt from width (X.1).
##     Stop hook writes one row of log to line, so `union` joins two logs line by line.
##     Row runs far past width (#1011).
##   Cost: X.9 read in Nim syntax alone (Nim, NimScript, nimble).
##     Trailing comment of TypeScript, C, C++, YAML, cfg and shell goes unread.
##       It stays so until each kind gets scanner.

{.experimental: "strictFuncs".}

import std/[sequtils, strutils]
import ../../knoller/src/knoller
import ./[findings, kinds]
from ../../knower/src/knower import isLog


const WIDTH_EXEMPT = ["LICENSE.md"]
  ## List root paths whose width goes unchecked: third-party text kept verbatim.



func isWidthExempt(path: string): bool =
  ## Decide whether width of path goes unchecked.
  ##   Such path is root text kept verbatim, lock Atlas writes, or log of claims stop hook writes.
  path in WIDTH_EXEMPT or path == FILE_LOCK or path.endsWith("/" & FILE_LOCK) or
    path.isLog


func checkForm*(path, source: string; rule: RuleKind): seq[Finding] =
  ## Report form violations of source under kind rule.
  ##   Knoller's form of text comes first, width aside on path exempt from it.
  ##   Banners of Nim syntax follow, exactly, then tables of its comments, both off fenced lines.
  let is_width_exempt = path.isWidthExempt
  result = checkForm(path, source).filterIt(
    not (is_width_exempt and it.rule == Rule.LineWidth),
  ).toFindings
  if rule.syntax != Syntax.Nim: return

  # Read banners and tables off fenced lines, as command line of knoller does.
  #   Fence reads tokens, so file whose source gives no finding skips it.
  for check in [checkBanners, checkAlignment]:
    if check(path, source).len == 0: continue
    result.add check(path, source.masked(source.fence)).toFindings
