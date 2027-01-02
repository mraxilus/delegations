## Read what transcript says about subagents, by model turn: calls, blocks, reports and items.
##   `hooks.nim` reads each turn through it (`parseTurn`, `checkAgent`).
##   `blocks.nim` of knower parses blocks this module reads, and imports it in place of `hooks.nim`.
##     So parse of blocks keeps one direction: hook imports knower, and knower reads types here.
##   Transcript is JSON lines (`toEntries`); line that parses as none is skipped.
##   Model turn ends where model stops, never at `user` entry (`turnsModel`).
##     So block checks read model turns.
##     Every other check of `stop` reads turn since message of person (`parseTurn`).
##   Block is heading line `## Prediction` or `## Reflection` of text item, outside fence
##       (`blocksText`).
##     It runs to heading of level 1 or 2, working line, or end of its item.
##   Report is hand-back of kind of `KINDS_REFLECTED`, as entry or queued, or result of its call in
##       foreground (`kindReportEntry`).
##   `Agent` call whose result has `is_error` and no `agentId` is skipped (7022770415).
##     Assumed: harness writes such result only for call that it rejects.
##     Probe Q5 gives its shape, and frozen copy of transcript holds no `Agent` result with
##         `is_error`.
##   Heading of sign-off and working line live here, since reflection counts above them alone in
##       last text of turn.
##     `hooks.nim` reads them here too, so each spelling stands once.
##
##   Cost: call that starts subagent and then fails is skipped too, where result has `is_error`
##       and no `agentId`.
##     It is skipped as rejected call is.

{.experimental: "strictFuncs".}

import std/[algorithm, json, options, sequtils, strutils]
import ./markdown


type  #  Define what transcript says of subagents: place of each item, calls, blocks and reports.
  Place* = object  ## Define where one item of transcript stands: its model turn, and its order.
    turn*: int  ## Locate model turn holding item, by index from 0.
    at*: int  ## Locate item by index in order of transcript, over items of every entry.

  Report* = object  ## Define one report that asks for reflection: where it stands, and its kind.
    place*: Place  ## Locate hand-back, or result of call in foreground.
    kind*: string  ## Name kind of subagent that reports, one of `KINDS_REFLECTED`.

  Subagent* = object  ## Define one `Agent` call of transcript, i.e. subagent it starts.
    kind*: string  ## Name kind by input `subagent_type`, such as `builder`.
    description*: string  ## Hold input `description`.
    id*: string  ## Hold id of tool use, which its result names.
    is_foreground*: bool
      ## Tell whether input `run_in_background` is false, so result can hold report.
    place*: Place  ## Locate call.
    model*: string
      ## Name model: `resolvedModel` of result of call, else input `model`; empty where neither
      ##   names one.
    effort*: string  ## Name effort by input `effort`; empty where call names none.
    agent*: string  ## Hold id of agent that launch notice gives, which its hand-back names.
    handback*: Option[Place]  ## Locate hand-back of subagent, where one arrived.

  Block* = object  ## Define one `## Prediction` or `## Reflection` block of assistant text.
    text*: string  ## Hold lines after heading, to end of block, each fenced line blanked.
    place*: Place  ## Locate text item holding block.
    is_counted*: bool
      ## Tell whether heading stands above first `## Sign-off` or working line of last text of
      ##   its turn, or in other text.
    uuid*: string  ## Hold `uuid` of entry holding block; empty where entry gives none.
    timestamp*: string  ## Hold `timestamp` of that entry, in ISO 8601; empty where it gives none.
    delegate*: string  ## Hold `sessionId` of that entry, which names delegate; empty where none.

  Subagents* = object  ## Define what transcript says about subagents, by model turn.
    turns*: int  ## Count model turns; last one is current.
    calls*: seq[Subagent]  ## List each `Agent` call, in order.
    predictions*: seq[Block]  ## List each `## Prediction` block, in order.
    reflections*: seq[Block]  ## List each `## Reflection` block, in order.
    reports*: seq[Report]  ## List each report that asks for reflection, in order.
    thinking*: seq[Place]  ## Locate each item of type `thinking` or `redacted_thinking`.
    texts*: seq[Place]  ## Locate each item of type `text`.

