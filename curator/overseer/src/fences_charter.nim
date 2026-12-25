## Hold each fence of Nim in charter to checks of Nim source (`D2 a` of #1192).
##   Each finding names line of document that fence stands on.
##   Delegate copies example of charter, so fault in fence spreads to each copy.
##   Fence opening ```` ```nim ```` reads as module. Fence marked `body`, as ```` ```nim body ````,
##       reads inside routine (`D1 a` of #1192).
##     Wrapper of signature, doc and blank line stands before it, and finding on wrapper drops.
##     Body indents each line two spaces past its fence, as inside routine.
##       So each line and column checked is one reader sees.
##   Rejected: indent that check adds to body.
##     It moves each column, and pushes full line past limit of X.1.
##   Fence indented, as inside item of list, has its indent cut from each line it holds.
##     CommonMark reads it so, and each column found takes it back.
##   Line of `...` alone stands for code fence leaves out, and reads as `discard` (`D1 a`).
##   Rule of whole module (`RULES_MODULE`) skips each fence, since fence is excerpt of module.
##   Mark other than `body` is finding, so mark spelled wrongly never reads body as module.
##
##   Cost: finding of body that rule reports at line of routine drops with wrapper.
##   Cost: checks of overseer alone, as acronyms, read no fence; checks here are those of knoller.
##   Cost: fence takes X.9 through `checkFormatting` of knoller.
##     Static pass runs it on no module yet (`form.nim`).
##     So example of charter meets rule before code that copies it.
##   Cost: fence of Nim outside charter, as in change of project, stays unread.
##     Ruling covers charter alone, and such fence may show code before change on purpose.

{.experimental: "strictFuncs".}

import std/strutils
import ../../knoller/src/knoller
import ./[checks, findings]


type Fence = object  ## Define one fence of Nim in document.
  line: int  ## Locate line opening fence, one-based.
  indent: int  ## Count spaces before backticks opening fence.
  mark: string  ## Hold words after language; empty where fence reads as module.
  lines: seq[string]  ## Hold each line between opening and closing, less spaces cut.
  spaces_cut: seq[int]  ## Count spaces cut from each line, at most `indent`.

const  #  Name marks of fence, wrapper of body, and rules no fence holds.
  BACKTICKS_FENCE = "```"  ## Open and close fence of code, as `markdown.nim` reads it.
  LANGUAGE = "nim"  ## Name language of fence check reads.
  MARK_BODY = "body"  ## Mark fence holding body of routine.
  INDENT_BODY = "  "  ## Open each line of body, as inside routine.
  WRAPPER = ["proc fence() =", INDENT_BODY & "## Run body of fence.", ""]
    ## Wrap body in routine: signature, its doc on next line, then blank line, as before helper.
  LINE_OMITTED = "..."  ## Stand alone on line for code example leaves out.
  STATEMENT_OMITTED = "discard"  ## Read line of `...` as statement doing nothing.
  RULES_MODULE = {Rule.StrictFuncs}
    ## Name rules of whole module, which excerpt never holds: pragma stands before imports.


func spacesLeading(line: string): int =
  ## Count spaces opening line.
  while result < line.len and line[result] == ' ': inc result


func fences(markdown: string): seq[Fence] =
  ## Read each fence of Nim in document, with its mark and its lines.
  ##   Fence opens at line holding three backticks after optional indent.
  ##   Next such line closes it, as `fencedOut` of `markdown.nim` reads it.
  ##   Fence left open runs to end.
  let lines = markdown.strip(leading = false, chars = Newlines).splitLines
  var
    is_inside = false
    is_nim = false
  for i, line in lines:
    if line.strip.startsWith(BACKTICKS_FENCE):
      is_inside = not is_inside
      if not is_inside: continue
      let words = line.strip[BACKTICKS_FENCE.len .. ^1].splitWhitespace
      is_nim = words.len > 0 and words[0] == LANGUAGE
      if is_nim:
        result.add Fence(line: i + 1, indent: line.spacesLeading, mark: words[1 .. ^1].join(" "))
    elif is_inside and is_nim:
      let cut = min(result[^1].indent, line.spacesLeading)
      result[^1].lines.add line[cut .. ^1]
      result[^1].spaces_cut.add cut


func toSource(fence: Fence): string =
  ## Read fence as source checks read: wrapper before body, and `discard` for line of `...`.
  if fence.mark == MARK_BODY: result = WRAPPER.join("\n") & "\n"
  for line in fence.lines:
    result.add(
      if line.strip == LINE_OMITTED: line.replace(LINE_OMITTED, STATEMENT_OMITTED) else: line
    )
    result.add '\n'


func checkFencesCharter*(path, markdown: string): seq[Finding] =
  ## Report each finding of checks of Nim source in fences of document, at its line there.
  for fence in markdown.fences:
    let is_body = fence.mark == MARK_BODY

    # Report mark no reader knows, rather than read body as module.
    if fence.mark.len > 0 and not is_body:
      result.add finding(
        path,
        fence.line,
        Check.FenceCharter,
        "Fence of Nim takes mark `" & MARK_BODY & "` alone; got `" & fence.mark & "`.",
      )
      continue

    # Report line of body standing outside routine it is read in.
    if is_body:
      for i, line in fence.lines:
        if line.strip.len > 0 and not line.startsWith(INDENT_BODY):
          result.add finding(
            path,
            fence.line + 1 + i,
            Check.FenceCharter,
            "Line of body fence indents two spaces, as inside routine; got `" & line & "`.",
          )

    # Move each report onto line and column of document, dropping rules of module and wrapper.
    let offset = if is_body: WRAPPER.len else: 0
    var reports: seq[Report]
    for report in checkSource(path, fence.toSource, Dialect.Module):
      if report.rule in RULES_MODULE or report.line in 1..offset: continue
      let line_fence = report.line - offset
      var moved = report
      moved.line = fence.line + max(line_fence, 0)
      if report.column > 0 and line_fence in 1..fence.spaces_cut.len:
        moved.column += fence.spaces_cut[line_fence-1]
      reports.add moved
    result.add reports.toFindings
