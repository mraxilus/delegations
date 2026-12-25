## Enforce that branch carries base's charter and code of stamp.
##   Name each change of charter to branch that predates it.
##   Pull request green against yesterday's `main` can merge into today's and be false on arrival.
##     That happened, and `main` ran red until stamp was corrected.
##   GitHub offers "require branches to be up to date", which prevents it.
##     That setting is blanket, and this check is narrow form of it.
##
##   Only two kinds of path matter.
##     Charter (`RULES`) holds rules of content, which move stamp every project claims.
##       It holds sections of process too, which move none yet say what delegate does.
##       Delegate forgets both, so every change of charter reaches each older branch (#843).
##     Module of stamp (`PATH_STAMP`) holds `RULES`, `SECTIONS_PROCESS` and digest.
##       Their change can move every stamp, and `koch stamp` of older branch would write old one.
##       Same module holds checks of record too (`checkProvenance`, `checkCitations`,
##           `isDateIso`).
##       Path cannot tell which part moved, so drift names each change of it.
##   Cost: edit of module of stamp that moves no stamp still sends each older branch to merge base.
##     `curator/overseer/PROVENANCE.md`, Drift, counts such merges.
##   Cost: code outside module of stamp feeds stamp too, and drift names no change of it:
##     `sections` of `markdown.nim` cuts each document (`textStamped`).
##     `documentsRules` and `stampRules` of `overseer.nim` read each from tree and digest them.
##     Where one moves stamp, check of merge reports stale stamp in record that branch wrote.
##       `koch stamp` of branch then writes old one, until it merges base.
##   Rest of checker is no governing path (#893).
##     `koch check` judges branch as merged with base, by koch of that merge (`merge.nim`), as
##         runner judges merge ref.
##     So branch is measured by ruler of base, and drift of it bought parity alone.
##     Cost: hooks, `koch fix` and `koch stamp` keep checker of branch until it merges base.
##   Everything else may differ freely.
##     Another project's code cannot make this branch's stamp false.
##     Demanding branch be current with all of it is friction for nothing.
##
##   Finding names each `##` section of each charter document that base changed since fork.
##     It names them on one line, with `git diff <fork>..<base> -- <document>` that shows change.
##     So delegate reads what changed, and never one sentence on how to merge.
##     It asks for re-audit and re-stamp only where stamped text of that document moved
##         (`textStamped`).
##     Change of process alone asks to read and merge.
##     Code of stamp is one finding more, naming it.
##   Section is named by heading line, since citation names it so.
##     Opening above first heading has none, so its first line names it.
##     Section that moved keeps its text, yet stamp reads parts in order, so move is change too.
##     Document that differs while no section does, as heading written twice can hide, names each
##         heading.
##     So changed document never passes.
##   Start hook prints these findings at start, resume and compaction (`hooks.nim`).
##
##   Cost: merging change of charter, process included, reddens every open pull request.
##     Each stays red until it merges base.
##     Architect chose that price of fresh reading over new step (#843).
##   Cost: check reads pull request time, never merge time. Branch green at ten can still
##     merge at five past after another lands. Window shrinks from days to minutes; only
##     merge queue closes it.
##   Cost: fork and each rules document at both ends cost two reads of git per document.
##     Reads happen only where base gained governing path.

{.experimental: "strictFuncs".}

import std/[os, sequtils, strutils, tables]
import ./[findings, markdown, plan, provenance, tree]


const PATH_STAMP = DIRECTORY_CHECKER & "/provenance.nim"
  ## Locate module of stamp, holding `RULES`, `SECTIONS_PROCESS` and digest beside checks of record.
  ##   Change of first three can move every stamp, so drift names each change of module beside
  ##       charter.


static:
  # Renamed module would leave drift naming nothing, so path is held to file beside this one.
  doAssert fileExists(currentSourcePath().parentDir / PATH_STAMP.extractFilename),
    "Module of stamp stands beside `base.nim`; got `" & PATH_STAMP & "`."