const  #  Spell headings, labels, tools and kinds that read of transcript matches.
  HEADING_SIGNOFF* = "## Sign-off"
    ## Open closing block, as its heading (GUIDE.md, Output contract).
  LABEL_WORKING* = "**Working:**"  ## Open line closing turn that ends while work runs.
  TOOL_AGENT* = "Agent"  ## Name tool that starts subagent.
  TOOL_SEND_MESSAGE* = "send_message"  ## Name tool that sends message to other session.
  REASON_TOOL* = "tool_use"
    ## Name stop reason of message that ends in tool call; every other one ends model turn.
  TYPES_THINKING = ["thinking", "redacted_thinking"]  ## List types of item that hold thinking.
  HEADING_PREDICTION* = "## Prediction"  ## Open block that predicts subagent, as its heading.
  HEADING_REFLECTION* = "## Reflection"
    ## Open block that answers report of subagent, as its heading.
  KIND_CRITIC* = "critic"  ## Name kind that checks report of other subagent.
  KINDS_REFLECTED = [KIND_CRITIC, "reviewer", "researcher", "surveyor", "driver"]
    ## List kinds whose report asks for reflection right after it (D1 b of #1117).
    ##   Builder, investigator and measurer reflect after their critic.
  KIND_PEER = "peer"  ## Name kind `origin.kind` of entry gives hand-back of subagent.
  TYPE_QUEUED* = "queued_command"
    ## Name type of attachment that hand-back queued inside turn takes.
  STATUS_LAUNCHED = "async_launched"
    ## Name status of result of `Agent` call that runs in background: launch notice, and no report.


func turnsModel*(entries: openArray[JsonNode]): seq[int] =
  ## Read index of model turn of each entry, from 0.
  ##   Model turn ends at assistant entry whose `stop_reason` is string other than `tool_use`.
  ##     Harness writes each item of message as entry of its own, each with reason of message.
  ##     So turn ends at last entry of its message, by `message.id`.
  ##     Entry with no id is message of its own.
  ##   `user` entry of text opens no model turn.
  ##     Harness writes skill body, summary of compaction and notice of restart inside one.
  ##     Model turn ends only where model stops.
  ##   End of last message closes current turn and opens none, so entries after it stay there.
  ##   Entry with no `stop_reason` ends no turn.
  ##     Harness that streams writes none before its message ends (assumed).
  ##     Its last entry still ends turn.
  var
    ends: seq[int]
    pending = -1  # Entry that ends turn, unless next assistant entry continues its message.
    id_pending = ""
  for i, e in entries:
    if e{"type"}.getStr != "assistant": continue
    let id = e{"message", "id"}.getStr
    if pending >= 0 and (id.len == 0 or id != id_pending): ends.add pending
    pending = -1
    let reason = e{"message", "stop_reason"}
    if reason != nil and reason.kind == JString and reason.getStr != REASON_TOOL:
      (pending, id_pending) = (i, id)
  var turn = 0
  for i in 0 ..< entries.len:
    result.add turn
    if turn < ends.len and ends[turn] == i: inc turn


func isHeadingTop(line: string): bool =
  ## Decide whether line is heading of level 1 or 2, after indent.
  let level = line.strip(trailing = false).levelHeading
  level.isSome and level.get <= 2


func isLineWorking(line: string): bool =
  ## Decide whether line is working line for blocks: label opening it, after strip.
  ##   Block ends at it, and reflection counts only above first one of last text of turn.
  ##     So one read serves both.
  line.strip.startsWith(LABEL_WORKING)


func blocksText(lines: openArray[string], heading: string): seq[tuple[line: int, text: string]] =
  ## Read each block of text item that opens with heading line, from lines with fences blanked:
  ##   line of heading, and text after it to next heading of level 1 or 2, working line, or end.
  for i, line in lines:
    if line.strip != heading: continue
    var stop = i + 1
    while stop < lines.len and not lines[stop].isHeadingTop and not lines[stop].isLineWorking:
      inc stop
    result.add (line: i, text: lines.toOpenArray(i + 1, stop - 1).join("\n"))


