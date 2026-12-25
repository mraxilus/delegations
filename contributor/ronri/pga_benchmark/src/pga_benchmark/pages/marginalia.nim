## Render marginalia tab of Proposals page: changes tried on library at pin, and notes in margin.
##   Changes are small edits, each tried at pin and shown with what its evaluation measured. Notes
##     are open questions and observations, each quoting lines of library it is about. Each note
##     is located where those lines stand at pin.
##   Larger explorations are proposals, in tab beside this one and on pages of their own.
##     Marginalia links them rather than restating them.
##
##   Cost: change without evaluation renders with chip saying so. `drive` refuses that state before
##     page is published, so reader never meets it.

{.experimental: "strictFuncs".}

import std/[json, strutils, tables]

import ../[changes, markdown, notes]
import ./[evaluation, shell, words]
from ../evaluations import RUNS_EVALUATION


type ChangeEvaluated* = object
  ## Define one change as marginalia shows it: name, change, and its evaluation where run.
  name*: string  ## Name change by file name under `changes/`, without extension.
  change*: Change  ## Hold edits and why.
  evaluation*: JsonNode  ## Hold evaluation document; nil where none was run.


func htmlMarginalia*(
  changes_evaluated: openArray[ChangeEvaluated];
  notes: Notes;
  files: Table[string, string];
  baselines: Table[string, JsonNode];
  spread: Spread;
): string =
  ## Render marginalia tab: changes with evaluations and spread, then notes under lead.
  ##   Lead's own title is dropped, since section heading names notes already.

  func htmlChange(change_evaluated: ChangeEvaluated): string =
    ## Render one change: title, chips, then why, edits and measurements on open.
    let
      change = change_evaluated.change
      summary = if change.why.len > 0: toData(renderBlock(change.why[0], 2)) else: ""
    result = "<details class=\"card\" id=\"change-" & escapeHtml(change_evaluated.name) &
        "\"><summary><h3>" & toData(renderInline(change.title)) & "</h3><div class=\"chips\">" &
        chipsVerdict(change_evaluated.evaluation, baselines, spread) & "</div>" & summary &
        "</summary>"
    if change.why.len > 1: result.add toData(renderBlocks(change.why[1 .. ^1], 2))
    result.add htmlEdits(change, files)
    if not change_evaluated.evaluation.isNil:
      let evaluation = change_evaluated.evaluation
      result.add tableFunctions(evaluation) & tableNan(evaluation) &
          tableTimes(evaluation, baselines, spread)
    result.add "</details>"

  func htmlNote(note: Note): string =
    ## Render one note: title, status, file and line at pin, quoted lines, body.
    let at = note.lineAt(files)
    result = "<article class=\"card note\"><h3>" & toData(renderInline(note.title)) &
        "</h3><p class=\"meta\">" & code(note.path & ":" & $at)
    if note.status.len > 0: result.add " " & chip(toData(note.status), "status")
    result.add "</p>" & renderFence(note.quote.splitLines, "nim", at) &
        toData(renderBlocks(note.body, 2)) & "</article>"

  result = "<p class=\"lead\">" & words(Message.MarginaliaLead) &
      "</p><section class=\"block\"><h2>" & words(Message.MarginaliaChanges) &
      "</h2><p class=\"note\">" &
      textSpread(spread.low, spread.high, spread.count, RUNS_EVALUATION) & "</p>"
  for change_evaluated in changes_evaluated: result.add htmlChange(change_evaluated)
  result.add "</section><section class=\"block\"><h2>" &
      words(Message.MarginaliaNotes) & "</h2>"
  var lead = notes.lead
  if lead.len > 0 and lead[0].kind == KindBlock.Heading and lead[0].level == 1: lead.delete(0)
  if lead.len > 0: result.add "<div class=\"prose\">" & toData(renderBlocks(lead, 2)) & "</div>"
  for note in notes.items: result.add htmlNote(note)
  result.add "</section>"