type Drift* = object  ## Define what base changed since branch forked, as drift reads it.
  fork*: string  ## Name merge base, abbreviated, as command that shows change names it.
  base*: string  ## Name ref branch is compared with, such as `origin/main`.
  gained*: seq[string]  ## List paths base changed since fork.
  rules_fork*: array[RULES.len, string]  ## Hold each `RULES` document at fork; empty where none.
  rules_base*: array[RULES.len, string]  ## Hold each `RULES` document at base; empty where none.


func isGoverning*(path: string): bool =
  ## Decide whether path is one drift names, i.e. charter document or code of stamp.
  path in RULES or path == PATH_STAMP


proc readDrift*(root, base: string): Drift =
  ## Read what base changed since branch forked: paths, then fork and each rules document.
  ##   Each rules document is read at both ends.
  ##   Fork and documents are read where one path governs, since drift reads them for nothing else.
  result = Drift(base: base, gained: pathsGained(root, base))
  if not result.gained.anyIt(it.isGoverning): return
  let fork = fieldsGit(root, ["merge-base", base, "HEAD"])[0].strip
  result.fork = fieldsGit(root, ["rev-parse", "--short", fork])[0].strip
  for k, rule in RULES:
    result.rules_fork[k] = textAt(root, fork, rule)
    result.rules_base[k] = textAt(root, base, rule)


func headingsChanged(fork, base: string): seq[string] =
  ## Name each `##` section that differs between document at fork and at base, by heading line.
  ##   Names come in order base holds them, then each heading base dropped, then each that moved.

  # Gather text of each heading at both ends; heading written twice joins its parts.
  var texts_fork, texts_base: OrderedTable[string, string]
  for part in fork.sections: texts_fork.mgetOrPut(part.heading, "").add part.text
  for part in base.sections: texts_base.mgetOrPut(part.heading, "").add part.text

  # Collect heading whose text differs or that one end lacks, then each that changed place.
  var changed: seq[string]
  for heading, text in texts_base:
    if heading notin texts_fork or texts_fork[heading] != text: changed.add heading
  for heading in texts_fork.keys:
    if heading notin texts_base: changed.add heading
  let
    kept_base = toSeq(texts_base.keys).filterIt(it in texts_fork)
    kept_fork = toSeq(texts_fork.keys).filterIt(it in texts_base)
  for i, heading in kept_base:
    if heading != kept_fork[i] and heading notin changed: changed.add heading
  if changed.len == 0 and fork != base:
    changed = toSeq(texts_base.keys).filterIt(it.len > 0)

  # Name opening, which has no heading, by its first line at either end.
  for heading in changed:
    result.add(if heading.len > 0: heading else: (texts_base[""] & texts_fork[""]).firstNonBlank)


func checkBase*(drift: Drift): seq[Finding] =
  ## Report each charter document base changed since branch forked.
  ##   Each report names each changed section, and command that shows change.
  ##   Then it reports code of stamp branch predates.
  for k, rule in RULES:
    if rule notin drift.gained: continue
    let changed = headingsChanged(drift.rules_fork[k], drift.rules_base[k])
    if changed.len == 0: continue
    let
      shown = "`git diff " & drift.fork & ".." & drift.base & " -- " & rule & "`"
      is_moved = textStamped(rule, drift.rules_fork[k]) != textStamped(rule, drift.rules_base[k])
      action =
        if is_moved: ", merge base, re-audit against each change, then re-stamp, as /sync says"
        else: ", then merge base, as /sync says; sections of process move no stamp"
    result.add finding(
      rule,
      0,
      Check.Drift,
      "Base changed sections since branch forked; got " &
        changed.mapIt("`" & it & "`").join(", ") & ".",
      help = "read " & shown & action,
    )
  if PATH_STAMP notin drift.gained: return
  result.add finding(
    "",
    0,
    Check.Drift,
    "Branch predates code of stamp on base, which can move every stamp; got `" & PATH_STAMP &
      "`.",
    help = "merge base, then check again, as /sync says",
  )