func kindReport(origin: JsonNode): string =
  ## Read kind that origin of entry names as hand-back that asks for reflection.
  ##   Such origin has kind `peer` and name of `KINDS_REFLECTED`.
  ##   Kind is empty for any other origin.
  let name = origin{"name"}.getStr
  if origin{"kind"}.getStr == KIND_PEER and name in KINDS_REFLECTED: name else: ""


func kindReportEntry(
  entries: openArray[JsonNode], i: int; calls: openArray[Subagent]
): string =
  ## Read kind of subagent whose report entry `i` is, where its kind asks for reflection.
  ##   `KINDS_REFLECTED` names such kinds.
  ##   Report is one of these:
  ##     Hand-back as `user` entry.
  ##     Hand-back queued inside turn as attachment `queued_command`.
  ##     Result of call in foreground.
  ##   Kind is empty where entry is no such report.
  ##   Result with status `async_launched` is launch notice.
  ##     Result whose `agentId` sends later hand-back points at that one.
  ##     So neither is report.
  let e = entries[i]
  case e{"type"}.getStr
  of "attachment":
    if e{"attachment", "type"}.getStr != TYPE_QUEUED: return ""
    return e{"attachment", "origin"}.kindReport
  of "user": discard
  else: return ""
  if e{"origin", "handback"}.getBool and e{"origin"}.kindReport.len > 0:
    return e{"origin"}.kindReport
  let tool = e{"toolUseResult"}
  if tool{"status"}.getStr == STATUS_LAUNCHED: return ""
  var kind = ""  # Kind of call in foreground whose result entry holds.
  for item in e{"message", "content"}.getElems:
    let id = item{"tool_use_id"}.getStr
    if item{"type"}.getStr != "tool_result" or id.len == 0: continue
    for call in calls:
      if call.id == id and call.kind in KINDS_REFLECTED and call.is_foreground: kind = call.kind
  if kind.len == 0: return ""

  # Read later hand-back of same agent, which result points at.
  let agent = tool{"agentId"}.getStr
  for later in entries.toOpenArray(i + 1, entries.high):
    let origin =
      if later{"type"}.getStr == "attachment": later{"attachment", "origin"} else: later{"origin"}
    if agent.len > 0 and origin{"kind"}.getStr == KIND_PEER and origin{"from"}.getStr == agent:
      return ""
  kind


func usesRejected(e: JsonNode): seq[string] =
  ## Read id of each tool use whose result entry gives as rejected by harness.
  ##   Such result is item `tool_result` whose `is_error` is true, in `user` entry.
  ##     `toolUseResult` of that entry names no `agentId`, so no subagent started (7022770415).
  ##   Call that launched names its agent, so entry that names one rejects none.
  ##     Call keeps its effect (7022770415).
  if e{"type"}.getStr != "user" or e{"toolUseResult", "agentId"}.getStr.len > 0: return
  for item in e{"message", "content"}.getElems:
    let id = item{"tool_use_id"}.getStr
    if item{"type"}.getStr == "tool_result" and item{"is_error"}.getBool and id.len > 0:
      result.add id


func toSubagents*(entries: openArray[JsonNode]): Subagents =
  ## Read each `Agent` call, block, report, thinking and text of transcript, in order,
  ##   with model turn of each.
  ##   Fence reads over joined text of each entry, as `parseTurn` joins it.
  ##     So fence crossing two items reads right.
  ##     Each item still ends its own block.
  ##     Fence is `fencedOut`'s, so tilde fence and indented code are text.
  ##   Call whose result gives it as rejected (`usesRejected`) drops out before that entry is
  ##       read as report.
  ##     So it takes no block, ends no turns, and asks for no block.
  ##     Its result is no report (7022770415).
  let turns = entries.turnsModel
  result.turns = (if turns.len == 0: 1 else: turns[^1] + 1)

  # Read entry of last assistant text of each turn.
  #   Its first sign-off or working line ends reflections that count.
  var texts_last = newSeqWith(result.turns, -1)
  for i, e in entries:
    if e{"type"}.getStr == "assistant" and
        e{"message", "content"}.getElems.anyIt(it{"type"}.getStr == "text"):
      texts_last[turns[i]] = i

  var at = 0
  for i, e in entries:
    let turn = turns[i]
    if e{"type"}.getStr != "assistant":
      let rejected = e.usesRejected
      if rejected.len > 0: result.calls.keepItIf(it.id notin rejected)
      let kind = entries.kindReportEntry(i, result.calls)
      if kind.len > 0: result.reports.add Report(place: Place(turn: turn, at: at), kind: kind)
      # Result names model harness ran subagent on, and agent whose hand-back names it as `from`.
      #   Model it names replaces model input asked for.
      let
        model = e{"toolUseResult", "resolvedModel"}.getStr
        agent = e{"toolUseResult", "agentId"}.getStr
      if model.len > 0 or agent.len > 0:
        for item in e{"message", "content"}.getElems:
          for call in result.calls.mitems:
            if call.id.len == 0 or item{"tool_use_id"}.getStr != call.id: continue
            if model.len > 0: call.model = model
            if agent.len > 0: call.agent = agent
      # Hand-back, as entry or queued inside turn, ends wait of call of its agent.
      let origin =
        if e{"type"}.getStr == "attachment": e{"attachment", "origin"} else: e{"origin"}
      if origin{"kind"}.getStr == KIND_PEER and origin{"from"}.getStr.len > 0:
        for call in result.calls.mitems:
          if call.agent == origin{"from"}.getStr and call.handback.isNone:
            call.handback = some(Place(turn: turn, at: at))
      inc at
      continue
    let items = e{"message", "content"}.getElems

    # Blank fenced lines of joined text, then read each item over its own lines.
    var pieces: seq[seq[string]]
    for item in items:
      pieces.add(if item{"type"}.getStr == "text": item{"text"}.getStr.splitLines else: @[])
    let shown = pieces.concat.join("\n").fencedOut.splitLines
    var cut = shown.len  # First line of sign-off or working line, in last text of turn alone.
    if i == texts_last[turn]:
      for j, line in shown:
        if line.strip == HEADING_SIGNOFF or line.isLineWorking:
          cut = j
          break
    var line = 0  # First line of item in `shown`.
    for k, item in items:
      let place = Place(turn: turn, at: at)
      inc at
      case item{"type"}.getStr
      of "text":
        result.texts.add place
        let stop = line + pieces[k].len
        for found in blocksText(shown.toOpenArray(line, stop - 1), HEADING_PREDICTION):
          result.predictions.add Block(
            text: found.text, place: place, is_counted: true, uuid: e{"uuid"}.getStr,
            timestamp: e{"timestamp"}.getStr, delegate: e{"sessionId"}.getStr,
          )
        for found in blocksText(shown.toOpenArray(line, stop - 1), HEADING_REFLECTION):
          result.reflections.add Block(
            text: found.text, place: place, is_counted: line + found.line < cut,
            uuid: e{"uuid"}.getStr, timestamp: e{"timestamp"}.getStr,
            delegate: e{"sessionId"}.getStr,
          )
        line = stop
      of TYPES_THINKING[0], TYPES_THINKING[1]: result.thinking.add place
      of "tool_use":
        if item{"name"}.getStr != TOOL_AGENT: continue
        let background = item{"input", "run_in_background"}
        result.calls.add Subagent(
          kind: item{"input", "subagent_type"}.getStr,
          description: item{"input", "description"}.getStr,
          id: item{"id"}.getStr,
          is_foreground: background != nil and background.kind == JBool and not background.getBool,
          place: place,
          model: item{"input", "model"}.getStr,
          effort: item{"input", "effort"}.getStr,
        )
      else: discard


func linesHolding*(text: string; marks: openArray[string]): seq[string] =
  ## Read each line of text that holds one of marks, in order, and each one once.
  var found: seq[(int, int)]  # First and last index of each line.
  for mark in marks:
    var at = text.find(mark)
    while at >= 0:
      let stop = text.find('\n', at)
      found.add (text.rfind('\n', 0, at) + 1, if stop < 0: text.high else: stop - 1)
      at = if stop < 0: -1 else: text.find(mark, stop)
  found.sorted.deduplicate(isSorted = true).mapIt(text[it[0]..it[1]])


proc toEntries*(transcript: string): seq[JsonNode] =
  ## Read each entry of transcript, which is JSON lines; line that parses as none is skipped.
  for line in transcript.splitLines:
    if line.strip.len == 0: continue
    try: result.add line.parseJson
    except JsonParsingError, ValueError: discard
