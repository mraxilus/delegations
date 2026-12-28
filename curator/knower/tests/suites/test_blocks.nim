## Replicate blocks of subagents: prediction before each call, reflection after each report.
##   Suite holds each claim of block, each quote of reflection, and each value of their cells.
##   Transcript reads through `toSubagents`, as `parseTurn` of `hooks.nim` reads it at stop.

{.experimental: "strictFuncs".}

import std/[algorithm, json, options, os, sequtils, strutils, tempfiles, unittest]
import ../../../overseer/src/[findings, markdown, transcripts]
import ../../../overseer/tests/suites/[fixtures, fixtures_transcripts]
import ../../src/knower/blocks
import ./fixtures_blocks


const  #  Hold reflection, refusals, rows and headers that suite writes blocks with.
  REFLECTION = """
## Reflection

**Subagent:** builder of the block check, 160,000 tokens and $2.10 at list price, 57 calls.
**Critic:** 50,000 tokens and $0.70, 20 calls, 6 min.

| # | State | % | Judgement | Result | Cause |
| --- | --- | --- | --- | --- | --- |
| 1 | ✅ | 70% | The race to save one shared key leads the findings. | it leads, as high | |
| 2 | 🚫 | 60% | Each finding names its `file:line`. | one does not | the delegate read less |
"""
    ## Hold block that answers report of critic, and quotes both judgements of `PREDICTION`.
    ##   Its miss gives its cause under `Cause` (#1216), and its hit, at 70%, needs none.
  REFUSAL_NO_TABLE = "reflection holds table of claims: table whose header holds `#`, " &
    "`Judgement` or `Estimate @ 90%`, in form of judgements or estimates (GUIDE.md, Prediction, " &
    "critic and reflection)"
    ## Hold finding of reflection with no table of claims.
  REFUSAL_OUTCOME = "cell under `Result` of estimate marked ✅ or 🚫 opens with its value in unit " &
    "of its cells: `$` for cost, `s`, `min` or `h` after space for time, bare number for tokens " &
    "or count (GUIDE.md, Prediction, critic and reflection); got `"
    ## Open finding of result of estimate of table that reads no value in unit of its cells.
  REFUSAL_RANGE = "estimate names its 5th and 95th percentiles in its text as range, as " &
    "`100k to 300k` or `5 to 30 min`, each equal to its cell, in place of its 50th (GUIDE.md, " &
    "Prediction, critic and reflection); got `"
    ## Open finding of estimate whose text names no range of its cells (`D1 a` of #1175).
  REFUSAL_ARROW = "result of estimate marked ✅ lies from its 5th to its 95th percentile and " &
    "takes no arrow, and one marked 🚫 takes `↑` right after its value above its 95th, or `↓` " &
    "below its 5th, and no other arrow (GUIDE.md, Prediction, critic and reflection); got `"
    ## Open finding of result of estimate whose state or arrow differs from its side (`D2 b`
    ##   of #1175).
  REFUSAL_OPEN = "row of reflection marked ⬜ holds no cause under `Cause` and no arrow under " &
    "`Result`, as its claim waits on later event, and miss takes 🚫 (GUIDE.md, Prediction, " &
    "critic and reflection); got `"
    ## Open finding of row marked ⬜ that holds cause or arrow, as claim with result does (#1425).
  REFUSAL_CAP = "block holds at most 5 judgements and 5 estimates, with tokens, cost and time " &
    "of its subagent among estimates (GUIDE.md, Prediction, critic and reflection); got `"
    ## Open finding of block over its cap of claims (`D1 b` of #1413).
  REFUSAL_FLOOR = "block closes its estimates by number with tokens, cost and time of its " &
    "subagent, in that order, and holds at least 2 claims beside them, each judgement or " &
    "estimate (GUIDE.md, Prediction, critic and reflection); got `"
    ## Open finding of block under its floor of claims (`D2 c`, `D6 a` of #1413).
  REFUSAL_SOLE = "block gives tokens and cost in one estimate each, those of its subagent, and " &
    "each other quantity as count, or as time where it is claim about performance (GUIDE.md, " &
    "Prediction, critic and reflection); got `"
    ## Open finding of block with second estimate of tokens or of cost (`D4 a` of #1413).
  HINT_INSIDE = ", and block in turn of call, which is no evidence: block stands in earlier turn"
    ## Quote hint of refusal where block stands in turn of call, before it.
  ROWS_NUMBERS = ["| The builder uses 1M to 4M tokens. | 1M | 2M | 4M | The line. |",
    "| The builder costs $1.00 to $4.00. | $1.00 | $2.00 | $4.00 | The line. |",
    "| The builder takes 10 to 40 min. | 10 min | 20 min | 40 min | The line. |"]
    ## List row of each of three numbers of builder past its `#`: tokens, cost, then time.
  HEADER_ESTIMATES = "| # | Estimate @ 90% | 5th | 50th | 95th | Resolution criterion |\n" &
    "| --- | --- | ---: | ---: | ---: | --- |\n"
    ## Open table of estimates with its header and rule, as `GUIDE.md` gives it.
  HEADER_JUDGEMENTS = "| # | % | Form | Judgement | Resolution criterion |\n" &
    "| --- | --- | --- | --- | --- |\n"
    ## Open table of judgements with its header and rule, as `GUIDE.md` gives it.


func lineHandback(name: string, agent = "a1", is_handback = true): string =
  ## Write transcript line of hand-back of subagent of kind name.
  ##   Line stands as harness writes report of subagent that ran in background.
  $(%*{"type": "user", "isMeta": true, "origin": {
    "kind": "peer", "from": agent, "name": name, "handback": is_handback,
  }, "message": {"content": "[Subagent hand-back] Report."}}) & "\n"


func linesForeground(kind, background, status: string; agent = "a1"): string =
  ## Write transcript lines of `Agent` call of kind, and its result of status.
  ##   Input `run_in_background` of call is background, `true` or `false`, or absent where empty.
  var input = %*{"subagent_type": kind, "description": "Check it", "prompt": "Check."}
  if background.len > 0: input["run_in_background"] = %(background == "true")
  let
    call = %*{"type": "assistant", "message": {"content": [{
      "type": "tool_use", "id": "toolu_f" & kind, "name": "Agent", "input": input,
    }], "stop_reason": "tool_use"}}
    answer = %*{"type": "user", "message": {"content": [{
      "type": "tool_result", "tool_use_id": "toolu_f" & kind, "content": "Report.",
    }]}, "toolUseResult": {"status": status, "agentId": agent}}
  $call & "\n" & $answer & "\n"


proc rulesHeld(transcript: string, kinds: openArray[string] = KINDS): seq[string] =
  ## Read id of each finding `checkBlocks` gives transcript at stop, for kinds.
  transcript.toEntries.toSubagents.checkBlocks(kinds).mapIt(it.rule)


func claimed(text, claim: string): string =
  ## Write block that holds text, then one judgement of claim.
  ##   Stop holds its other claims in turn of block alone, so later turn reads it as it is.
  "## Prediction\n\n" & text & "\n\n" & HEADER_JUDGEMENTS & "| 1 | 70% | other | " & claim &
    " | The report. |\n"


func quoting(claims: varargs[string]): string =
  ## Write reflection whose rows each mark claim 1 of its block as hit, and quote one of claims.
  "## Reflection\n\n| # | State | % | Judgement | Result |\n| --- | --- | --- | --- | --- |\n" &
    claims.mapIt("| 1 | ✅ | 70% | " & it & " | it holds |\n").join


func refusalRow(number, text: string): string =
  ## Write finding of row of reflection that quotes no claim of block call took.
  "row of table of judgements or estimates of reflection names claim of `## Prediction` block " &
    "that call took by its number under `#`, and quotes that claim whole, or holds " &
    "`No prediction` (GUIDE.md, Prediction, critic and reflection); got `" & number & "` and `" &
    text & "`"


func hintNamed(named: string): string =
  ## Write hint that block of turns call looks back over names other kind or none.
  ##   Rule of 7017187857 on #969 states it so.
  ##   Named is kind in backticks, or `no kind`.
  ", and block of such turn names " & named & ": block serves only call of kind that first " &
    "word of its `**Subagent:**` line names"


func hintCut(kind: string): string =
  ## Write hint that subagent started between latest block of kind and call (#2002).
  ", and subagent started in turn of latest `" & kind & "` block or after it, so that block is " &
    "no evidence: block takes turn of its own, after last start"


proc heldReflection(prediction, reflection: string): seq[string] =
  ## Read findings `checkBlocks` gives reflection after report of critic.
  ##   There call of `builder` took block prediction of turn of its own.
  blocksHeld(lineUser("Build it.", "human") & lineSaid(prediction) &
    lineUser("<task-notification>timer</task-notification>", "task-notification") &
    linesAgent("builder") & lineSaid("Started.") & lineHandback("builder", "abuilder") &
    linesAgent("critic") & lineSaid("The critic runs.") & lineHandback("critic") &
    lineSaid(reflection))


func fixed(reflection: string): string =
  ## Write reflection with each part of claim of `QUOTES_PART` as whole claim.
  result = reflection
  for (part, whole) in QUOTES_PART: result = result.replace(part, whole)


func cause(state: string): string =
  ## Give cause of row marked `state`: none where its claim waits (`RULE_OPEN`), else one.
  if state.startsWith(MARKER_WAITING): "" else: "It ran long."


func dropCause(line, state: string): string =
  ## Drop cause of row, its last cell, where `state` marks claim that waits (`RULE_OPEN`).
  if not state.startsWith(MARKER_WAITING): return line
  line[0 .. line[0 .. ^2].rfind('|')] & " |"


func unitEstimate(text: string, cells: array[3, string]): UnitNumber =
  ## Read unit of estimate of text with cells, as hook reads it; count where it reads none.
  let read = (HEADER_ESTIMATES & "| 1 | " & text & " | " & cells.join(" | ") &
    " | The line. |\n").forecasts
  if read.len > 0 and read[0].estimate.isSome: read[0].estimate.get.unit else: UnitNumber.Count


func numberEstimate(text: string, cells: array[3, string]): int =
  ## Give number of claim under test of block that `blockEstimate` writes for text with cells.
  ##   Estimate of cost takes 2, after number of tokens, as numbers close estimates by number.
  ##   Each other estimate takes 1.
  if unitEstimate(text, cells) == UnitNumber.Cost: 2 else: 1


func blockEstimate(text: string, cells: array[3, string]): string =
  ## Write block whose claim under test holds text with cells, each claim with its criterion.
  ##   Numbers of builder close estimates by number, as tokens, cost and time (`D6 a` of #1413).
  ##     Estimate of tokens or of cost takes place of number of its unit, as second is refused.
  ##       So estimate of cost takes 2 (`numberEstimate`).
  ##     Each other estimate stands first, as claim about performance may.
  ##   Judgements follow, to 5 claims.
  ##     So block meets its floor of claims (`D2 c`), and takes findings of claim under test alone.
  const units_rows = [UnitNumber.Tokens, UnitNumber.Cost, UnitNumber.Time]  # Unit of each row.

  # Write row of claim under test past its number, and find its place.
  #   It stands in place of number of its unit, else first.
  let
    row_tested = " | " & text & " | " & cells.join(" | ") & " | The line. |\n"
    unit = unitEstimate(text, cells)
    is_replacing = unit in {UnitNumber.Tokens, UnitNumber.Cost}

  # Write estimates down rows, each under next number.
  result = "## Prediction\n\n**Subagent:** builder of the fix, fresh context.\n\n" &
    "**Estimates.** Claim under test, then numbers.\n\n" & HEADER_ESTIMATES
  var number = 0
  if not is_replacing:
    inc number
    result.add "| " & $number & row_tested
  for k, row in ROWS_NUMBERS:
    inc number
    if is_replacing and units_rows[k] == unit: result.add "| " & $number & row_tested
    else: result.add "| " & $number & " " & row & "\n"

  # Write judgements to 5 claims, each with its criterion.
  result.add "\n**Judgements.** Claims beside numbers.\n\n" & HEADER_JUDGEMENTS
  while number < 5:
    inc number
    result.add "| " & $number & " | 70% | other | The fix holds part " & $number &
      ". | The line. |\n"


func isNear(value, expected: float): bool =
  ## Decide whether value lies within one part in `10^12` of expected one, or of one near zero.
  abs(value - expected) <= 1e-12 * max(1.0, abs(expected))


func tableColumns(
  text, header: string, columns: openArray[int], names: openArray[string] = []
): string =
  ## Write text whose table that line header opens holds its columns of indices given.
  ##   They stand in that order, each cell with them.
  ##   Header holds names in their place where given.
  ##   Row that ends before column takes empty cell there, as hook reads it.
  var lines = text.split('\n')
  let start = lines.find(header)
  doAssert start >= 0, header
  var k = start
  while k < lines.len and lines[k].startsWith("|"):
    let cells = lines[k][1 ..< ^1].split('|').mapIt(it.strip)
    lines[k] = "| " & (if k == start and names.len > 0: @names
      else: columns.mapIt(if it < cells.len: cells[it] else: "")).join(" | ") & " |"
    inc k
  lines.join("\n")



suite "Blocks":
  test "call of kind takes block of model turn before its own, which starts no subagent (#962)":
    # Ruling 6980006567: prediction is last message of turn of its own.
    #   Timer wakes delegate, and next turn starts subagent.
    #   `D2 a` of 6982373798: block serves only from turn that starts no subagent.
    #   D1 c of #969 replaces its limit to next turn (test below).
    let
      asked = lineUser("Build the check.", "human")
      read = lineSaid("Read.")
      wake = lineUser("<task-notification>timer</task-notification>", "task-notification")
      started = lineSaid("Started.")
    check blocksHeld(asked & lineSaid(PREDICTION) & wake & linesAgent("builder") & started)
      .len == 0

    # Missing prediction names call, and asks for no block (6979936148).
    let missing = blocksHeld(asked & read & wake & linesAgent("builder", "Build it") & started)
    check missing.len == 1 and missing[0].endsWith("got none for `builder` call `Build it`")

    # Block in turn of call, and block in thinking, each add their hint (`D3 a` of 6982373798).
    for before in [asked, asked & read & wake]:
      let inside = blocksHeld(before & lineSaid(PREDICTION, "tool_use") & linesAgent("builder") &
        started)
      check inside.len == 1 and inside[0].endsWith("block stands in earlier turn")
      check rulesHeld(before & lineSaid(PREDICTION, "tool_use") & linesAgent("builder") &
        started) == @["koch.prediction"]
    for kind in ["thinking", "redacted_thinking"]:
      let thought = blocksHeld(asked & read & wake & lineThought(kind) & linesAgent("builder") &
        started)
      check thought.len == 1 and thought[0].endsWith("reaches neither chat nor hook")
    check blocksHeld(asked & read & wake & lineThought() & lineSaid("Now.", "tool_use") &
      linesAgent("builder") & started).allIt("thinking" notin it)  # text before call

    # Block or thinking after call, in its turn, adds no hint.
    #   It adds none since each hint reads what stands before call.
    for after in [lineSaid(PREDICTION, "tool_use"), lineThought()]:
      let late = blocksHeld(asked & read & wake & linesAgent("builder") & after & started)
      check late == @["call of subagent of kind takes `## Prediction` block of model turn before " &
        "its own, and after each earlier turn that starts subagent (GUIDE.md, Prediction, " &
        "critic and reflection); got none for `builder` call `Do the work`"]

    # Block in turn that starts subagent of any type is no evidence, though it names kind of call.
    #   Block two turns back is, since D1 c of #969 (test below).
    check blocksHeld(asked & lineSaid(PREDICTION) & wake & lineSaid("Waiting.") & wake &
      linesAgent("builder") & started).len == 0
    for kind in ["web-fetch", "builder"]:
      check blocksHeld(asked & linesAgent(kind) & lineSaid(predicting("reviewer")) & wake &
        linesAgent("reviewer") & started).anyIt("`reviewer`" in it)

    # One block serves one call, earliest call of its kind first.
    #   Call of other kind takes block that names its kind.
    #   Exempt call takes only block of its own kind (7017187857).
    let two = blocksHeld(asked & lineSaid(PREDICTION) & wake & linesAgent("builder") &
      linesAgent("reviewer") & started)
    check two.len == 1 and "`reviewer`" in two[0]
    check blocksHeld(asked & lineSaid(PREDICTION) & wake & linesAgent("builder", "First") &
      linesAgent("builder", "Second") & started) == @[refusalCall("builder", "Second")]
    check blocksHeld(asked & lineSaid(PREDICTION & "\n" & predicting("reviewer")) & wake &
      linesAgent("builder") & linesAgent("reviewer") & started).len == 0
    check blocksHeld(asked & lineSaid(PREDICTION) & wake & linesAgent("critic") &
      linesAgent("builder") & started).len == 0

    # Each call takes earliest free block of turn before.
    #   Of n blocks and m calls, blocks after first m are taken by no call.
    #   So cell that quotes one of them is finding, in text of D5 b of #969.
    for n in 1 .. 3:
      for m in 1 .. n:
        var blocks, claims: seq[string]
        for b in 1 .. n:
          claims.add "Claim " & $b & " holds."
          blocks.add claimed("**Subagent:** builder of claim " & $b & ".", claims[^1])
        let found = blocksHeld(asked & lineSaid(blocks.join("\n\n")) & wake &
          linesAgent("builder").repeat(m) & started & lineHandback("builder", "abuilder") &
          linesAgent("critic") & lineSaid("The critic runs.") & lineHandback("critic") &
          lineSaid(quoting(claims)))
        check found == claims[m .. ^1].mapIt(refusalRow("1", it))

    # Kind `critic` is exempt, named here and not read from code; each other kind is held.
    check blocksHeld(asked & read & wake & linesAgent("critic") & started).len == 0
    for kind in ["builder", "reviewer"]:
      check blocksHeld(asked & read & wake & linesAgent(kind) & started).len == 1

    # Each other kind of this repository is held, so no kind joins exempt kinds in silence.
    #   Critic of fixes on #962 found that for `surveyor`.
    let repository = readKinds(currentSourcePath().parentDir / "../../../..")
    var held = 0
    for kind in repository:
      if kind != "critic":
        check blocksHeld(asked & read & wake & linesAgent(kind) & started, repository).len == 1
        inc held
    check held >= 1  # loop holds at least one kind

    # Type no template names is tool use; with no folder, no type is kind.
    #   `resolver` is such type, since `D1 a` of #1549 took its template.
    for kind in ["general-purpose", "web-fetch", "Explore", "resolver"]:
      check blocksHeld(asked & read & wake & linesAgent(kind) & started).len == 0
    check blocksHeld(asked & read & wake & linesAgent("builder") & started, []).len == 0

    # Call of such type takes no block, so later call of kind in its turn takes it.
    #   Critic of hook on #962 found that for `web-fetch` in foreground.
    for kind in ["general-purpose", "web-fetch", "Explore"]:
      check blocksHeld(asked & lineSaid(predicting("reviewer")) & wake &
        linesForeground(kind, "false", "completed") & linesAgent("reviewer") & started).len == 0

    # Call of earlier turn was held at its own stop.
    check blocksHeld(asked & read & wake & linesAgent("builder") & started &
      lineUser("Thanks.", "human") & lineSaid("Noted.")).len == 0


  test "block serves later call across turns that start no subagent (D1 c of #969)":
    # Ruling 7014974932, D1 c of #969: block of prediction serves later call of subagent.
    #   It serves where no subagent starts between them, whatever count of turns between.
    #   Hook looks back from turn of call, past each turn that starts no subagent.
    #   Ruling replaces limit to next turn of `D2 a` of 6982373798.
    #   Block in turn of its call stays no evidence.
    #   Cases as found are those D1 of #969 asks about, between block and call:
    #     Reply to refusal.
    #     Wake by hand-back or by message of Architect.
    const refused = "got none for `reviewer` call `Do the work`"
    let
      asked = lineUser("Review the diff.", "human")
      wake = lineUser("<task-notification>timer</task-notification>", "task-notification")
      started = lineSaid("Started.")
      refusal = lineUser("Stop hook feedback:\nFix message that ends this turn.") &
        $(%*{"type": "attachment", "attachment": {"type": "hook_blocking_error"}}) & "\n"
      reply = refusal & lineSaid("```diff\n- see #964\n+ see [the log (#964)](x)\n```")
      handback = lineHandback("builder", "abuilder") & lineSaid("The builder reported.")
      message = lineUser("Is the reviewer running?", "human") & lineSaid("Not yet.")
      waited = wake & lineSaid("Waiting.")
      called = wake & linesAgent("reviewer") & started
      predicted = predicting("reviewer")  # Block that names kind of call, as 7017187857 asks.
    for between in [reply, handback, message]:
      check blocksHeld(asked & lineSaid(predicted) & between & called).len == 0

    # Block serves call at each count of turns between them, and across each kind of turn at once.
    for count in 0 .. 4:
      check blocksHeld(asked & lineSaid(predicted) & waited.repeat(count) & called).len == 0
    check blocksHeld(asked & lineSaid(predicted) & reply & handback & message & waited & called)
      .len == 0

    # Call of any type between them ends turns hook looks back over.
    #   So block left over serves no later call.
    #   Call is of kind, exempt kind, type no template names, or no type, in background or
    #       foreground.
    #     Harness runs call of no type as general subagent (C1 of critic of pairing build).
    for kind in ["builder", "critic", "web-fetch", "general-purpose", ""]:
      for between in [linesAgent(kind), linesForeground(kind, "false", "completed")]:
        let found = blocksHeld(asked & lineSaid(predicted & "\n" & predicted) & wake & between &
          started & called)
        check found.len == 1 and found[0].endsWith(refused & hintCut("reviewer"))

    # Block in turn that starts subagent, before or after its call, is no evidence, and refusal
    #     says so (#2002).
    #   It says so whatever count of turns stands between that turn and call.
    #   Hint of turn of call follows it.
    for kind in ["builder", "web-fetch"]:
      for earlier in [lineSaid(predicted, "tool_use") & linesAgent(kind) & started,
          linesAgent(kind) & lineSaid(predicted, "tool_use") & started,
          linesAgent(kind) & lineSaid(predicted)]:
        for count in 0 .. 2:
          let before = asked & earlier & waited.repeat(count)
          check blocksHeld(before & called) ==
            @[refusalCall("reviewer", "Do the work", hintCut("reviewer"))]
          check blocksHeld(before & wake & lineSaid(predicted, "tool_use") &
            linesAgent("reviewer") & started) == @[refusalCall("reviewer", "Do the work",
              hintCut("reviewer") & HINT_INSIDE)]
          check blocksHeld(before & wake & lineSaid(predicted) & called).len == 0  # given again

        # Hint stands only for block that names kind of call, and across later start.
        check blocksHeld(asked & earlier & wake & linesAgent("builder", "Second") & started) ==
          @[refusalCall("builder", "Second")]
        check blocksHeld(asked & earlier & wake & linesAgent("web-fetch") & started & called) ==
          @[refusalCall("reviewer", "Do the work", hintCut("reviewer"))]
    let inside = blocksHeld(asked & lineSaid(predicted) & wake & linesAgent("web-fetch") &
      started & waited & wake & lineSaid(predicted, "tool_use") & linesAgent("reviewer") & started)
    check inside.len == 1 and inside[0].endsWith("block stands in earlier turn")

    # Hint reads latest block of kind of each call, wherever it stands in its turn.
    #   It follows hint of other kind.
    #   Block in turn of call adds none, and nor does block that names no kind.
    let begun = asked & linesAgent("web-fetch")
    check blocksHeld(begun & lineSaid(predicted) & wake & lineSaid(PREDICTION) & called) ==
      @[refusalCall("reviewer", "Do the work", hintNamed("`builder`") & hintCut("reviewer"))]
    check blocksHeld(begun & lineSaid(PREDICTION & "\n" & predicted) & wake &
      linesAgent("builder") & linesAgent("reviewer") & started) ==
      @["builder", "reviewer"].mapIt(refusalCall(it, "Do the work", hintCut(it)))
    check blocksHeld(begun & lineSaid(PREDICTION) & wake & lineSaid(predicted) & wake &
      linesAgent("reviewer") & linesAgent("builder") & started) ==
      @[refusalCall("builder", "Do the work", hintCut("builder"))]
    check blocksHeld(begun & started & wake & lineSaid(predicted, "tool_use") &
      linesAgent("reviewer") & started) == @[refusalCall("reviewer", "Do the work", HINT_INSIDE)]
    check blocksHeld(begun & lineSaid(predicting("nobody")) & called) ==
      @[refusalCall("reviewer", "Do the work")]

    # Once call took latest block of kind, older one adds no hint, in one turn of calls or two.
    #   Block that came again is such latest one.
    #   Second of two blocks of one turn is latest, so start of first call cuts it off.
    for first in [lineSaid(predicted), started]:
      let again = begun & first & wake & lineSaid(predicted) & wake & linesAgent("reviewer")
      check blocksHeld(again & linesAgent("reviewer", "Second") & started) ==
        @[refusalCall("reviewer", "Second")]
      check blocksHeld(again & started & called) == @[refusalCall("reviewer", "Do the work")]
    check blocksHeld(asked & lineSaid(predicted & "\n" & predicted) & called & called) ==
      @[refusalCall("reviewer", "Do the work", hintCut("reviewer"))]

    # Each call takes block of nearest of turns hook looks back over (7017187857).
    #   Of n blocks, one in each turn, and m calls, blocks before last m are taken by no call.
    for n in 1 .. 3:
      for m in 1 .. n:
        var turns, claims: seq[string]
        for b in 1 .. n:
          claims.add "Claim " & $b & " holds."
          turns.add lineSaid(claimed("**Subagent:** builder of claim " & $b & ".", claims[^1]))
        let found = blocksHeld(asked & turns.join(wake) & wake &
          linesAgent("builder").repeat(m) & started & lineHandback("builder", "abuilder") &
          linesAgent("critic") & lineSaid("The critic runs.") & lineHandback("critic") &
          lineSaid(quoting(claims)))
        check found == claims[0 ..< n - m].mapIt(refusalRow("1", it))

    # Calls of one turn share turns hook looks back over, and each takes block that names its kind.
    #   Exempt call takes only block of its own kind, and none ahead of other calls.
    check blocksHeld(asked & lineSaid(PREDICTION) & waited & wake & lineSaid(predicted) & wake &
      linesAgent("critic") & linesAgent("builder") & linesAgent("reviewer") & started).len == 0
    let short = blocksHeld(asked & lineSaid(PREDICTION) & waited & wake & linesAgent("critic") &
      linesAgent("builder") & linesAgent("reviewer") & started)
    check short.len == 1 and short[0].endsWith(refused)

    # Reflection quotes block that call took across turns.
    #   Block of earlier call stays taken once later call starts.
    let flow = asked & lineSaid(PREDICTION) & reply & message & wake & linesAgent("builder") &
      started & lineHandback("builder", "abuilder") & linesAgent("critic") &
      lineSaid("The critic runs.") & lineHandback("critic")
    check blocksHeld(flow & lineSaid(REFLECTION)).len == 0

    # Block that reply to refusal writes again serves call.
    #   It serves since call takes block of nearest turn (7017187857).
    #   So reflection quotes block as written again, and not as first written.
    let fixed = asked & lineSaid(PREDICTION) & refusal &
      lineSaid(PREDICTION.replace("names its `file:line`", "names its line")) & wake &
      linesAgent("builder") & started & lineHandback("builder", "abuilder") &
      linesAgent("critic") & lineSaid("The critic runs.") & lineHandback("critic")
    let changed = REFLECTION.replace("names its `file:line`", "names its line")
    check blocksHeld(fixed & lineSaid(changed)).len == 0
    check blocksHeld(fixed & lineSaid(REFLECTION)) ==
      @[refusalRow("2", "Each finding names its `file:line`.")]
    check rulesHeld(fixed & lineSaid(REFLECTION)) == @["koch.reflection-table"]


  test "block serves only call of kind it names, nearest turn first (7017187857 of #969)":
    # Ruling 7017187857 of #969, how block pairs: block serves only call of kind that its
    #     `**Subagent:**` line names.
    #   E.g. `**Subagent:** reviewer of …`.
    #   So late block for reviewer serves no builder and no critic.
    #   Rule replaces pairing by order alone.
    #   Same comment, which block:
    #     Where turns before call hold more than one free block for it, call takes nearest.
    #       It takes block of nearest earlier turn, and earliest block inside that turn.
    #     Rule replaces "earliest" of ruling on timer (6980006567).
    #   Cases as found are probes of critic of D1 c of #969.
    #     Build `61233948` refused Q1, which keeps guide.
    #     It passed Q2 and Q3, whose block was written after call it names.
    const layouts = 48
      #  Count cases of law of nearest turn.
      #    Cases are each layout of one or two blocks to turn, over two or three turns.
      #      Each takes each count of calls up to count of blocks.

    func predictedProbe(kind, claim: string): string =
      ## Write block of probe for subagent of kind, holding one claim, with its working line.
      claimed("**Subagent:** " & kind & " of the fix, fresh context.\n**Basis:** what this " &
        "delegate knows, with no new read.", claim) & "\n**Working:** a timer of 5 s wakes this " &
        "delegate, and the next turn starts it."

    func named(kind, claim: string): string =
      ## Write block for subagent of kind, holding one claim.
      claimed("**Subagent:** " & kind & " of the fix.", claim)

    let
      timer = linesCall("sleep 5")
      wake = lineUser("<task-notification>timer</task-notification>", "task-notification")
      ran = lineSaid("It runs.\n\n**Working:** the subagent runs, and its report wakes this " &
        "delegate.")
      review = lineUser("Review the diff of curator/asset-fetch.", "human")
      build = lineUser("Build the fix of curator/asset-fetch.", "human")
      checked = linesAgent("critic", "Critic of the fix") & ran & lineHandback("critic", "acritic")

    # Q1: block for reviewer, then plan changes.
    #   Block for builder stands in turn just before its call, as guide asks.
    #   Builder takes its own block, and reflection that quotes it passes.
    let guided = review & timer &
      lineSaid(predictedProbe("reviewer", "the reviewer finds no race")) &
      lineUser("Build the fix first, then review it.", "human") & timer &
      lineSaid(predictedProbe("builder", "the builder adds two commits")) & wake &
      linesAgent("builder", "Build the fix") & ran & lineHandback("builder", "abuilder") & checked &
      lineSaid(quoting("the builder adds two commits"))
    check blocksHeld(guided).len == 0

    # Q2: block for reviewer, written after its call, serves no later builder; hint names kind of
    #   block.
    let late = review & linesAgent("reviewer", "Review the fix") & ran &
      lineUser("Where is the prediction?", "human") &
      lineSaid(predictedProbe("reviewer", "the reviewer finds no race")) &
      lineHandback("reviewer", "areviewer") & lineSaid("The reviewer reported.") &
      lineUser("Go on.", "human") & linesAgent("builder", "Build the fix") & ran
    check blocksHeld(late) == @[refusalCall("builder", "Build the fix", hintNamed("`reviewer`"))]

    # Q3: block for reviewer, written after its report, serves no critic.
    #   So reflection that quotes it is refused.
    let hindsight = review & linesAgent("reviewer", "Review the fix") & ran &
      lineHandback("reviewer", "areviewer") &
      lineSaid(predictedProbe("reviewer", "the reviewer finds no race")) &
      lineUser("Run the critic.", "human") & lineSaid("Noted.") & wake & checked &
      lineSaid(quoting("the reviewer finds no race"))
    check blocksHeld(hindsight) == @[refusalRow("1", "the reviewer finds no race")]

    # Q4: optional block of critic, written after report of builder, serves critic called two
    #     turns later.
    #   Break Z2 of critic of D1 c asks so.
    let optional = build & timer &
      lineSaid(predictedProbe("builder", "the builder adds two commits")) & wake &
      linesAgent("builder", "Build the fix") & ran & lineHandback("builder", "abuilder") & timer &
      lineSaid(predictedProbe("critic", "the critic fails one claim")) &
      lineUser("Is the critic running?", "human") & lineSaid("Not yet.") & wake & checked &
      lineSaid(quoting("the builder adds two commits", "the critic fails one claim"))
    check blocksHeld(optional).len == 0

    # Block six or more turns back serves its call, as break Z1 of critic of D1 c asks.
    for count in 5 .. 8:
      check blocksHeld(build & timer & lineSaid(predictedProbe("builder", "it holds")) &
        (wake & lineSaid("Waiting.")).repeat(count) & wake &
        linesAgent("builder", "Build the fix") & ran).len == 0

    # Three groups of calls: block for reviewer before call of `web-fetch` serves no later
    #     reviewer.
    #   Break Z3 of critic of D1 c asks so.
    let grouped = build & timer &
      lineSaid(predictedProbe("builder", "the builder adds two commits")) & wake &
      linesAgent("builder", "Build the fix") & ran & lineHandback("builder", "abuilder") & timer &
      lineSaid(predictedProbe("reviewer", "the reviewer finds no race")) & wake &
      linesAgent("web-fetch", "Read the page") & lineSaid("Fetched.") &
      lineUser("Go on.", "human") & linesAgent("reviewer", "Review the fix") & ran
    check blocksHeld(grouped) ==
      @[refusalCall("reviewer", "Review the fix", hintCut("reviewer"))]

    # Ruling 7022770415 of #969: hook skips `Agent` call whose result has `is_error` and no
    #     `agentId`.
    #   So such call takes no block and ends no turns that later call looks back over.
    #   Call that launched keeps its effect.
    #   Case as found is probe Q5 of critic of D1 c.
    #     Build `05cb3bbd` read call that harness rejects as call, so it refused its retry.
    let
      rejection = $(%*{"type": "assistant", "message": {"content": [{
        "type": "tool_use", "id": "toolu_rejected", "name": "Agent",
        "input": {"subagent_type": "builder", "description": "Build the fix", "prompt": "Do it."},
      }], "stop_reason": "tool_use"}}) & "\n" & $(%*{"type": "user", "message": {"content": [{
        "type": "tool_result", "tool_use_id": "toolu_rejected", "is_error": true,
        "content": "The tool use was rejected.",
      }]}, "toolUseResult": "Error: The tool use was rejected."}) & "\n"
      rejected = build & timer &
        lineSaid(predictedProbe("builder", "the builder adds two commits")) & wake & rejection &
        lineSaid("The call was rejected.") & lineUser("Try again.", "human") &
        linesAgent("builder", "Build the fix") & ran
    check blocksHeld(rejected).len == 0

    func answered(kind: string; error, answer: JsonNode; is_foreground = false): string =
      ## Write transcript lines of `Agent` call of kind and its result.
      ##   Item of result holds error as `is_error`, and entry of result holds answer as
      ##       `toolUseResult`.
      ##   Each is absent where nil.
      var
        input = %*{"subagent_type": kind, "description": "Build the fix", "prompt": "Do it."}
        item = %*{"type": "tool_result", "tool_use_id": "toolu_r" & kind, "content": "Error."}
        entry = %*{"type": "user", "message": {"content": []}}
      if is_foreground: input["run_in_background"] = %false
      if error != nil: item["is_error"] = error
      entry["message"]["content"].add item
      if answer != nil: entry["toolUseResult"] = answer
      $(%*{"type": "assistant", "message": {"content": [{
        "type": "tool_use", "id": "toolu_r" & kind, "name": "Agent", "input": input,
      }], "stop_reason": "tool_use"}}) & "\n" & $entry & "\n"

    proc retried(between: string): seq[string] =
      ## Read findings of retry of builder whose block stands before call that between writes.
      blocksHeld(build & timer &
        lineSaid(predictedProbe("builder", "the builder adds two commits")) & wake & between &
        lineSaid("The call was answered.") & lineUser("Try again.", "human") &
        linesAgent("builder", "Build the fix") & ran)

    # Result with `is_error` and no `agentId` skips call of each type, so retry takes block.
    #   `toolUseResult` that is text, absent, or object with no agent or empty one names none.
    let
      error = %true
      unnamed = [%"Error: The tool use was rejected.", nil, %*{"status": "error"},
        %*{"agentId": ""}]
    for kind in ["builder", "critic", "web-fetch", ""]:
      for answer in unnamed:
        check retried(answered(kind, error, answer)).len == 0

    # Call that launched names its agent, so it keeps its effect with `is_error` too.
    #   It takes block of its kind and ends turns, so retry is refused.
    #   So does result with no `is_error`, or with one that is false or no boolean.
    #   Block that `web-fetch` leaves over adds hint of its start.
    for (kind, hint) in [("builder", ""), ("web-fetch", hintCut("builder"))]:
      check retried(answered(kind, error, %*{"agentId": "a1", "status": "completed"})) ==
        @[refusalCall("builder", "Build the fix", hint)]
      for flag in [nil, %false, %"true", %1]:
        check retried(answered(kind, flag, %"Error: The tool use was rejected.")) ==
          @[refusalCall("builder", "Build the fix", hint)]

    # Skipped call of current turn asks for no block.
    #   Skipped call of critic in foreground gives no report.
    #   Call that launched still asks for each.
    let read = lineSaid("Read.")
    check blocksHeld(build & read & wake & answered("builder", error, %"Error.") & ran).len == 0
    check blocksHeld(build & read & wake & answered("builder", error, %*{"agentId": "a1"}) & ran) ==
      @[refusalCall("builder", "Build the fix")]
    check blocksHeld(build & read & wake &
      answered("critic", error, %"Error.", is_foreground = true) & ran).len == 0
    check blocksHeld(build & read & wake &
      answered("critic", error, %*{"agentId": "a1"}, is_foreground = true) & ran).anyIt(
      it.startsWith("report of critic takes `## Reflection` block"))

    # Skip drops rejected call alone.
    #   Call of its kind that launched before it keeps block it took.
    #   So reflection that quotes that block passes (break X3 of critic of last build).
    #     That break dropped each earlier call of kind of rejected call too.
    check blocksHeld(build & timer &
      lineSaid(predictedProbe("builder", "the builder adds two commits")) & wake &
      linesAgent("builder", "Build the fix") & ran & lineHandback("builder", "abuilder") &
      checked & answered("builder", error, %"Error: The tool use was rejected.") &
      lineSaid(quoting("the builder adds two commits"))).len == 0

    # Kind is first word after `**Subagent:**` on first line of block that opens with it.
    #   That line may hold any indent before it, and word runs up to whitespace.
    #   Ruling 7022770415 of #969: before match, word drops case and final comma.
    #     It drops backticks, and bold or italic marks, too.
    #     So `**Subagent:** Builder of the fix` names `builder`.
    #   Ruling 7027197745 of #969: label reads in any case, with its colon inside or outside bold.
    #     Word drops final full stop or colon too.
    #     So line `**subagent:** builder. of the fix` names `builder`.
    #   Block with no such line, or whose word is no kind, names no kind and serves no call.
    #     Hint says so.
    #   Cases as found are probes S02 to S16 of critic of pairing build.
    #     Build `05cb3bbd` read word as written.
    #       So kind with capital, as table of guide spells it, named none.
    #       So did kind in backticks, italics or bold, or with comma.
    #     Build `9d4b7eff` read label as written, so S05, S10 and S15 named none.
    proc heldAfter(text: string, kinds: openArray[string] = KINDS): seq[string] =
      ## Read findings of builder call after block that holds text, then one claim, in turn
      ##   before its own.
      blocksHeld(build & lineSaid(claimed(text, "it builds")) & wake &
        linesAgent("builder", "Build the fix") & ran, kinds)

    for text in ["**Subagent:** builder of the fix.", "  **Subagent:** builder of the fix.",
        "**Subagent:**  builder\tof the fix.", "**Subagent:** builder",
        "**Subagent:**builder of the fix.", "**Subagent:** builder (fresh context) of the fix.",
        "**Basis:** none.\n**Subagent:** builder of the fix.",
        "- Judgement: it is first (70%).\n\n**Subagent:** builder of the fix.",
        "**Subagent:** builder of the fix.\n**Subagent:** reviewer of the diff.",
        "**Subagent:** Builder of the fix.", "**Subagent:** `builder` of the fix.",
        "**Subagent:** builder, fresh context.", "**Subagent:** *builder* of the fix.",
        "**Subagent:** **builder** of the fix.", "**Subagent:** BUILDER, of the fix.",
        "**Subagent:** builder: the fix.", "**Subagent:** builder. Of the fix.",
        "**Subagent**: builder of the fix.", "**subagent:** builder of the fix.",
        "**SUBAGENT:** builder of the fix.", "**subagent**: builder of the fix.",
        "**subagent:** builder. of the fix", "**Subagent:** `builder`. of the fix.",
        "**Subagent:** **builder**: of the fix.", "  **sUbAgEnT**:  Builder,\tof the fix."]:
      check heldAfter(text).len == 0
    check heldAfter("**Subagent:** reviewer of the diff.\n**Subagent:** builder of the fix.") ==
      @[refusalCall("builder", "Build the fix", hintNamed("`reviewer`"))]  # first line alone
    for first in ["**Subagent:**", "**Subagent:** the builder of the fix."]:
      check heldAfter(first & "\n**Subagent:** builder of the fix.") ==
        @[refusalCall("builder", "Build the fix", hintNamed("no kind"))]  # first line names none

    # Word keeps each other mark, second final mark, and its words.
    #   Label keeps its marks but colon.
    #   So each of these names no kind.
    #   Strike and semicolon are such marks (X5 of critic of last build).
    for text in ["**Basis:** what this delegate knows.", "**Subagent:**",
        "**Subagent:**\nbuilder of the fix.", "**Subagent:** the builder of the fix.",
        "**Subagent:** a builder of the fix.", "**Subagent:** builders of the fix.",
        "**Subagent:** builder,, of the fix.", "**Subagent:** ,builder of the fix.",
        "**Subagent:** builder.. of the fix.", "**Subagent:** builder,. of the fix.",
        "**Subagent:** builder:, of the fix.", "**Subagent:** builder; of the fix.",
        "**Subagent:** ~~builder~~ of the fix.", "**Subagent:** .builder of the fix.",
        "**Subagent:** \"builder\" of the fix.", "**Subagent:** (builder) of the fix.",
        "**Subagent:** b`uild`er of the fix.", "**Subagent:** ** builder of the fix.",
        "**Subagent:** builder of the fix.", "**Subagent:** surveyor of the fix.",
        "**Subagent:** web-fetch of the page.", "Subagent: builder of the fix.",
        "**Subagent** builder of the fix.", "__Subagent:__ builder of the fix.",
        "*Subagent:* builder of the fix.", "***Subagent:*** builder of the fix.",
        "**Subagent:**: builder of the fix.", "**Sub agent:** builder of the fix.",
        "- **Subagent:** builder of the fix.", "The **Subagent:** builder of the fix.",
        "> **Subagent:** builder of the fix.", "```\n**Subagent:** builder of the fix.\n```"]:
      check heldAfter(text) == @[refusalCall("builder", "Build the fix", hintNamed("no kind"))]
    let repository = readKinds(currentSourcePath().parentDir / "../../../..")
    check heldAfter("**Subagent:** surveyor of the fix.", repository) ==
      @[refusalCall("builder", "Build the fix", hintNamed("`surveyor`"))]  # kind of templates

    # Kind that word names is name its template gives.
    #   Hint gives that name.
    #   Call of template whose name holds capital takes block whose word holds none.
    check heldAfter("**Subagent:** **Reviewer**, of the diff.") ==
      @[refusalCall("builder", "Build the fix", hintNamed("`reviewer`"))]
    check blocksHeld(build & lineSaid(named("builder", "it builds")) & wake &
      linesAgent("Builder", "Build the fix") & ran,
      ["Builder"]).len == 0

    # Law: word of each kind names that kind, exempt kind too (7022770415, 7027197745).
    #   Word stands in each case, inside each mark of code, italic or bold.
    #   It takes final comma, full stop or colon or none, outside or inside marks.
    #   So its call takes block and reflection quotes its claim.
    #   So does plain word after label in each case, with colon inside or outside bold.
    const
      wraps = ["", "`", "*", "**", "***", "_", "__"]
        #  List marks that word may stand inside: none, code, italic, bold, and both.
      ends = [",", ".", ":"]
        #  List marks after word that match drops, once, outside or inside marks.
      labels = ["**Subagent:**", "**subagent:**", "**SUBAGENT:**", "**Subagent**:",
        "**sUbAgEnT**:"]
        ## List forms of label: cases of letters, with colon inside or outside bold.
      forms = 612
        #  Count cases of law: kinds of `KINDS` in four cases.
        #    Each stands in 46 forms of marks after first label, and plain after each of five
        #        labels.
    var lenient = 0
    for kind in KINDS:
      for word in [kind, kind.capitalizeAscii, kind.toUpperAscii,
          toSeq(kind.pairs).mapIt(if it[0] mod 2 == 0: it[1].toUpperAscii else: it[1]).join]:
        var lines = labels.mapIt(it & " " & word)
        for wrap in wraps:
          lines.add labels[0] & " " & wrap & word & wrap
          for mark in ends:
            lines.add labels[0] & " " & wrap & word & wrap & mark
            if wrap.len > 0: lines.add labels[0] & " " & wrap & word & mark & wrap
        for line in lines:
          check blocksHeld(build & lineSaid(claimed(line & " of the fix.", "it builds")) & wake &
            linesAgent(kind, "Do it") & ran & lineHandback(kind, "a" & kind) & checked &
            lineSaid(quoting("it builds"))).len == 0
          inc lenient
    check lenient == forms

    # Hint names what nearest free block names, earliest first inside its turn.
    #   It stands where no call took that block, inside turns call looks back over.
    #   Hint of turn of call follows it.
    let nameless = claimed("No line names its kind.", "it builds")
    check blocksHeld(build & lineSaid(predicting("reviewer")) & wake &
      lineSaid(predicting("critic") & "\n" & nameless) & wake &
      linesAgent("builder", "Build the fix") & ran) ==
      @[refusalCall("builder", "Build the fix", hintNamed("`critic`"))]
    check blocksHeld(build & lineSaid(predicting("reviewer")) & wake &
      lineSaid(nameless & "\n\n" & predicting("critic")) & wake &
      linesAgent("builder", "Build the fix") & ran) ==
      @[refusalCall("builder", "Build the fix", hintNamed("no kind"))]
    check blocksHeld(build & lineSaid(predicting("reviewer")) & wake & linesAgent("reviewer") &
      linesAgent("builder", "Build the fix") & ran) == @[refusalCall("builder", "Build the fix")]
    check blocksHeld(build & lineSaid(predicting("reviewer")) & wake & linesAgent("web-fetch") &
      ran & wake & linesAgent("builder", "Build the fix") & ran) ==
      @[refusalCall("builder", "Build the fix")]
    check blocksHeld(build & lineSaid(predicting("reviewer")) & wake &
      lineSaid(PREDICTION, "tool_use") & linesAgent("builder", "Build the fix") & ran) ==
      @[refusalCall("builder", "Build the fix", hintNamed("`reviewer`") & ", and block in turn " &
        "of call, which is no evidence: block stands in earlier turn")]

    # Exempt call takes only block of its own kind (C3 of critic of pairing build).
    #   Call of type no template names, or of no type, takes none, though block names no kind.
    #     So reflection quotes none of it.
    for (prediction, count) in [(predicting("critic"), 0), (PREDICTION, 2),
        (predicting("reviewer"), 2)]:
      check blocksHeld(review & lineSaid(prediction) & wake & linesAgent("critic") & ran &
        checked & lineSaid(REFLECTION)).len == count

    # Exempt call looks back over turns any call does.
    #   Block of critic before call of builder serves no later critic (C25).
    #   Of two blocks of critic it takes nearest (C26).
    let
      refused = @[refusalRow("1", "The race to save one shared key leads the findings."),
        refusalRow("2", "Each finding names its `file:line`.")]
      far = named("critic", "the critic fails one claim")
      near = named("critic", "the critic holds each claim")
    check blocksHeld(review & lineSaid(predicting("critic")) & wake &
      linesAgent("builder", "Build the fix") & ran & lineHandback("builder", "abuilder") &
      checked & lineSaid(REFLECTION)) == refused
    check blocksHeld(review & lineSaid(far) & wake & lineSaid(near) & wake & checked &
      lineSaid(quoting("the critic fails one claim", "the critic holds each claim"))) ==
      @[refusalRow("1", "the critic fails one claim")]

    # Two blocks of one kind in two text items of one turn, with tool call between them.
    #   Call takes earliest, so reflection that quotes it passes.
    #   Claim of later one is refused (C12).
    check blocksHeld(build & lineSaid(named("builder", "claim 1 holds"), "tool_use") &
      linesCall("ls") & lineSaid(named("builder", "claim 2 holds")) & wake &
      linesAgent("builder") & ran & lineHandback("builder", "abuilder") & checked &
      lineSaid(quoting("claim 1 holds", "claim 2 holds"))) ==
      @[refusalRow("1", "claim 2 holds")]

    # Cost: later block of kind, written before call, replaces earlier block of that kind.
    #   Guide states so (7022770415).
    #   So of two blocks for two subagents of one kind, first call takes block of nearer turn.
    #     Reflection that quotes other one is refused (probe F4).
    check blocksHeld(review & lineSaid(named("reviewer", "diff one has a race")) &
      lineUser("Review diff two too.", "human") &
      lineSaid(named("reviewer", "diff two has no race")) & wake &
      linesAgent("reviewer", "Review diff one") & ran & lineHandback("reviewer", "areviewer") &
      checked & lineSaid(quoting("diff one has a race"))) ==
      @[refusalRow("1", "diff one has a race")]
    for kind in ["", "web-fetch"]:
      check blocksHeld(review & lineSaid(nameless) & wake & linesAgent(kind) & ran & checked &
        lineSaid(quoting("it builds"))) == @[refusalRow("1", "it builds")]

    # Calls of two kinds in one turn each take block of own kind from nearest turn.
    #   They do so in either order of calls.
    #   So claims of blocks of farther turn are refused.
    for calls in [@["reviewer", "builder"], @["builder", "reviewer"]]:
      check blocksHeld(review &
        lineSaid(named("builder", "b0") & "\n\n" & named("reviewer", "r0")) & wake &
        lineSaid(named("reviewer", "r1") & "\n\n" & named("builder", "b1")) & wake &
        calls.mapIt(linesAgent(it)).join & ran & checked &
        lineSaid(quoting("b0", "r0", "r1", "b1"))) ==
        @[refusalRow("1", "b0"), refusalRow("1", "r0")]

    # Each layout of one or two blocks to turn, over two and three turns.
    #   In each, m calls of one kind in one turn take first m blocks.
    #     They take nearest turn first, and earliest first inside it.
    #   Claim of each other block is refused.
    var cases = 0
    for turns in 2 .. 3:
      for mask in 0 ..< (1 shl turns):  # Turn `t` holds two blocks where bit `t` is set.
        var
          texts: seq[string]  # Blocks of each turn, earliest turn first.
          numbers: seq[seq[int]]  # Number of each block of each turn, from 1.
          count = 0
        for t in 0 ..< turns:
          var blocks: seq[string]
          numbers.add @[]
          for _ in 0 .. (mask shr t and 1):
            inc count
            numbers[^1].add count
            blocks.add named("builder", "claim " & $count & " holds")
          texts.add blocks.join("\n\n")
        var order: seq[int]  # Numbers of blocks, nearest turn first, earliest first inside it.
        for t in countdown(turns - 1, 0): order.add numbers[t]
        let claims = toSeq(1 .. count).mapIt("claim " & $it & " holds")
        for m in 1 .. count:
          let found = blocksHeld(build & texts.mapIt(lineSaid(it)).join(wake) & wake &
            linesAgent("builder").repeat(m) & ran & lineHandback("builder", "abuilder") &
            checked & lineSaid(quoting(claims)))
          check found == toSeq(1 .. count).filterIt(it notin order[0 ..< m])
            .mapIt(refusalRow("1", "claim " & $it & " holds"))
          inc cases
    check cases == layouts


  test "kinds are names of front matter of templates under `.claude/agents`, read at stop":
    # No suite runs `main` of koch, so read is held here, over scratch root.
    let root = createTempDir("delegations_", "_kinds")
    defer: removeDir(root)
    check readKinds(root).len == 0  # missing folder gives no kinds
    let agents = root / DIRECTORY_AGENTS
    createDir(agents)
    writeFile(agents / "builder.md", "---\nname: builder\nmodel: opus\n---\n\nYou are.\n")
    writeFile(agents / "critic.md", "---\ndescription: Check.\nname: \"critic\"\n---\n")
    writeFile(agents / "notes.txt", "---\nname: notes\n---\n")  # no template
    writeFile(agents / "draft.md", "# Draft\nname: draft\n")  # no front matter, name below line 1
    writeFile(agents / "late.md", "---\nmodel: opus\n---\nname: late\n")  # name below matter
    writeFile(agents / "nested.md", "---\nmetadata:\n  name: nested\n---\n")  # name of inner map
    check readKinds(root) == @["builder", "critic"]

    # Each exempt kind is template of this repository, so no rename leaves it dead.
    let repository = readKinds(currentSourcePath().parentDir / "../../../..")
    check KINDS_EXEMPT.allIt(it in repository) and "builder" in repository


  test "report of critic takes reflection of its own after it, above any sign-off (#962)":
    # Ruling 6974524232: turn that receives report of critic holds `## Reflection` block.
    #   Block stands before any sign-off or working line.
    #   Shapes of report are those transcript of delegate on #962 holds.
    #   Result of call in foreground is one too, which harness gave its call of `web-fetch`.
    let
      taken = lineUser("Build the check.", "human") & lineSaid(PREDICTION) &
        lineUser("<task-notification>timer</task-notification>", "task-notification") &
        linesAgent("builder") & lineSaid("Started.") & lineHandback("builder", "abuilder") &
        linesAgent("critic") & lineSaid("The critic runs.")
      read = lineSaid("Read.")
      reflected = lineSaid(REFLECTION)
      report = lineHandback("critic")
      queued = lineUser("Next.", "human") & linesCall("ls") & lineQueued("critic")
    for shape in [report, linesForeground("critic", "false", "completed"), queued]:
      check blocksHeld(taken & shape & read) ==
        @["report of critic takes `## Reflection` block of its own after it, above any " &
          "sign-off or working line (GUIDE.md, Prediction, critic and reflection); got none " &
          "for report `1` of `1` in this turn"]
      check blocksHeld(taken & shape & reflected).len == 0

    # Hand-back of other kind, and entry that is no hand-back, each are no report.
    #   Nor are launch notice and result of call in background.
    for other in [lineHandback("builder"), lineHandback("critic", is_handback = false),
        lineQueued("builder"), linesForeground("critic", "false", "async_launched"),
        linesForeground("critic", "true", "completed"), linesForeground("critic", "", "completed"),
        linesForeground("web-fetch", "false", "completed")]:
      check blocksHeld(taken & other & read).len == 0

    # Attachment of type other than `queued_command` is no report, whatever its origin.
    for kind in ["hook_blocking_error", "task_reminder", "hook_additional_context"]:
      let attached = $(%*{"type": "attachment", "attachment": {"type": kind, "origin": {
        "kind": "peer", "from": "a1", "name": "critic", "handback": true,
      }}}) & "\n"
      check blocksHeld(taken & attached & read).len == 0

    # Result whose agent sends later hand-back points at it, so two entries make one report.
    let pointed = taken & linesForeground("critic", "false", "completed", "a9") &
      lineHandback("critic", "a9")
    check blocksHeld(pointed & reflected).len == 0
    check blocksHeld(pointed & read).len == 1

    # Later hand-back of other agent points at no result.
    #   Nor does any where result names no agent, so result stays report.
    #   Case of critic of hook on #962: hand-back of builder.
    for (agent, later) in [("a9", lineHandback("builder", "abuilder")),
        ("a9", lineQueued("builder", "abuilder")), ("", lineHandback("builder", ""))]:
      let alone = taken & linesForeground("critic", "false", "completed", agent) & later
      check blocksHeld(alone & read).len == 1
      check blocksHeld(alone & reflected).len == 0

    # Later hand-back of other critic agent points at no result either.
    #   So turn holds two reports, as critic of fixes on #962 found.
    for later in [lineHandback("critic", "a8"), lineQueued("critic", "a8")]:
      let twice = taken & linesForeground("critic", "false", "completed", "a9") & later
      check blocksHeld(twice & reflected).anyIt("got none for report `2` of `2`" in it)

    # Each report takes heading after it, earliest report first.
    let before = lineUser("Next.", "human") & lineSaid(REFLECTION, "tool_use") & linesCall("ls")
    check blocksHeld(taken & before & lineQueued("critic") & read).len == 1
    let two = taken & lineHandback("critic", "a1") & lineSaid(REFLECTION, "tool_use") &
      linesCall("ls") & lineQueued("critic", "a2")
    check blocksHeld(two & read).anyIt("got none for report `2` of `2`" in it)
    check blocksHeld(two & reflected).len == 0
    let one = blocksHeld(taken & lineHandback("critic", "a1") & linesCall("ls") &
      lineQueued("critic", "a2") & reflected)
    check one.len == 1 and "got none for report `2` of `2`" in one[0]  # one heading, two reports

    # In last text of turn, heading counts above first sign-off alone; in fence, it counts not.
    const signed = "## Sign-off\n\n**Role:** curator, at `main`\n"
    check blocksHeld(taken & report & lineSaid(signed & "\n" & REFLECTION)).len == 1
    check blocksHeld(taken & report & lineSaid(REFLECTION & "\n" & signed)).len == 0
    check blocksHeld(taken & report & lineSaid(signed & "\n" & REFLECTION & "\n" & signed)).len ==
      1  # first of two sign-offs
    check blocksHeld(taken & report & lineSaid(signed & "\n" & REFLECTION, "tool_use") &
      linesCall("ls") & lineSaid("Done.")).len == 0  # earlier text of turn
    check blocksHeld(taken & report & lineSaid("Form:\n\n```md\n" & REFLECTION & "```\n")).len == 1

    # Report of earlier turn was held at its own stop.
    check blocksHeld(taken & report & read & lineUser("Next.", "human") & lineSaid("Noted.")).len ==
      0


  test "report of kind that takes no critic takes reflection of its own after it (#1117)":
    # Ruling D1 b of #1117 (comment 7299671131) covers report of reviewer, researcher, surveyor or
    #     driver.
    #   Such report takes `## Reflection` block after it, as report of critic does.
    #   Case of #1117: hand-back of reviewer whose reflection never reached transcript passed.
    #     Its rows reached no log.
    for kind in ["reviewer", "researcher", "surveyor", "driver"]:
      let
        kinds = [kind, "critic"]
        asked = lineUser("Do the work.", "human") & lineSaid(predicting(kind)) &
          lineUser("<task-notification>timer</task-notification>", "task-notification")
        started = asked & linesAgent(kind) & lineSaid("Started.")
        read = lineSaid("Read.")
        reflected = lineSaid(REFLECTION.replace("**Subagent:** builder of", "**Subagent:** " &
          kind & " of"))
        refusal = "report of " & kind & " takes `## Reflection` block of its own after it, " &
          "above any sign-off or working line (GUIDE.md, Prediction, critic and reflection); " &
          "got none for report `1` of `1` in this turn"
      let agent = "a" & kind
      for shape in [started & lineHandback(kind, agent), started & lineQueued(kind, agent),
          asked & linesForeground(kind, "false", "completed")]:
        check blocksHeld(shape & read, kinds) == @[refusal]
        check blocksHeld(shape & reflected, kinds).len == 0

    # Builder, investigator and measurer reflect after their critic.
    #   So hand-back of each, or of type outside kinds, asks for none.
    let taken = lineUser("Build the check.", "human") & lineSaid(PREDICTION) &
      lineUser("<task-notification>timer</task-notification>", "task-notification") &
      linesAgent("builder") & lineSaid("Started.")
    const others = ["builder", "investigator", "measurer", "critic"]
    for kind in ["builder", "investigator", "measurer", "general-purpose", "web-fetch"]:
      check blocksHeld(taken & lineHandback(kind, "a" & kind) & lineSaid("Read.")).len == 0
      check blocksHeld(taken & lineQueued(kind, "a" & kind) & lineSaid("Read.")).len == 0
      # Result of call in foreground of such kind is no report either, as review of #1148 found
      #   untested.
      let foreground = lineUser("Do the work.", "human") & lineSaid(predicting(kind)) &
        lineUser("<task-notification>timer</task-notification>", "task-notification") &
        linesForeground(kind, "false", "completed") & lineSaid("Read.")
      check blocksHeld(foreground, others).len == 0


  test "reflection counts above first sign-off or working line of last text of turn (#962)":
    # Case as found by critic of hook on #962: reflection below working line of last text of
    #     turn counted.
    #   So turn passed.
    #   Ruling 6974524232 asks for it before any sign-off or working line.
    const
      signed = "## Sign-off\n\n**Role:** curator, at `main`\n"
      working = "**Working:** the reviewer runs next.\n"
    let
      taken = lineUser("Build the check.", "human") & lineSaid(PREDICTION) &
        lineUser("<task-notification>timer</task-notification>", "task-notification") &
        linesAgent("builder") & lineSaid("Started.") & lineHandback("builder", "abuilder") &
        linesAgent("critic") & lineSaid("The critic runs.") & lineHandback("critic")
      missing = @["report of critic takes `## Reflection` block of its own after it, above " &
        "any sign-off or working line (GUIDE.md, Prediction, critic and reflection); got none " &
        "for report `1` of `1` in this turn"]
    check blocksHeld(taken & lineSaid("The critic held each claim.\n\n" & working & "\n" &
      REFLECTION)) == missing
    check rulesHeld(taken & lineSaid("The critic held each claim.\n\n" & working & "\n" &
      REFLECTION)) == @["koch.reflection"]

    # Heading counts where it stands above each sign-off and working line of last text.
    #   Cases: each order of reflection `R`, sign-off `S` and working line `W`, each of last two
    #       or not.
    #   Two working lines around it make case too, as critic of fixes on #962 found.
    for order in ["R", "RS", "SR", "RW", "WR", "RSW", "RWS", "SRW", "SWR", "WRS", "WSR", "WRW"]:
      var parts: seq[string]
      for part in order:
        parts.add(if part == 'R': REFLECTION elif part == 'S': signed else: working)
      check blocksHeld(taken & lineSaid(parts.join("\n"))) ==
        (if order[0] == 'R': newSeq[string]() else: missing)

    # Working line of earlier text of turn, or in fence, ends nothing.
    check blocksHeld(taken & lineSaid(working & "\n" & REFLECTION, "tool_use") & linesCall("ls") &
      lineSaid("Done.")).len == 0
    check blocksHeld(taken & lineSaid("Form:\n\n```md\n" & working & "```\n\n" & REFLECTION))
      .len == 0

    # Line that ends block of prediction is line that ends reflections that count, and no other.
    for (line, is_working) in [("**Working:** x", true), ("  **Working:** x", true),
        ("**Working:**", true), ("Then **Working:** x", false), ("Working: x", false)]:
      let ended = lineSaid("## Prediction\n- a\n" & line & "\n- b").toEntries.toSubagents
      check (ended.predictions.mapIt(it.text) == @["- a"]) == is_working
      check (blocksHeld(taken & lineSaid(line & "\n" & REFLECTION)) == missing) == is_working


  test "each row quotes block that call took, word for word (#962)":
    # Ruling 6975486646: hook refuses reflection whose rows quote no claim of earlier block.
    #   Ruling 6980006567: reflection quotes only block that call used.
    const
      header = "| # | State | % | Judgement | Result | Cause |\n" &
        "| --- | --- | --- | --- | --- | --- |\n"
      race = "The race to save one shared key leads the findings."
    let
      asked = lineUser("Build the check.", "human")
      wake = lineUser("<task-notification>timer</task-notification>", "task-notification")
      calls = wake & linesAgent("builder") & lineSaid("Started.") &
        lineHandback("builder", "abuilder") & linesAgent("critic") & lineSaid("The critic runs.") &
        lineHandback("critic")
      taken = asked & lineSaid(PREDICTION) & calls
    proc reflected(table: string, before = taken): seq[string] =
      ## Read findings of reflection holding table, after report of critic.
      blocksHeld(before & lineSaid("## Reflection\n\n**Subagent:** builder, 160,000 tokens and " &
        "$2.10 at list price.\n\n" & table & "\n- **Change:** none.\n"))
    check blocksHeld(taken & lineSaid(REFLECTION)).len == 0

    # Whitespace collapses in cell, and `\|` reads as `|` in block and in reflection alike.
    #   Two backslashes before pipe read as one, so such cell quotes other text.
    let piped = asked & lineSaid(PREDICTION.replace(race, "It prints `a \\| b`.")) & calls
    check reflected(header & "| 1 | ✅ | 70% |  The race  to save one shared key leads the " &
      "findings. | it leads |").len == 0
    check reflected(header & "| 1 | ✅ | 70% | It prints `a \\| b`. | it does |", piped).len == 0
    check reflected(header & "| 1 | ✅ | 70% | It prints `a \\\\| b`. | it does |", piped) ==
      @[refusalRow("1", "It prints `a \\| b`.")]

    # Part of claim, claim with its confidence, claim in other case, and claim with no final full
    #     stop quote none.
    for cell in ["The race", race & " (70%)", race.toLowerAscii, race[0 .. ^2]]:
      check reflected(header & "| 1 | ✅ | 70% | " & cell & " | it leads |") ==
        @[refusalRow("1", cell)]

    # Word and colon that open claim are part of it, so cell keeps them.
    let labelled = asked & lineSaid(PREDICTION.replace(race, "Koch: it passes.")) & calls
    check reflected(header & "| 1 | ✅ | 70% | Koch: it passes. | it does |", labelled).len == 0
    check reflected(header & "| 1 | ✅ | 70% | it passes. | it does |", labelled) ==
      @[refusalRow("1", "it passes.")]

    # Table that holds column `Predicted` beside its form quotes claim under `Judgement`.
    check reflected("| # | State | % | Predicted | Judgement | Result | Cause |\n" &
      "| --- | --- | --- | --- | --- | --- | --- |\n" &
      "| 1 | ✅ | 70% | other text | " & race & " | it leads | |").len == 0

    # `No prediction` passes where no call took block, where critic alone ran, and where call took
    #     block (7015791554).
    #   Its whitespace collapses, as each cell's does.
    #   Each other case of letters, and each mark or word added, is refused.
    let
      missed = asked & lineSaid("Read.") & calls
      alone = asked & wake & linesAgent("critic") & lineSaid("The critic runs.") &
        lineHandback("critic")
    func unpredicted(cell: string): string =
      ## Write row of reflection whose claim is cell, marked miss with its cause.
      "| – | 🚫 | – | " & cell & " | It ran. | I started it before its block. |"
    for before in [missed, alone, taken]:
      for cell in ["No prediction", "No  prediction", "No\tprediction"]:
        check reflected(header & unpredicted(cell), before).len == 0
    for cell in ["no prediction", "NO PREDICTION", "No Prediction", "No prediction.",
        "No predictions", "Noprediction", "No prediction (70%)", "No prediction of builder"]:
      check reflected(header & unpredicted(cell)) == @[refusalRow("–", cell)]

    # Block in turn of call, and block no call took, are no quote.
    let late = asked & lineSaid("Read.") & wake & lineSaid(PREDICTION, "tool_use") &
      linesAgent("builder") & lineSaid("Started.") & lineHandback("builder", "abuilder") &
      linesAgent("critic") & lineSaid("The critic runs.") & lineHandback("critic")
    check blocksHeld(late & lineSaid(REFLECTION)).len == 2
    let unused = asked & lineSaid(PREDICTION) & wake & lineSaid("No subagent.") &
      lineHandback("critic")
    check blocksHeld(unused & lineSaid(REFLECTION)).len == 2

    # Prediction of critic is optional, and block that names `critic` serves its call.
    #   Block for other kind serves no critic, so reflection quotes none of it (7017187857).
    for (kind, count) in [("critic", 0), ("builder", 2), ("reviewer", 2)]:
      let critic = asked & lineSaid(predicting(kind)) & wake & linesAgent("critic") &
        lineSaid("The critic runs.") & lineHandback("critic")
      check blocksHeld(critic & lineSaid(REFLECTION)).len == count

    # Reflection quotes nothing with no table, no row, or empty cell.
    #   Table with column `Predicted`, form that tables replaced, is no table of claims.
    for table in ["No table.", "| State | Result |\n| --- | --- |\n| ✅ | it leads |",
        "| State | Confidence | Predicted | Result |\n| --- | --- | --- | --- |\n| ✅ | 70% | " &
        race & " | it leads |"]:
      check reflected(table) == @[REFUSAL_NO_TABLE]
    check reflected(header).anyIt("got none under `| # | State | % |" in it)
    for row in ["| 1 | ✅ | 70% |  | it leads |", "| 1 | ✅ | 70% |", "| 1 | ✅ | 70% |  \t  | x |"]:
      check reflected(header & row).anyIt("empty cell in row `1`" in it)

    # Row whose cell is `-` is row: separator holds dashes or colons in each cell, not in one.
    check reflected(header & "| 1 | 🚫 | - | " & race & " | - | it ran long |").len == 0

    # Each reflection of turn takes quote check.
    #   So does one below sign-off or working line, which answers no report.
    for cut in ["## Sign-off\n\n**Role:** curator, at `main`\n", "**Working:** it runs.\n"]:
      check blocksHeld(taken & lineSaid(REFLECTION & "\n" & cut & "\n## Reflection\n\n" & header &
        "| 1 | 🚫 | 60% | not quoted | x |\n")) == @[refusalRow("1", "not quoted")]

    # Reflection of earlier turn was held at its own stop.
    check blocksHeld(taken & lineSaid("## Reflection\n\nNo table.\n") & lineUser("Next.", "human") &
      lineSaid("Noted.")).len == 0


  test "costs of read of value and of tables of claims stay as record names them (#1028)":
    # Record, Quotes of claims, names these costs.
    #   Builder of follow-up round measured them by probe.
    #   Its critic (finding 6) found no suite to hold them.
    #   Each holds here so that change shows.
    # Scale that value does not name, as `bn` or `Mio`, reads as text.
    #   So result reads digits before it.
    #   Hit then lies outside range, and arrow of miss follows no value.
    #   So side of result refuses each (#1175).
    let
      whole = REFLECTION_TABLES_POSTED.fixed
      line = whole.splitLines.filterIt(it.startsWith("| 6 |"))[0]
    #   Point before such scale makes no count, so cell of tokens takes refusal there.
    for cell in ["39.1 bn, inside", "39.1 Mio, inside"]:
      check cell.valueAt.get.amount == 39.1
    for cell in ["39 bn, inside", "39 Mio, inside"]:
      check cell.valueAt.get.amount == 39.0
      check heldReflection(PREDICTION_TABLES, whole.replace(line,
        line.replace("39.1M, inside", cell))) == @[REFUSAL_ARROW & cell & "` for claim `6`"]
      let missed = cell.replace(", inside", " ↓")
      check heldReflection(PREDICTION_TABLES, whole.replace(line, line.replace("| ✅ |",
        "| 🚫 |").replace("39.1M, inside", missed))) == @[REFUSAL_ARROW & missed & "` for claim `6`"]

    # Three digits of other figure after one space read as group.
    #   E.g. `5 100-line files` reads 5,100.
    #   Result of count takes it with no finding.
    check "5 100-line files".valueAt.get.amount == 5100.0
    check "5 100-line files".outcomeResult(UnitNumber.Count).get == 5100.0

    # Header with none of columns that make table of claims reads as no table.
    #   E.g. `| No. | % | Judgements | Criterion |`.
    #   So block reads 3 claims of 8, and takes 1 finding, from its floor.
    #     No claim stands beside its numbers (`D2 c` of #1413).
    let off = PREDICTION_TABLES.replace("| # | % | Form | Judgement | Resolution criterion |",
      "| No. | % | Form | Judgements | Criterion |")
    check off != PREDICTION_TABLES
    check off.forecasts.len == 3
    check heldBlock(off) == @[REFUSAL_FLOOR &
      "tokens, cost, time` for last estimates, and `0` for claims beside numbers"]


  test "block of tables reads each claim from its row, by its number (7200557915 of #1028)":
    # Case as found: example of comment 7200557915, which `D1 a` of comment 7218520265 rules.
    let read = PREDICTION_TABLES.forecasts
    check read.mapIt(it.position) == toSeq(1..8)
    check read[0].text == "Its last commit passes `nim r koch check` with 0 findings."
    check read[7].text == "The builder takes 20 to 120 min."
    check read.mapIt(it.confidence.get) == @[0.8, 0.8, 0.75, 0.75, 0.55, 0.9, 0.9, 0.9]
    check read[0 .. 4].allIt(it.estimate.isNone)
    check read[5].estimate == some(Estimate(low: 5e6, median: 15e6, high: 45e6,
      unit: UnitNumber.Tokens))
    check read[6].estimate == some(Estimate(low: 2.5, median: 7, high: 20, unit: UnitNumber.Cost))
    check read[7].estimate == some(Estimate(low: 20, median: 50, high: 120, unit: UnitNumber.Time))
    check PREDICTION_TABLES.findingsPrediction.len == 0  # each claim has its criterion
    check heldBlock(PREDICTION_TABLES).len == 0

    # Hook skips sentence above each table: block with no label or sentence reads same claims.
    var bare = PREDICTION_TABLES
    for line in PREDICTION_TABLES.splitLines:
      if line.startsWith("**Judgements.**") or line.startsWith("**Estimates.**") or
          line == "its 90% range.":
        bare = bare.replace(line & "\n", "")
    check bare != PREDICTION_TABLES
    check bare.forecasts == read

    # Rows 2, 4 and 5 of reflection as posted quote part of their claim.
    #   So each is refused, as D5 b of #969 refuses part of claim.
    #   Whole quotes pass.
    let refusals = heldReflection(PREDICTION_TABLES, REFLECTION_TABLES_POSTED)
    check refusals.len == 3
    for k, (part, _) in QUOTES_PART:
      check refusals[k] == "row of table of judgements or estimates of reflection names claim " &
        "of `## Prediction` block that call took by its number under `#`, and quotes that " &
        "claim whole, or holds `No prediction` (GUIDE.md, Prediction, critic and reflection); " &
        "got `" & $[2, 4, 5][k] & "` and `" & part & "`"
    check heldReflection(PREDICTION_TABLES, REFLECTION_TABLES_POSTED.fixed).len == 0


  test "value of cell reads its marks of unit and scale, and nothing past them (7194411522)":
    # Domain: each mark of cost, form of digits, scale and mark of time.
    #   Each stands as cells of estimate and opening of result write it.
    #   `M` of million and `m` of minutes differ by case.
    const
      costs = ["", "$"]
      digits = [("5", 5.0), ("0.5", 0.5), ("1,500", 1500.0), ("12.25", 12.25)]
      scales = [("", 1.0), ("k", 1e3), ("M", 1e6)]
      times = [("", 1.0), (" s", 1.0 / 60), (" min", 1.0), (" h", 60.0)]
    var count = 0
    for cost in costs:
      for (written, amount) in digits:
        for (scale, factor) in scales:
          for (time, minutes) in times:
            let cell = cost & written & scale & time
            if cost.len > 0 and time.len > 0:
              check cell.valueAt.isNone  # cost and time at once
              continue
            let value = cell.valueAt
            check value.isSome and value.get.stop == cell.len
            check value.get.amount.isNear(amount * factor * minutes)
            check value.get.unit == (if cost.len > 0: UnitNumber.Cost
              elif time.len > 0: UnitNumber.Time else: UnitNumber.Unspecified)
            check (cell & ", inside").valueAt == value  # result opens with value
            if time.len == 0: check (cell & "x").valueAt.isNone  # letter runs on
            else: check (cell & "x").valueAt.get.stop == cell.len - time.len  # word, no symbol
            if scale.len + time.len > 0: check (cell & "0").valueAt.isNone  # digit runs on
            inc count
    check count == 2 * 4 * 3 * 4 - 4 * 3 * 3  # each form but those of cost and time at once
    check "39.1M".valueAt.get.amount == 39_100_000.0  # point moves before parse, so exact
    check "39,100,000".valueAt.get.amount == "39.1M".valueAt.get.amount
    check "1.2345k".valueAt.get.amount == 1234.5
    for cell in ["", "$", "k", "m", "~5", "-5", " 5", "$m5", "five"]:
      check cell.valueAt.isNone
    check "5 m".valueAt.isNone  # `m` after space is metre of SI, so cell `5 m` has no value
    check "1,23".valueAt.isNone  # comma before digit that opens no group runs on (#1028)


  test "estimate takes unit of its cells, in one unit, rising (7194411522 of #1028)":
    func estimate(text: string, cells: array[3, string]): Option[Estimate] =
      ## Read estimate of claim under test of block whose claim under test holds text with cells.
      let tested = numberEstimate(text, cells)
      blockEstimate(text, cells).forecasts.filterIt(it.position == tested)[0].estimate
    check estimate("~2 tokens.", ["1", "2", "3"]).get.unit == UnitNumber.Tokens
    check estimate("~2 TOKENS.", ["1", "2", "3"]).get.unit == UnitNumber.Tokens  # any case
    check estimate("Tokens: ~2.", ["1", "2", "3"]).get.unit == UnitNumber.Tokens
    check estimate("~2 findings.", ["1", "2", "3"]).get.unit == UnitNumber.Count
    check estimate("~2 tokenset.", ["1", "2", "3"]).get.unit == UnitNumber.Count  # no word
    check estimate("~2 token.", ["1", "2", "3"]).get.unit == UnitNumber.Count
    check estimate("~$2 in tokens.", ["$1", "$2", "$3"]).get.unit == UnitNumber.Cost  # cell first
    check estimate("~2 min.", ["1 s", "2 min", "3 h"]) == some(Estimate(low: 1.0 / 60,
      median: 2, high: 180, unit: UnitNumber.Time))
    check estimate("~1M tokens.", ["500k", "1M", "1.5M"]) == some(Estimate(low: 5e5,
      median: 1e6, high: 1.5e6, unit: UnitNumber.Tokens))

    # These cells are each refused, as finding of block, and give no estimate:
    #   Cells of two units.
    #   Cells that do not rise.
    #   Cells that are no whole value.
    let rule = "estimate states its 5th, 50th and 95th percentiles under their columns, each " &
      "cell one value, of one unit, each above one before: `$` for cost, `s`, `min` or `h` after " &
      "space for time, bare number for tokens or count, each scaled by `k` or `M` where it needs " &
      "(GUIDE.md, Prediction, critic and reflection)"
    var refused: seq[array[3, string]] = @[["$1", "2", "3"], ["1 min", "2", "3"],
      ["$1", "2 min", "3 h"],
      ["1", "1", "2"], ["1", "2", "2"], ["2", "2", "2"], ["2k", "1M", "900"],
      ["~1", "2", "3"], ["1 m", "2 min", "3 min"], ["", "2", "3"], ["one", "2", "3"],
      ["1s", "2min", "3h"], ["1m", "2m", "3m"], ["1 min", "2 mins", "3 min"]]
    for cells in [["1 m", "2 m", "3 m"], ["1", "2", "3 findings"], ["$1", "$2", "$3 each"]]:
      refused.add cells  # value of one unit opens each cell, and text runs on past it
    for order in [[1, 3, 2], [2, 1, 3], [2, 3, 1], [3, 1, 2], [3, 2, 1]]:
      refused.add [$order[0], $order[1], $order[2]]  # each order of 1, 2 and 3 but rising
    refused.add ["0", "0", "2"]  # count most likely 0, whose claim is judgement (`D3 a` of #1413)
    for cells in refused:
      check estimate("~2 findings.", cells).isNone
      check heldBlock(blockEstimate("~2 findings.", cells)) ==
        @[rule & "; got `" & cells.join("`, `") & "` for claim `1`"]
    check heldBlock(blockEstimate("1 to 3 findings.", ["1", "2", "3"])).len == 0
    check heldBlock(blockEstimate("0 to 3 findings.", ["0", "1", "3"])).len == 0  # 5th at 0 alone


  test "text of estimate names its 5th and 95th percentiles as range, equal to cells (#1175)":
    # Case as found: text that GUIDE.md wrote before #1175 names its 50th alone, as `~160k`.
    #   Domain:
    #     Range of each unit, with mark of unit on each value or on second alone.
    #     Each bound that differs from its cell, and bounds swapped.
    #     Mark of other unit, and other word between.
    #   Estimate whose cells take refusal takes that finding alone, as test above holds.
    const
      tokens = ["100k", "160k", "300k"]
      costs = ["$0.40", "$0.90", "$2.00"]
      times = ["5 min", "12 min", "30 min"]
      counts = ["3", "6", "11"]
    for (text, cells) in [("The reviewer uses 100k to 300k tokens.", tokens),
        ("The reviewer uses 100,000 to 300,000 tokens.", tokens), ("Tokens: 0.1M to 0.3M.", tokens),
        ("The reviewer costs $0.40 to $2.00.", costs), ("The reviewer costs 0.40 to $2.00.", costs),
        ("The reviewer takes 5 to 30 min.", times), ("The reviewer takes 5 min to 30 min.", times),
        ("The reviewer takes 300 s to 0.5 h.", times),
        ("It ranks 3 to 11 findings, from 6.", counts),
        ("The builder uses 1.5M to 4M tokens.", ["1.5M", "2.5M", "4M"]),
        ("The reviewer takes 30 s to 2 h.", ["30 s", "12 min", "2 h"]),
        ("The builder takes 60 to 246 min.", ["1 h", "2 h", "4.1 h"]),  # 245.99999999999997
        ("The builder takes 498 to 600 min.", ["8.3 h", "9 h", "10 h"])]:  # 498.00000000000006
      check heldBlock(blockEstimate(text, cells)).len == 0
    for (text, cells) in [("The reviewer uses ~160k tokens.", tokens),  # case as found
        ("The reviewer uses 100k to 250k tokens.", tokens),
        ("The reviewer uses 50k to 300k tokens.", tokens),
        ("The reviewer uses 300k to 100k tokens.", tokens),
        ("The reviewer uses 100k-300k tokens.", tokens),
        ("The reviewer uses 100k – 300k tokens.", tokens),
        ("The reviewer uses 100k, to 300k tokens.", tokens),
        ("The reviewer uses 100k up to 300k tokens.", tokens),
        ("The reviewer uses $100k to $300k.", tokens),
        ("The reviewer costs $0.40 to 2.00.", costs), ("The reviewer costs 0.40 to 2.00.", costs),
        ("The reviewer takes 5 to 30 s.", times), ("The reviewer takes 5 to 30.", times),
        ("The reviewer takes 5 to 30 h.", times), ("It ranks 13 to 11 findings.", counts),
        ("It ranks 3 to 11.5 findings.", counts)]:
      check heldBlock(blockEstimate(text, cells)) ==
        @[REFUSAL_RANGE & text & "` for claim `" & $numberEstimate(text, cells) & "`"]
    let empty = heldBlock(blockEstimate("", tokens))  # empty text takes its own finding alone
    check empty.len == 1 and empty[0].startsWith("claim of table states its text under")


  test "each claim of tables takes number of its own, text, confidence and criterion (#1028)":
    func refusal(rule, got: string): string =
      ## Write finding of block that rule states, with what it got.
      rule & " (GUIDE.md, Prediction, critic and reflection); got " & got
    const
      criterion = "claim takes its resolution criterion under `Resolution criterion` in its own row"
      number = "row of table of judgements or estimates of block opens with number of its own " &
        "under `#`, as digits alone, from 1"
      confidence = "judgement states its confidence alone under `%`, as `70%` or `62.5%`"
      text = "claim of table states its text under `Judgement` or `Estimate @ 90%`"
      claim3 = "| 3 | 75% | none | It adds no network call to the start hook. |"
      row3 = claim3 & " No HTTP request in code of `start`. |"

    # Empty criterion, and row that stops before its cell, each leave claim with none (#1466).
    check heldBlock(PREDICTION_TABLES.replace(row3, claim3 & "  |")) ==
      @[refusal(criterion, "none for claim `3`")]
    check rulesHeld(lineUser("Build it.", "human") &
      lineSaid(PREDICTION_TABLES.replace(row3, claim3 & "  |"))) == @["koch.prediction-tables"]
    check heldBlock(PREDICTION_TABLES.replace(row3, claim3)) ==
      @[refusal(criterion, "none for claim `3`")]
    var none = PREDICTION_TABLES
    for line in PREDICTION_TABLES.splitLines:
      if line.startsWith("| ") and line[2] in Digits:
        none = none.replace(line, line[0 .. line[0 .. ^2].rfind('|')] & "  |")
    check none != PREDICTION_TABLES
    check heldBlock(none) == toSeq(1..8).mapIt(refusal(criterion, "none for claim `" & $it & "`"))

    # Number of row is whole number from 1, of its own across both tables.
    const row1 = "| 1 | 80% | none | Its last commit passes `nim r koch check` with 0 findings. |"
    for cell in ["", "0", "#1", "1.", "x", "1 2"]:
      check heldBlock(PREDICTION_TABLES.replace(row1, row1.replace("| 1 |", "| " & cell & " |"))) ==
        @[refusal(number, "`" & cell & "`")]
    check heldBlock(PREDICTION_TABLES.replace("| 6 | The builder", "| 3 | The builder")) ==
      @[refusal(number, "`3`")]

    # Confidence of judgement is percentage alone; text of claim is never empty.
    for cell in ["", "80", "80 %", "(80%)", "eighty", "80%."]:
      check heldBlock(PREDICTION_TABLES.replace("| 1 | 80% |", "| 1 | " & cell & " |")) ==
        @[refusal(confidence, "`" & cell & "` for claim `1`")]
    check heldBlock(PREDICTION_TABLES.replace("| 1 | 80% |", "| 1 | 62.5% |")).len == 0
    check PREDICTION_TABLES.replace("| 1 | 80% |", "| 1 | 62.5% |").forecasts[0].confidence ==
      some(0.625)
    check heldBlock(PREDICTION_TABLES.replace(row1, "| 1 | 80% | none |  |")) ==
      @[refusal(text, "empty cell for claim `1`")]

    # Bullet beside tables is no claim, and block of bullets alone holds none, so it takes floor.
    let bulleted = PREDICTION_TABLES.replace("**Judgements.**",
      "- It holds (60%).\n\n**Judgements.**")
    check bulleted != PREDICTION_TABLES
    check bulleted.forecasts == PREDICTION_TABLES.forecasts and heldBlock(bulleted).len == 0
    check heldBlock("## Prediction\n\n**Subagent:** builder.\n\n- It holds (60%).\n") ==
      @[REFUSAL_FLOOR & "` for last estimates, and `0` for claims beside numbers"]


  test "judgement stands on side its delegate believes, from 51% to 98% (#1117)":
    # Case as found: claim at 40% passed block check on #1117.
    #   It passed against rule of forecasting (GUIDE.md, Prediction, critic and reflection).
    #   Domain: each bound, each side past it.
    const side = "judgement stands on side that its delegate believes, from 51% to 98%"
    for cell in ["0%", "40%", "50%", "50.5%", "98.5%", "99%", "100%"]:
      check heldBlock(PREDICTION_TABLES.replace("| 1 | 80% |", "| 1 | " & cell & " |")) ==
        @[side & " (GUIDE.md, Prediction, critic and reflection); got `" & cell &
          "` for claim `1`"]
    for cell in ["51%", "62.5%", "98%"]:
      check heldBlock(PREDICTION_TABLES.replace("| 1 | 80% |", "| 1 | " & cell & " |")).len == 0
    # Each row takes check of its own, as rows 1 and 5 both past bound show.
    check heldBlock(PREDICTION_TABLES.replace("| 1 | 80% |", "| 1 | 40% |").replace(
      "| 5 | 55% |", "| 5 | 99% |")) == @[
      side & " (GUIDE.md, Prediction, critic and reflection); got `40%` for claim `1`",
      side & " (GUIDE.md, Prediction, critic and reflection); got `99%` for claim `5`",
    ]


  test "judgement names its form alone under `Form`: `some`, `none` or `other` (D2 a of #1515)":
    # Domain: each form, each spelling near one, empty cell, and estimate, which takes none.
    const form = "judgement states its form alone under `Form`: `some` for at least one X, " &
      "`none` for no X or each X, `other` for neither (GUIDE.md, Prediction, critic and " &
      "reflection)"
    check PREDICTION_TABLES.forecasts.mapIt(it.form) == @[FormClaim.None, FormClaim.None,
      FormClaim.None, FormClaim.Some, FormClaim.Some, FormClaim.Unspecified,
      FormClaim.Unspecified, FormClaim.Unspecified]
    for (cell, read) in [("some", FormClaim.Some), ("none", FormClaim.None),
        ("other", FormClaim.Other)]:
      let changed = PREDICTION_TABLES.replace("| 1 | 80% | none |", "| 1 | 80% | " & cell & " |")
      check heldBlock(changed).len == 0
      check changed.forecasts[0].form == read
    for cell in ["", "None", "`none`", "no", "universal", "some none", "none."]:
      let changed = PREDICTION_TABLES.replace("| 1 | 80% | none |", "| 1 | 80% | " & cell & " |")
      check heldBlock(changed) == @[form & "; got `" & cell & "` for claim `1`"]
      check changed.forecasts[0].form == FormClaim.Unspecified


  test "each table of claims of block holds its form whole, its criterion among them (#1466)":
    # Case as found: header one character off its form read as no table (#1028).
    #   It gave no finding at stop of its own turn.
    #   So reflection was refused later, where no block written again serves call.
    #   Domain (GUIDE.md, Prediction, critic and reflection):
    #     Each column of each form dropped or one character off.
    #     Each order of columns.
    #     Table of criteria apart, form that #1466 replaced.
    const
      forms = [
        ("| # | % | Form | Judgement | Resolution criterion |",
          @["#", "%", "Form", "Judgement", "Resolution criterion"]),
        ("| # | Estimate @ 90% | 5th | 50th | 95th | Resolution criterion |",
          @["#", "Estimate @ 90%", "5th", "50th", "95th", "Resolution criterion"]),
      ]
      rule = "table of block whose header holds `#`, `Judgement`, `Estimate @ 90%` or " &
        "`Resolution criterion` holds each column of one form: `#`, `%`, `Form`, `Judgement` " &
        "and `Resolution criterion`, or `#`, `Estimate @ 90%`, `5th`, `50th`, `95th` and " &
        "`Resolution criterion` (GUIDE.md, Prediction, critic and reflection); got `"
    func header(names: openArray[string]): string =
      ## Write header row of names, as table of fixture writes it.
      "| " & names.join(" | ") & " |"
    for (line, names) in [(forms[0][0], @["#", "%", "Form", "Judgements", "Resolution criterion"]),
        (forms[1][0], @["#", "Estimate @90%", "5th", "50th", "95th", "Resolution criterion"])]:
      let changed = PREDICTION_TABLES.tableColumns(line, toSeq(0 ..< names.len), names)
      check heldBlock(changed) == @[rule & names.header & "`"]  # case as found
      # Its rows read none.
      check heldReflection(changed, REFLECTION_TABLES_POSTED.fixed).len > 0

    # Table that drops column of its form, or holds column one character off, takes one finding.
    #   Its rows read as none.
    var count = 0
    for (line, names) in forms:
      for k, column in names:
        let kept = toSeq(0 ..< names.len).filterIt(it != k)
        var offs = @[column & "s", column[0 ..< ^1]]
        if column[0] in Letters: offs.add (if column[0].isUpperAscii: column.toLowerAscii
          else: column.capitalizeAscii)
        let dropped = PREDICTION_TABLES.tableColumns(line, kept)
        check heldBlock(dropped) == @[rule & kept.mapIt(names[it]).header & "`"]
        check dropped.forecasts.len == PREDICTION_TABLES.forecasts.len -
          (if line == forms[0][0]: 5 else: 3)
        for off in offs:
          var named = names
          named[k] = off
          check heldBlock(PREDICTION_TABLES.tableColumns(line, toSeq(0 ..< names.len), named)) ==
            @[rule & named.header & "`"]
          inc count
    check count == 5 * 2 + 6 * 2 + 5  # added, dropped, and case of each opening letter

    # Each order of columns of each form reads same claims, since hook reads columns by name.
    #   Table with extra column, or with no column that names table of claims, reads too.
    for (line, names) in forms:
      var order = toSeq(0 ..< names.len)
      while true:
        let moved = PREDICTION_TABLES.tableColumns(line, order)
        check heldBlock(moved).len == 0
        check moved.forecasts == PREDICTION_TABLES.forecasts
        if not order.nextPermutation: break
    let noted = PREDICTION_TABLES.replace(forms[0][0] & "\n| --- | :---: | :---: | --- | --- |",
      forms[0][0] & " Note |\n| --- | :---: | :---: | --- | --- | --- |")
    check noted != PREDICTION_TABLES
    check heldBlock(noted).len == 0
    check noted.forecasts == PREDICTION_TABLES.forecasts
    check heldBlock(PREDICTION_TABLES.replace("**Working:**",
      "| Option | Cost |\n| --- | --- |\n| a | $1 |\n\n**Working:**")).len == 0

    # Table of criteria apart, form that #1466 replaced, holds no form whole, so it is refused.
    #   Delegate whose block predates #1466 then writes it again once, in form of rows.
    const apart = "| # | Resolution criterion |"
    check heldBlock(PREDICTION_TABLES.replace("**Working:**",
      apart & "\n| --- | --- |\n| 1 | The line. |\n\n**Working:**")) == @[rule & apart & "`"]

    # Whole block of that form takes refusal of each of its three tables, and reads no claim.
    #   So its reflection, read after #1466, quotes no claim (cost in record).
    let
      narrowed = PREDICTION_TABLES.tableColumns(forms[0][0], [0, 1, 3])
      old = narrowed.tableColumns(forms[1][0], [0, 1, 2, 3, 4]).replace("**Working:**",
        apart & "\n| --- | --- |\n| 1 | The line. |\n\n**Working:**")
    check heldBlock(old) == @[rule & "| # | % | Judgement |`",
      rule & "| # | Estimate @ 90% | 5th | 50th | 95th |`", rule & apart & "`"]
    check old.forecasts.len == 0


  test "block holds at most 5 judgements and 5 estimates, and 3 numbers with 2 beside (#1413)":
    # Domain: each count of judgements from 0 to 6, of counts from 0 to 3, and each set of numbers.
    #   Cap refuses block past 5 judgements or 5 estimates, numbers among estimates (`D1 b`).
    #   Floor refuses block that lacks number, or holds fewer than 2 claims beside them (`D2 c`).
    #   Block of no claim holds no table, and takes floor with empty set of numbers.
    const
      units = ["tokens", "cost", "time"]
      count = " | It ranks 3 to 11 findings. | 3 | 6 | 11 | The line. |"
    var held = 0
    for judgements in 0..6:
      for counts in 0..3:
        for mask in 0..7:
          var
            prediction = "## Prediction\n\n**Subagent:** builder of the fix, fresh context.\n\n"
            rows, given: seq[string]
          for number in 1..judgements:
            rows.add "| " & $number & " | 70% | other | The fix holds part " & $number &
              ". | The line. |"
          if rows.len > 0: prediction.add HEADER_JUDGEMENTS & rows.join("\n") & "\n\n"

          # Write each count, then each number that mask holds, after judgements.
          #   Numbers close estimates, as worked example of GUIDE.md writes them.
          rows.setLen 0
          for k in 1..counts: rows.add "| " & $(judgements + k) & count
          for k, row in ROWS_NUMBERS:
            if (mask and (1 shl k)) == 0: continue
            given.add units[k]
            rows.add "| " & $(judgements + counts + given.len) & " " & row
          if rows.len > 0: prediction.add HEADER_ESTIMATES & rows.join("\n") & "\n\n"

          # Hold block to cap and floor, each finding with counts and numbers it echoes.
          var expected: seq[string]
          if judgements > 5 or given.len + counts > 5:
            expected.add REFUSAL_CAP & $judgements & "` judgements and `" & $(given.len + counts) &
              "` estimates"
          let
            units_block = newSeqWith(counts, "count") & given  # Unit of each estimate, in order.
            start = max(0, units_block.len - 3)  # Place of first of last three estimates.
            closing = units_block[start .. ^1]
          if given.len < 3 or judgements + counts < 2:
            expected.add REFUSAL_FLOOR & closing.join(", ") & "` for last estimates, and `" &
              $(judgements + counts) & "` for claims beside numbers"
          check heldBlock(prediction) == expected
          held += int(expected.len == 0)
    check held == 6 * 3 - 3  # 0 to 5 judgements by 0 to 2 counts, less 3 of fewer than 2 beside


  test "only numbers of subagent take tokens and cost, and claim of performance takes time (#1413)":
    # Domain: second estimate of each unit of numbers, and claim of performance in seconds.
    #   Each stands before three numbers, beside two judgements.
    #   Second estimate of tokens or of cost is refused (`D4 a`).
    #   Second estimate of time passes, as claim about performance may take time.
    proc held(extra: string): seq[string] =
      ## Read findings of block whose estimate 3 is row extra, past its `#`.
      var prediction = "## Prediction\n\n**Subagent:** builder of the fix, fresh context.\n\n" &
        HEADER_JUDGEMENTS & "| 1 | 70% | other | The fix holds part 1. | The line. |\n" &
        "| 2 | 60% | other | The fix holds part 2. | The line. |\n\n" & HEADER_ESTIMATES & "| 3 " &
        extra & "\n"
      for k, row in ROWS_NUMBERS: prediction.add "| " & $(k + 4) & " " & row & "\n"
      heldBlock(prediction)
    check held(ROWS_NUMBERS[0]) == @[REFUSAL_SOLE & "2` for `tokens`"]
    check held(ROWS_NUMBERS[1]) == @[REFUSAL_SOLE & "2` for `cost`"]
    check held(ROWS_NUMBERS[2]).len == 0
    check held("| The suite runs in 30 to 90 s. | 30 s | 45 s | 90 s | The line. |").len == 0
    check held("| The page loads in 0.2 to 2 s. | 0.2 s | 0.5 s | 2 s | The line. |").len == 0


  test "three numbers close estimates by number, as tokens, cost and time (`D6 a` of #1413)":
    # Domain: each order of three numbers after count, and count or time of performance after them.
    #   Only order tokens, cost and time closes estimates.
    #   So claim about performance in time takes lower number, and log tells times apart.
    # Case as found (finding 1 of review of #1419): time of performance numbered 6 passed.
    #   It stood above numbers 3 to 5, and hook read rows in order they stand.
    #   Log keeps number of each claim and not its row, so spread took that time as time of call.
    const
      count = "| It ranks 3 to 11 findings. | 3 | 6 | 11 | The line. |"
      performance = "| The suite runs in 30 to 90 s. | 30 s | 45 s | 90 s | The line. |"
      names = ["tokens", "cost", "time"]
    proc held(estimates: seq[string]; numbers: seq[int] = @[]): seq[string] =
      ## Read findings of block of two judgements, then estimates of rows past their `#`.
      ##   Each estimate takes number given, else number after one above it.
      var prediction = "## Prediction\n\n**Subagent:** builder of the fix, fresh context.\n\n" &
        HEADER_JUDGEMENTS & "| 1 | 70% | other | The fix holds part 1. | The line. |\n" &
        "| 2 | 60% | other | The fix holds part 2. | The line. |\n\n" & HEADER_ESTIMATES
      for k, row in estimates:
        let number = (if numbers.len > 0: numbers[k] else: k + 3)
        prediction.add "| " & $number & " " & row & "\n"
      heldBlock(prediction)
    var order = @[0, 1, 2]
    while true:
      let found = held(@[count] & order.mapIt(ROWS_NUMBERS[it]))
      if order == @[0, 1, 2]: check found.len == 0
      else: check found == @[REFUSAL_FLOOR & order.mapIt(names[it]).join(", ") &
        "` for last estimates, and `3` for claims beside numbers"]
      if not order.nextPermutation: break
    check held(@ROWS_NUMBERS & count) ==
      @[REFUSAL_FLOOR & "cost, time, count` for last estimates, and `3` for claims beside numbers"]
    check held(@ROWS_NUMBERS & performance) ==
      @[REFUSAL_FLOOR & "cost, time, time` for last estimates, and `3` for claims beside numbers"]
    check held(@[performance] & @ROWS_NUMBERS).len == 0
    check held(@[performance] & @ROWS_NUMBERS, @[6, 3, 4, 5]) ==
      @[REFUSAL_FLOOR & "cost, time, time` for last estimates, and `3` for claims beside numbers"]
    check held(@ROWS_NUMBERS & performance, @[4, 5, 6, 3]).len == 0


  test "number under `#` of each table of claims of block is digits alone, from 1 (#1028)":
    # Case as found (finding 5 of critic of follow-up round): row `6.` of criteria by `6` passed.
    #   So two criteria could name one claim.
    #   Each criterion stands in row of its claim since #1466, so rows of claims alone take law.
    #   Domain: each cell that is no digits alone, or 0, under `#` of each table of claims of
    #   block.
    const
      number = "row of table of judgements or estimates of block opens with number of its own " &
        "under `#`, as digits alone, from 1 (GUIDE.md, Prediction, critic and reflection); got `"
      row7 = "| 7 | The builder costs $2.50 to $20.00. | $2.50 | $7.00 | $20.00 |"
    var count = 0
    for cell in ["", "0", "6.", "#6", "x", "6 7", "-6", "+6", "6a", "(6)", "６"]:
      check heldBlock(PREDICTION_TABLES.replace(row7, row7.replace("| 7 |", "| " & cell & " |"))) ==
        @[number & cell & "`"]
      inc count
    check count == 11
    check heldBlock(PREDICTION_TABLES.replace(row7, row7.replace("| 7 |", "| 06 |"))) ==
      @[number & "06`"]  # digits alone read past leading zero, so claim 6 is named twice
    check heldBlock(PREDICTION_TABLES).len == 0


  test "block is held at stop of its turn, and block written again later serves call (#1028)":
    # Delegate writes block again in reply, which is later turn, so block of that turn serves call.
    let
      broken = PREDICTION_TABLES.replace("| 1 | 80% |", "| 1 | 80 |")
      text = lineUser("Build it.", "human") & lineSaid(broken) &
        lineSaid(PREDICTION_TABLES) &
        lineUser("<task-notification>timer</task-notification>", "task-notification") &
        linesAgent("builder") & lineSaid("Started.")
      subagents = text.toEntries.toSubagents
    check heldBlock(broken).len == 1
    check subagents.predictions.len == 2
    check subagents.blocksTaken(KINDS) == @[some(1)]
    check blocksHeld(text).len == 0  # broken block stands in earlier turn


  test "row of reflection quotes claim by its number and its text (7200557915 of #1028)":
    let whole = REFLECTION_TABLES_POSTED.fixed
    const three = "It adds no network call to the start hook."
    check heldReflection(PREDICTION_TABLES, whole.replace("| 3 | ✅ |", "| 4 | ✅ |")) ==
      @[refusalRow("4", three)]  # number of other claim
    check heldReflection(PREDICTION_TABLES, whole.replace("| 3 | ✅ |", "| 9 | ✅ |")) ==
      @[refusalRow("9", three)]  # number of no claim
    check heldReflection(PREDICTION_TABLES, whole.replace("| 3 | ✅ |", "| three | ✅ |")) ==
      @[refusalRow("three", three)]
    check heldReflection(PREDICTION_TABLES, whole.replace(three, "It adds no network call.")) ==
      @[refusalRow("3", "It adds no network call.")]
    check heldReflection(PREDICTION_TABLES, whole.replace(three,
      three.replace(" ", "   "))).len == 0  # each run of whitespace reads as one space
    const eight = "The builder takes 20 to 120 min."
    check heldReflection(PREDICTION_TABLES, whole.replace("| 8 | ✅ | " & eight,
      "| 7 | ✅ | " & eight)) == @[refusalRow("7", eight)]
    check heldReflection(PREDICTION_TABLES, whole.replace("| 3 | ✅ | 75% | " & three,
      "| 3 | ✅ | 75% | ")) == @["row of table of judgements or estimates of reflection names " &
      "claim of `## Prediction` block that call took by its number under `#`, and quotes that " &
      "claim whole, or holds `No prediction` (GUIDE.md, Prediction, critic and reflection); " &
      "got empty cell in row `3`"]

    # Missed prediction holds `No prediction`, whatever its number, with its cause.
    #   Reflection with no table of claims, and table with no row, are refused.
    let missed = "## Reflection\n\n| # | State | % | Judgement | Result | Cause |\n" &
      "| --- | --- | --- | --- | --- | --- |\n| – | 🚫 | – | No prediction | It ran. | " &
      "I started it before its block. |\n"
    check heldReflection(PREDICTION_TABLES, missed).len == 0
    check heldReflection(PREDICTION_TABLES, "## Reflection\n\nNone.\n") == @[REFUSAL_NO_TABLE]
    check heldReflection(PREDICTION_TABLES, "## Reflection\n\n| # | State | Estimate @ 90% | " &
      "Result |\n| --- | --- | --- | --- |\n") == @["table of reflection holds row under its " &
      "header; got none under `| # | State | Estimate @ 90% | Result |`"]


  test "miss, and hit at 60% or less, says under `Cause` why claim missed or was doubted (#1216)":
    # Case as found (review of #1218): rule said cause tells why forecast was wrong.
    #   Hit at 55% was not wrong.
    #   `-` passed as cause, which log kept.
    #   Domain, each with cause, with empty cell, placeholder, and no cell or column:
    #     Hit at 55% of fixture, and at each side of bound of 60%.
    #     Miss of judgement above bound, and miss of estimate.
    #   Hit above bound, claim that waits and claim annulled need none.
    #     Reason: GUIDE.md asks cause of miss and of hit at 60% or less alone.
    let whole = REFLECTION_TABLES_POSTED.fixed
    const ruled = "row of reflection marked 🚫, or marked ✅ at 60% or less, says under `Cause` " &
      "why claim missed, or why delegate doubted it, so log keeps cause (GUIDE.md, Prediction, " &
      "critic and reflection); got `"
      ## Open finding of row that needs cause, up to cell it read.
    func refusal(number: string, cell = ""): string =
      ## Write finding of row that needs cause, whose cell under `Cause` gives none.
      ruled & cell & "` under `Cause` for claim `" & number & "`"
    const cause = "I doubted that the critic checks each claim against its evidence."
    let
      five = whole.splitLines.filterIt(it.startsWith("| 5 |"))[0]
      empty = whole.replace(five, five.replace(cause, ""))
      short = whole.replace(five, five.replace(" " & cause & " |", ""))
      unheaded = short.replace("| Result | Cause |\n| --- | :---: | :---: | --- | --- | --- |",
        "| Result |\n| --- | :---: | :---: | --- | --- |")
    check heldReflection(PREDICTION_TABLES, whole).len == 0
    check heldReflection(PREDICTION_TABLES, empty) == @[refusal("5")]
    check heldReflection(PREDICTION_TABLES, short) == @[refusal("5")]  # row ends before cell
    check unheaded != short
    check heldReflection(PREDICTION_TABLES, unheaded) == @[refusal("5")]  # table of no column

    # Placeholder gives no cause, in either case and with full stop, as sentinel of absence (IV.4).
    for placeholder in ["-", "—", "N/A", "None."]:
      check heldReflection(PREDICTION_TABLES, whole.replace(cause, placeholder)) ==
        @[refusal("5", placeholder)]

    # Bound holds itself, by confidence that block states, and never by cell of row.
    for (stated, found) in [("60%", @[refusal("5")]), ("61%", newSeq[string]())]:
      check heldReflection(PREDICTION_TABLES.replace("| 5 | 55% |", "| 5 | " & stated & " |"),
        empty) == found
    let stated = empty.replace("| 5 | ✅ | 55% |", "| 5 | ✅ | 61% |")
    check heldReflection(PREDICTION_TABLES, stated) == @[refusal("5")]

    # Miss above bound needs cause, and hit above bound and annulled need none.
    #   Claim that waits holds none, as cause there marks miss under wrong state (#1425).
    let three = whole.splitLines.filterIt(it.startsWith("| 3 |"))[0]
    for (state, found) in [("✅", newSeq[string]()), ("🚫", @[refusal("3")]),
        ("➖", newSeq[string]()), ("⬜", newSeq[string]())]:
      let
        marked = three.replace("| ✅ |", "| " & state & " |")
        opened = (if state == "⬜": @[REFUSAL_OPEN & "I read `main`.` under `Cause` and " &
          "``start` reads nimble files alone.` under `Result` for claim `3`"] else: @[])
      check heldReflection(PREDICTION_TABLES, whole.replace(three, marked)) == found
      check heldReflection(PREDICTION_TABLES, whole.replace(three, marked & " I read `main`. |")) ==
        opened

    # Miss of estimate needs cause too.
    let
      six = whole.splitLines.filterIt(it.startsWith("| 6 |"))[0]
      missed = six.replace("| ✅ |", "| 🚫 |").replace("39.1M, inside", "46M ↑")
    check heldReflection(PREDICTION_TABLES, whole.replace(six, missed)).len == 0
    check heldReflection(PREDICTION_TABLES, whole.replace(six,
      missed.replace("It read the whole record.", ""))) == @[refusal("6")]

    # Row of `No prediction` gives its cause under `Cause` too (7466945693 of #1216).
    #   Yet log keeps no row of it.
    #   Empty cell, placeholder and row that ends before cell are refused.
    const started = "I started it before its block."
    let unpredicted = whole.replace(five, five & "\n| – | 🚫 | – | No prediction | It ran. | " &
      started & " |")
    check heldReflection(PREDICTION_TABLES, unpredicted).len == 0
    for cell in ["", "-", "None."]:
      check heldReflection(PREDICTION_TABLES, unpredicted.replace(started, cell)) ==
        @[ruled & cell & "` under `Cause` for `No prediction` in row `6`"]
    check heldReflection(PREDICTION_TABLES, unpredicted.replace(" " & started & " |", "")) ==
      @[ruled & "` under `Cause` for `No prediction` in row `6`"]  # row ends before cell


  test "cell under `State` of each row opens with state of claim GUIDE.md gives (#1420)":
    # Case as found (#1420): claim 1 of call `toolu_01UQxagPTtMvP3aukm3Frxea` was marked ❌.
    #   Hook passed it, and log kept no row of it.
    #   Domain: each state of GUIDE.md, with variation selector and without.
    #     Then mark outside guide, empty cell, word, and mark after word.
    #     Then ⏸️, which marks row of sign-off set aside, and no claim (#1425).
    #     Each in row of judgement, of estimate, and of `No prediction`.
    let
      whole = REFLECTION_TABLES_POSTED.fixed
      three = whole.splitLines.filterIt(it.startsWith("| 3 |"))[0]
      five = whole.splitLines.filterIt(it.startsWith("| 5 |"))[0]
      six = whole.splitLines.filterIt(it.startsWith("| 6 |"))[0]
    const ruled = "cell under `State` of each row of reflection opens with state of claim: " &
      "✅, 🚫, ⬜ or ➖ (GUIDE.md, Prediction, critic and reflection); got `"
      ## Open finding of row whose state opens with no state of claim, up to cell it read.
    proc marked(state: string): array[3, (string, string)] =
      ## Write reflection with row of each form marked `state`, beside place its finding names.
      ##   Miss takes cause, and miss of estimate takes arrow of its side, so each state passes.
      ##   Claim that waits takes neither (`RULE_OPEN`), so it passes too.
      let outcome = (if state.startsWith(MARKER_MISS): "46M ↑" else: "39.1M, inside")
      [
        (whole.replace(three, three.replace("| ✅ |", "| " & state & " |") & " " & state.cause &
          " |"), "for claim `3`"),
        (whole.replace(six, six.dropCause(state).replace("| ✅ |", "| " & state & " |")
          .replace("39.1M, inside", outcome)), "for claim `6`"),
        (whole.replace(five, five & "\n| – | " & state & " | – | No prediction | It ran. | " &
          state.cause & " |"), "for `No prediction` in row `6`"),
      ]
    for state in ["✅", "🚫", "⬜", "⬜️", "➖"]:
      for (reflection, _) in marked(state):
        check heldReflection(PREDICTION_TABLES, reflection).len == 0
    for state in ["❌", "", "☑️", "✔️", "held", "held ✅", "⏸", "⏸️"]:
      for (reflection, place) in marked(state):
        check heldReflection(PREDICTION_TABLES, reflection) ==
          @[ruled & state & "` under `State` " & place]


  test "row marked ⬜ holds no cause and no arrow, as only claim with result holds them (#1425)":
    # Cause and arrow mark claim with result, so ⬜ row that holds either is miss under wrong state.
    #   Log keeps row marked ⬜ as claim that waits, so such miss would leave figures in silence.
    #   Domain: ⬜ and ⬜️, with cause, arrow, both or neither.
    #     Each in row of judgement, of estimate, and of `No prediction`.
    #   Row of `No prediction` with no cause passes, as log keeps no row of it (choice).
    let
      whole = REFLECTION_TABLES_POSTED.fixed
      three = whole.splitLines.filterIt(it.startsWith("| 3 |"))[0]
      five = whole.splitLines.filterIt(it.startsWith("| 5 |"))[0]
      six = whole.splitLines.filterIt(it.startsWith("| 6 |"))[0]
    for state in ["⬜", "⬜️"]:
      let
        judged = three.replace("| ✅ |", "| " & state & " |")
        estimated = six.dropCause(state).replace("| ✅ |", "| " & state & " |")
        missing = five & "\n| – | " & state & " | – | No prediction | It ran. | "
      check heldReflection(PREDICTION_TABLES, whole.replace(three, judged & "  |")).len == 0
      check heldReflection(PREDICTION_TABLES, whole.replace(three, judged & " It ran long. |")) ==
        @[REFUSAL_OPEN & "It ran long.` under `Cause` and `" & "`start` reads nimble files " &
          "alone.` under `Result` for claim `3`"]  # cause of miss
      check heldReflection(PREDICTION_TABLES, whole.replace(six, estimated)).len == 0
      check heldReflection(PREDICTION_TABLES, whole.replace(six,
        estimated.replace("39.1M, inside", "46M ↑"))) ==
        @[REFUSAL_OPEN & "` under `Cause` and `46M ↑` under `Result` for claim `6`"]  # arrow
      check heldReflection(PREDICTION_TABLES, whole.replace(six,
        six.replace("| ✅ |", "| " & state & " |").replace("39.1M, inside", "46M ↑"))) ==
        @[REFUSAL_OPEN & "It read the whole record.` under `Cause` and `46M ↑` under `Result` " &
          "for claim `6`"]  # both
      check heldReflection(PREDICTION_TABLES, whole.replace(five, missing & " |")).len == 0
      check heldReflection(PREDICTION_TABLES, whole.replace(five, missing & "It ran long. |")) ==
        @[REFUSAL_OPEN & "It ran long.` under `Cause` for `No prediction` in row `6`"]


  test "each table of claims of reflection holds its form whole (7200557915 of #1028)":
    # Case as found: `| # | State | Estimate | Result |` read as no table and gave no finding.
    #   So log lost three estimates.
    #   Domain (GUIDE.md, Prediction, critic and reflection):
    #     Each column of each form dropped or one character off.
    #     Each order of columns.
    #     Table that names no form.
    const
      forms = [  # header of fixture, then columns of form, which leave `Cause` out (#1216)
        ("| # | State | % | Judgement | Result | Cause |",
          @["#", "State", "%", "Judgement", "Result"]),
        ("| # | State | Estimate @ 90% | Result | Cause |",
          @["#", "State", "Estimate @ 90%", "Result"]),
      ]
      rule = "table of reflection whose header holds `#`, `Judgement` or `Estimate @ 90%` holds " &
        "each column of one form: `#`, `State`, `%`, `Judgement` and `Result`, or `#`, `State`, " &
        "`Estimate @ 90%` and `Result` (GUIDE.md, Prediction, critic and reflection); got `"
    func header(names: openArray[string]): string =
      ## Write header row of names, as table of fixture writes it.
      "| " & names.join(" | ") & " |"
    let
      whole = REFLECTION_TABLES_POSTED.fixed
      found = whole.tableColumns(forms[1][0], toSeq(0 ..< 4), ["#", "State", "Estimate", "Result"])
    check heldReflection(PREDICTION_TABLES, found) ==
      @[rule & "| # | State | Estimate | Result |`"]  # case as found
    check found.rowsReflection.len == 5  # its rows read as none
    let alone = "## Reflection\n\n" & found[found.find("| # | State | Estimate |") .. ^1]
    check heldReflection(PREDICTION_TABLES, alone) == @[rule & "| # | State | Estimate | Result |`"]

    # Table that drops column of its form, or holds column one character off, takes one finding.
    #   Its rows read as none.
    var count = 0
    for (line, names) in forms:
      for k, column in names:
        let kept = toSeq(0 ..< names.len).filterIt(it != k)
        var offs = @[column & "s", column[0 ..< ^1]]
        if column[0] in Letters: offs.add column.toLowerAscii
        let dropped = whole.tableColumns(line, kept)
        check heldReflection(PREDICTION_TABLES, dropped) == @[rule & kept.mapIt(names[it]).header &
          "`"]
        check dropped.rowsReflection.len == (if line == forms[0][0]: 3 else: 5)
        for off in offs:
          var named = names
          named[k] = off
          let changed = whole.tableColumns(line, toSeq(0 ..< names.len), named)
          check heldReflection(PREDICTION_TABLES, changed) == @[rule & named.header & "`"]
          inc count
    check count == 5 * 2 + 4 * 2 + 3 + 3  # added, dropped, and case of each opening letter

    # Each order of columns reads same rows, since hook reads columns by name.
    #   Table with no column that names form reads as before.
    #   Column `Cause` stays last, so row 5 keeps cause that its hit at 55% needs.
    for (line, names) in forms:
      var order = toSeq(0 ..< names.len)
      while true:
        let moved = whole.tableColumns(line, order & @[names.len])
        check heldReflection(PREDICTION_TABLES, moved).len == 0
        check moved.rowsReflection == whole.rowsReflection
        if not order.nextPermutation: break
    check heldReflection(PREDICTION_TABLES, whole & "\n| Test | Result |\n| --- | --- |\n" &
      "| suites | pass |\n").len == 0


  test "table of claims is one whose header holds column GUIDE.md names for block or reflection":
    # Case as found (finding 4 of critic of follow-up round, #1028).
    #   Reflection that adds `| # | Cause |` was refused.
    #     Yet GUIDE.md named no table of claims by `#`.
    #   `| Claim | Resolution criterion | Met |` was refused by rule that names no
    #       `Resolution criterion`.
    #   Domain: each column of each form, and column of none, with other column.
    #     Each is added to block and reflection.
    const
      guide = staticRead("../../../../GUIDE.md")
      block_naming = ["#", "Judgement", "Estimate @ 90%", "Resolution criterion"]
      reflection_naming = ["#", "Judgement", "Estimate @ 90%"]
      form_block = "table of block whose header holds `#`, `Judgement`, `Estimate @ 90%` or " &
        "`Resolution criterion` holds each column of one form: `#`, `%`, `Form`, `Judgement` " &
        "and `Resolution criterion`, or `#`, `Estimate @ 90%`, `5th`, `50th`, `95th` and " &
        "`Resolution criterion` (GUIDE.md, Prediction, critic and reflection); got `"
      form_reflection = "table of reflection whose header holds `#`, `Judgement` or " &
        "`Estimate @ 90%` holds each column of one form: `#`, `State`, `%`, `Judgement` and " &
        "`Result`, or `#`, `State`, `Estimate @ 90%` and `Result` (GUIDE.md, Prediction, critic " &
        "and reflection); got `"
    check "**A table of a block is a table of claims where its header holds `#`, `Judgement`, " &
      "`Estimate @ 90%` or `Resolution criterion`.** A table of a reflection is one where its " &
      "header holds `#`, `Judgement` or `Estimate @ 90%`." in guide.collapsed
    let whole = REFLECTION_TABLES_POSTED.fixed
    check heldReflection(PREDICTION_TABLES, whole & "\n| # | Cause |\n| --- | --- |\n| 5 | The " &
      "critic read the evidence. |\n") == @[form_reflection & "| # | Cause |`"]  # case as found
    check heldReflection(PREDICTION_TABLES, whole & "\n| Claim | Resolution criterion | Met |\n" &
      "| --- | --- | --- |\n| 5 | The report names such a claim. | yes |\n").len == 0
    var count = 0
    for column in ["#", "Judgement", "Estimate @ 90%", "Resolution criterion", "%", "State",
        "Result", "5th", "Cause"]:
      let
        table = "| " & column & " | Note |\n| --- | --- |\n| 5 | A note. |\n"
        in_block = heldBlock(PREDICTION_TABLES.replace("**Working:**", table & "\n**Working:**"))
        in_reflection = heldReflection(PREDICTION_TABLES, whole & "\n" & table)
      check in_block == (if column in block_naming: @[form_block & "| " & column & " | Note |`"]
        else: @[])
      check in_reflection == (if column in reflection_naming:
        @[form_reflection & "| " & column & " | Note |`"] else: @[])
      count += int(column in block_naming) + int(column in reflection_naming)
    check count == 4 + 3

    # Each refusal that turns on table of claims names each column that makes one there.
    for (refusal, naming) in [(form_block, @block_naming), (form_reflection, @reflection_naming),
        (REFUSAL_NO_TABLE, @reflection_naming)]:
      let named = refusal[0 ..< refusal.find("(GUIDE.md")]
      check naming.allIt("`" & it & "`" in named)
      check ("`Resolution criterion`" in named) == ("Resolution criterion" in naming)


  test "value of time takes symbol of SI after one space, and refuses glued mark and `m` (#1090)":
    # Case as found: D2 b on #1090 rules marks of SI, as SI Brochure (5.4.3) writes them.
    #   So `12m`, which SI reads as metre, takes refusal.
    #   Domain:
    #     Each symbol after space, and each glued.
    #     `m` after space.
    #     Word of time, and cost with time.
    #     Each in result of estimate of time.
    for (cell, minutes) in [("30 s", 0.5), ("12 min", 12.0), ("2 h", 120.0),
        ("1.5 h, inside", 90.0)]:
      let value = cell.valueAt
      check value.get.unit == UnitNumber.Time
      check abs(value.get.amount - minutes) < 1e-9
      check abs(cell.outcomeResult(UnitNumber.Time).get - minutes) < 1e-9
    check "12 min".valueAt.get.stop == "12 min".len
    for cell in ["30s", "12m", "12min", "2h", "12 m", "$1.10 min", "12 mins", "12 minutes",
        "12 min5"]:
      check cell.outcomeResult(UnitNumber.Time).isNone
    check "$1.10 min".valueAt.isNone  # cost takes no time


  test "result of estimate hit or missed opens with its value in unit of its cells (#1028)":
    # Domain: each state, against each form of result of each unit of case as found.
    let whole = REFLECTION_TABLES_POSTED.fixed
    const
      rule = "cell under `Result` of estimate marked ✅ or 🚫 opens with its value in unit of " &
        "its cells: `$` for cost, `s`, `min` or `h` after space for time, bare number for tokens " &
        "or count " &
        "(GUIDE.md, Prediction, critic and reflection)"
      forms = [
        ("| 6 |", "39.1M, inside", @["39.1M, inside", "39,100,000, inside", "39100000"],
          @["inside", "$39.1M, inside", "39.1m, inside", "~39.1M"]),
        ("| 7 |", "$14.40, inside", @["$14.40, inside", "$14.4"],
          @["14.40, inside", "inside", "$14.40m", "14.40$"]),
        ("| 8 |", "47 min, inside", @["47 min, inside", "2820 s, inside", "0.8 h"],
          @["47, inside", "47min, inside", "47m, inside", "47 m, inside", "47M, inside",
          "$47 min"]),
      ]
    for (row, written, held, refused) in forms:
      for state in ["✅", "🚫", "➖", "⬜"]:
        let line = whole.splitLines.filterIt(it.startsWith(row))[0]
        for cell in held & refused:
          let
            changed = line.dropCause(state).replace("| ✅ |", "| " & state & " |")
              .replace(written, cell)
            found = heldReflection(PREDICTION_TABLES, whole.replace(line, changed))
          if cell in refused and state in ["✅", "🚫"]:
            check found == @[rule & "; got `" & cell & "` for claim `" & row[2 .. ^3] & "`"]
          elif state == "🚫":  # value lies inside range, so miss takes refusal of its side (#1175)
            check found == @[REFUSAL_ARROW & cell & "` for claim `" & row[2 .. ^3] & "`"]
          else: check found.len == 0


  test "result of estimate takes arrow of its side on miss, and none on hit (`D2 b` of #1175)":
    # Domain: value on each bound, inside, above and below range of each unit of fixture.
    #   Each stands under each state, with each mark after it:
    #     None.
    #     Arrow after space or glued, and two arrows.
    #     Word that GUIDE.md drops, which hook passes, as ruling names arrows alone.
    #   Claim that waits holds no arrow, so ⬜ with arrow takes refusal of open row (#1425).
    let whole = REFLECTION_TABLES_POSTED.fixed
    const
      rows = [("| 6 |", "39.1M, inside", @["5M", "39.1M", "45M"], "45.1M", "4.9M"),
        ("| 7 |", "$14.40, inside", @["$2.50", "$14.40", "$20.00"], "$20.01", "$2.49"),
        ("| 8 |", "47 min, inside", @["20 min", "47 min", "2 h"], "121 min", "1199 s")]
      marks = ["", " ↑", " ↓", "↑", "↓", " ↑ ↓", ", inside", ", inside ↑", ", ↑"]
    var held = 0
    for (row, written, inside, above, below) in rows:
      let line = whole.splitLines.filterIt(it.startsWith(row))[0]
      for (value, side) in inside.mapIt((it, "")) & @[(above, "↑"), (below, "↓")]:
        for state in ["✅", "🚫", "➖", "⬜"]:
          for mark in marks:
            let
              cell = value & mark
              changed = line.dropCause(state).replace("| ✅ |", "| " & state & " |")
                .replace(written, cell)
              found = heldReflection(PREDICTION_TABLES, whole.replace(line, changed))
              is_arrowed = "↑" in mark or "↓" in mark
              is_held = state == "➖" or (state == "⬜" and not is_arrowed) or
                (if side.len == 0: state == "✅" and mark in ["", ", inside"]
                 else: state == "🚫" and mark.strip == side)
            if is_held: check found.len == 0
            elif state == "⬜":
              check found == @[REFUSAL_OPEN & "` under `Cause` and `" & cell &
                "` under `Result` for claim `" & row[2 .. ^3] & "`"]
            else: check found == @[REFUSAL_ARROW & cell & "` for claim `" & row[2 .. ^3] & "`"]
            held += int(is_held)
    check held == 3 * (3 * 2 + 2 + 2 + 5 * marks.len + 5 * 2)  # ⬜ holds no arrow

    # Bound and result of other symbols that convert inexactly read as one.
    #   E.g. `4.1 h` reads 245.99999999999997 minutes, and `8.3 h` 498.00000000000006.
    #     Source: finding 1 of review of #1177.
    #   Word between value and arrow leaves arrow after no value, so miss of count takes refusal.
    proc reflected(text: string, cells: array[3, string], state, cell: string): seq[string] =
      ## Read findings of reflection whose one row of state and cell quotes block of one estimate.
      ##   Row holds cause that miss needs (#1216).
      heldReflection(blockEstimate(text, cells), "## Reflection\n\n| # | State | Estimate @ 90% " &
        "| Result | Cause |\n| --- | --- | --- | --- | --- |\n| 1 | " & state & " | " & text &
        " | " & cell & " | It ran long. |\n")
    for (text, cells, bound, past, side) in [
        ("The builder takes 60 to 246 min.", ["1 h", "2 h", "4.1 h"], "246 min", "247 min", "↑"),
        ("The builder takes 498 to 600 min.", ["8.3 h", "9 h", "10 h"], "498 min", "497 min",
        "↓")]:
      check reflected(text, cells, "✅", bound).len == 0
      check reflected(text, cells, "🚫", past & " " & side).len == 0
      check reflected(text, cells, "🚫", bound & " " & side) ==
        @[REFUSAL_ARROW & bound & " " & side & "` for claim `1`"]
    const counted = ("It ranks 3 to 11 findings.", ["3", "6", "11"])
    check reflected(counted[0], counted[1], "✅", "11 findings").len == 0
    check reflected(counted[0], counted[1], "🚫", "12 ↑").len == 0
    check reflected(counted[0], counted[1], "🚫", "12 findings ↑") ==
      @[REFUSAL_ARROW & "12 findings ↑` for claim `1`"]


  test "value reads scale and groups after one space, and result refuses what space leaves (#1028)":
    # Case as found: `39.1 M, inside`, `39.1 million, inside` and `39 100 000, inside` took 39.1 or
    #     39, since space ended value.
    #   Choice: each reads whole.
    #     It does so since refusal of such result costs reply that writes reflection again.
    #   Domain:
    #     Each form of digits, and each scale after one space in each case.
    #     Groups after spaces.
    #     Digit, letter or word of time after space.
    for cell in ["39.1 M, inside", "39.1 million, inside", "39 100 000, inside"]:
      check cell.valueAt.get.amount == 39_100_000.0  # case as found
      check cell.valueAt.get.stop == cell.find(',')
    const
      digits = [("5", 5.0), ("0.5", 0.5), ("12.25", 12.25), ("1,500", 1500.0), ("1 500", 1500.0)]
      scales = [("k", 1e3), ("M", 1e6), ("thousand", 1e3), ("Thousand", 1e3), ("million", 1e6),
        ("MILLION", 1e6), ("billion", 1e9)]
    for (written, amount) in digits:
      check written.valueAt.get.amount == amount and written.valueAt.get.stop == written.len
      for (scale, factor) in scales:
        let cell = written & " " & scale
        check cell.valueAt.get.amount.isNear(amount * factor)
        check (cell & ", inside").valueAt.get.stop == cell.len
        check ("$" & cell).valueAt.get.unit == UnitNumber.Cost
        check (cell & "s").valueAt.get.stop == written.len  # word runs on, so no scale
        check (cell & "0").valueAt.isNone  # digit runs on
    check "1 00".valueAt.get.stop == 1  # group holds three digits
    check "1 0000".valueAt.get.stop == 1
    check "1,000 000".valueAt.get.stop == 5  # one mark of group to value; result refuses rest
    check "1 000,000".valueAt.isNone  # comma before digit runs on (#1028)
    check "1  000".valueAt.get.stop == 1  # one space alone
    check "5 m".valueAt.isNone  # metre of SI (#1090)
    check "5 K".valueAt.get.stop == 1  # no scale of it

    # Result of estimate refuses digit, letter or word of time after space.
    #   Value cannot read it.
    #   Each state but hit and miss passes.
    let whole = REFLECTION_TABLES_POSTED.fixed
    const
      outcome = "cell under `Result` of estimate marked ✅ or 🚫 opens with its value in unit of " &
        "its cells: `$` for cost, `s`, `min` or `h` after space for time, bare number for tokens " &
        "or count " &
        "(GUIDE.md, Prediction, critic and reflection); got `"
      forms = [
        ("| 6 |", "39.1M, inside", @["39.1 M, inside", "39.1 million, inside",
          "39 100 000, inside", "39 100 k", "0.0391 billion"],
          @["39 1, inside", "39.1 K, inside", "39.1 B", "39.1 h", "39 100 000 0"]),
        ("| 7 |", "$14.40, inside", @["$14.40 at list price", "$0.0144 k"], @["$14.40 m", "$14 4"]),
        ("| 8 |", "47 min, inside", @["47 min, inside", "0.8 h", "2820 s"],
          @["47 m, inside", "47m, inside", "47min", "47 minutes", "1 Hour"]),
      ]
    var count = 0
    for (row, written, held, refused) in forms:
      let line = whole.splitLines.filterIt(it.startsWith(row))[0]
      for state in ["✅", "🚫", "➖", "⬜"]:
        for cell in held & refused:
          let
            changed = line.dropCause(state).replace("| ✅ |", "| " & state & " |")
              .replace(written, cell)
            found = heldReflection(PREDICTION_TABLES, whole.replace(line, changed))
          if cell in refused and state in ["✅", "🚫"]:
            check found == @[outcome & cell & "` for claim `" & row[2 .. ^3] & "`"]
            inc count
          elif state == "🚫":  # value lies inside range, so miss takes refusal of its side (#1175)
            check found == @[REFUSAL_ARROW & cell & "` for claim `" & row[2 .. ^3] & "`"]
          else: check found.len == 0
    check count == 2 * (5 + 2 + 5)


  test "result refuses two marks of group, and space that is no ASCII (#1028)":
    # Case as found is finding 2 of critic of follow-up round.
    #   Result `39 100,000, inside` took 39,100.
    #   `39.1 M` with no-break space took 39.1.
    #   Each took it with no finding.
    #   Domain:
    #     Each order of two marks of group, and comma before digit.
    #     Each space of Unicode before group or scale.
    #   Cell reads each run of ASCII whitespace as one space.
    let
      whole = REFLECTION_TABLES_POSTED.fixed
      line = whole.splitLines.filterIt(it.startsWith("| 6 |"))[0]
    proc estimate(cell: string): seq[string] =
      ## Read findings of fixed reflection whose result of estimate 6, of tokens, is cell.
      heldReflection(PREDICTION_TABLES, whole.replace(line, line.replace("39.1M, inside", cell)))

    # Value with two marks of group, or comma before digit that opens no group, reads none.
    for cell in ["39 100,000, inside", "39,100 000, inside", "39 100 000,000", "39,100,000 000",
        "39,1M, inside", "1,5"]:
      check estimate(cell) == @[REFUSAL_OUTCOME & cell & "` for claim `6`"]
    for text in ["39 100,000", "1 000,000", "1,23", "1,5 h", "$1,10", "12,5k"]:
      check text.valueAt.isNone
    check estimate("39,100,000, inside").len == 0

    # Each space of Unicode before group, scale or mark of time runs on.
    #   Spaces: no-break, figure, narrow no-break and thin space.
    #   It does so since value reads group and scale after ASCII space alone.
    var count = 0
    for space in ["\u00A0", "\u2007", "\u202F", "\u2009"]:
      for (written, after) in [("39.1", "M"), ("39.1", "k"), ("39.1", "million"),
          ("39", "100 000"), ("0.0391", "Billion")]:
        let cell = written & space & after & ", inside"
        check estimate(cell) == @[REFUSAL_OUTCOME & cell & "` for claim `6`"]
        inc count
      check ("1.5" & space & "h").outcomeResult(UnitNumber.Time).isNone
      check ("15 min" & space & "inside").outcomeResult(UnitNumber.Time).get == 15.0  # word ends it
    check count == 4 * 5
    check estimate("39.1 M, inside").len == 0  # one ASCII space reads scale


  test "value runs on into word of one letter, and line takes no cost that mark of kind closes":
    # Case as found by review of 2026-12-24: no test reached either rule.
    #   Rule of word of one letter could go, and each suite still passed.
    #   So could rule of mark after cost, as `$1.10*`.
    # Domain: each letter that is no scale, and each mark of `MARKS_KIND`.
    for letter in Letters - {'k', 'M'}:  # those two read scale (`SCALES_VALUE`)
      check ("170 " & letter & ", inside").outcomeResult(UnitNumber.Tokens).isNone
    check "170, inside".outcomeResult(UnitNumber.Tokens) == some(170.0)
    for mark in ["`", "*", "_"]:  # each mark of kind, `MARKS_KIND`
      check ("**Subagent:** builder, 170,000 tokens and $1.10" & mark & ".")
        .figuresLine(LABELS_SUBAGENT).cost.isNone
    check "**Subagent:** builder, 170,000 tokens and $1.10.".figuresLine(LABELS_SUBAGENT).cost ==
      some(1.10)


  test "value reads none where mark but space joins its digits, or point opens count (#1028)":
    # Case as found is finding 1 of third critic.
    #   Cell of tokens logged 1.234 for `1.234.567, inside`, and 170 for `170_000, inside` and
    #       `170'000, inside`.
    #   Line gave 170 tokens for `170.000 tokens`.
    #   `39.1` with zero-width space before `M` gave 39.1.
    #   Domain:
    #     Each ASCII mark but `|`, and marks of group of Unicode, glued between digits.
    #       Each stands in cell and line.
    #     Each rune of no width before group, scale or mark of time.
    #     Point in each unit.
    let
      whole = REFLECTION_TABLES_POSTED.fixed
      row = whole.splitLines.filterIt(it.startsWith("| 6 |"))[0]
    proc estimate(cell: string): seq[string] =
      ## Read findings of fixed reflection whose result of estimate 6, of tokens, is cell.
      heldReflection(PREDICTION_TABLES, whole.replace(row, row.replace("39.1M, inside", cell)))
    proc lined(written: string): seq[string] =
      ## Read findings of fixed reflection whose line gives figures written.
      heldReflection(PREDICTION_TABLES, whole.replace("39,100,000 tokens and $14.40", written))
    for cell in ["1.234.567, inside", "170_000, inside", "170'000, inside"]:
      check estimate(cell) == @[REFUSAL_OUTCOME & cell & "` for claim `6`"]  # case as found
    for (unit, cell) in [(UnitNumber.Tokens, "1.234.567"), (UnitNumber.Tokens, "170.000"),
        (UnitNumber.Time, "15:30 h, inside"), (UnitNumber.Tokens, "39.1\u200BM, inside")]:
      check cell.outcomeResult(unit).isNone  # case as found
    check "**Subagent:** builder, 170.000 tokens and $1.10".figuresLine(LABELS_SUBAGENT).tokens
      .isNone  # case as found
    check lined("170.000 tokens and $14.40").len == 1

    # Mark glued between value and digit makes none, as it groups digits or parts two values.
    #   Comma before three digits reads as group, and point as decimal part, which count refuses.
    const marks = "!\"#$%&'()*+,-./:;<=>?@[\\]^_`{}~"
    var count = 0
    for mark in marks:
      let (thousands, part) = ("170" & mark & "000", "170" & mark & "5")
      if mark == ',':
        check thousands.valueAt.get.amount == 170_000.0 and part.valueAt.isNone
      elif mark == '.':
        check thousands.valueAt.get.amount == 170.0 and part.valueAt.get.amount == 170.5
      else:
        check thousands.valueAt.isNone and part.valueAt.isNone
        check estimate(thousands & ", inside") ==
          @[REFUSAL_OUTCOME & thousands & ", inside` for claim `6`"]
        check lined(thousands & " tokens and $14.40").len == 1
        check lined("39,100,000 tokens and $" & thousands).len == 1
        inc count
    check count == marks.len - 2
    for mark in ["\u2019", "\u02BC", "\u00B7", "\u066C", "\u2032"]:  # marks of group of Unicode
      let thousands = "170" & mark & "000"
      check thousands.valueAt.isNone
      check estimate(thousands & ", inside") ==
        @[REFUSAL_OUTCOME & thousands & ", inside` for claim `6`"]
      check lined(thousands & " tokens and $14.40").len == 1

    # Rune of no width after value runs on as space does.
    #   So group, scale or mark of time after it reads none.
    #   Mark that ends value after it reads value.
    count = 0
    for rune in ["\u00AD", "\u200B", "\u200C", "\u200D", "\u2060", "\uFEFF"]:
      for (written, after) in [("39.1", "M"), ("39.1", "k"), ("39", "100,000"), ("39", "5"),
          ("0.0391", "billion")]:
        let cell = written & rune & after & ", inside"
        check estimate(cell) == @[REFUSAL_OUTCOME & cell & "` for claim `6`"]
        inc count
      check ("1.5" & rune & "h").outcomeResult(UnitNumber.Time).isNone
      check lined("39.1" & rune & "M tokens and $14.40").len == 1
      check lined("39,100,000 tokens and $14.40" & rune & "k").len == 1
      check estimate("39,100,000" & rune & ", inside").len == 0
      check ("$1.10" & rune & ", inside").outcomeResult(UnitNumber.Cost).get == 1.1
    check count == 6 * 5

    # Tokens and count read point only where scale moves it, as each is count.
    #   Cost and time read it as decimal part, as `$1.10` and `1.5 h`.
    for cell in ["170.000", "170.5", "39.1 bn", "1.0"]:
      check estimate(cell & ", inside") == @[REFUSAL_OUTCOME & cell & ", inside` for claim `6`"]
      for unit in [UnitNumber.Tokens, UnitNumber.Count]: check cell.outcomeResult(unit).isNone
      check lined(cell & " tokens and $14.40").len == 1
    for cell in ["39.1M", "39100k", "0.0391 billion", "39,100,000"]:
      check estimate(cell & ", inside").len == 0
      check lined(cell & " tokens and $14.40").len == 0
    for (unit, cell) in [(UnitNumber.Tokens, "0.17M"), (UnitNumber.Count, "1.2k"),
        (UnitNumber.Cost, "$1.10"), (UnitNumber.Time, "1.5 h")]:
      check cell.outcomeResult(unit).isSome
    for (unit, cell) in [(UnitNumber.Cost, "1.10"), (UnitNumber.Time, "1.5")]:
      check cell.outcomeResult(unit).isNone  # cost and time take their mark
    check lined("39,100,000 tokens and $14.405").len == 0


  test "line `**Subagent:**` gives no tokens past largest integer, where count would wrap":
    # Case as found by review of 2026-12-24: `99999999999999999999 tokens` gave
    #     `-9223372036854775808`, so hook passed line, and log wrote negative count.
    # Domain: each side of 2^63, where bound stands, and count as found past it.
    proc tokens(count: string): Option[int] =
      ## Read tokens of line `**Subagent:**` that gives count.
      ("**Subagent:** builder, " & count & " tokens, $1.00.").figuresLine(LABELS_SUBAGENT).tokens

    for count in ["9223372036854775807", "9223372036854775808", "99999999999999999999"]:
      check count.tokens.isNone  # first reads as 2^63, nearest float
    check "9223372036854774784".tokens == some(int(9_223_372_036_854_774_784))  # last float below
    check "1,000,000,000,000".tokens == some(int(1_000_000_000_000))


  test "line `**Subagent:**` gives tokens and cost as cell reads value, or is refused (#1028)":
    # Case as found is findings 2 and 3 of critic of follow-up round.
    #   Line gave 0 tokens for `**170,000** tokens`, `` `170,000` tokens `` and `39.1 K tokens`.
    #   It gave 2,170,000 for `builder of round 2 170 000 tokens`.
    #   Each took no finding.
    #   Domain:
    #     Each mark of emphasis or code around each figure.
    #     Each scale that cell reads or refuses, and group after space.
    #     Each form of cost.
    #     Reflection with no such line, which takes no finding.
    const
      rule = "line `**Subagent:**` of reflection gives tokens right before ` tokens` and cost " &
        "at `$`, each one plain value after space, as cell holds it, and value of tokens holds " &
        "no group after space (GUIDE.md, Prediction, critic and reflection); got `"
      figures = "39,100,000 tokens and $14.40"
      opening = "**Subagent:** builder of the weekly release check, "
    let whole = REFLECTION_TABLES_POSTED.fixed
    proc lined(written: string): seq[string] =
      ## Read findings of fixed reflection whose line gives figures written.
      heldReflection(PREDICTION_TABLES, whole.replace(figures, written))
    func refusal(written: string): seq[string] =
      ## Write finding of line that gives figures written.
      @[rule & opening & written & " at list price, 120 calls, 47 min.`"]
    for written in ["**170,000** tokens and $14.40", "`170,000` tokens and $14.40",
        "39.1 K tokens and $14.40"]:
      check lined(written) == refusal(written)  # case as found
    check heldReflection(PREDICTION_TABLES, whole.replace(opening & "39,100,000 tokens",
      "**Subagent:** builder of round 2 170 000 tokens")) == @[rule & "**Subagent:** builder " &
      "of round 2 170 000 tokens and $14.40 at list price, 120 calls, 47 min.`"]
    check lined(figures).len == 0
    let flow = lineUser("Build it.", "human") & lineSaid(PREDICTION_TABLES) &
      lineUser("<task-notification>timer</task-notification>", "task-notification") &
      linesAgent("builder") & lineSaid("Started.") & lineHandback("builder", "abuilder") &
      linesAgent("critic") & lineSaid("The critic runs.") & lineHandback("critic")
    check rulesHeld(flow & lineSaid(whole.replace(figures, "39.1 K tokens and $14.40"))) ==
      @["koch.reflection-line"]  # check of its own, apart from table

    # Mark of emphasis or code around figure makes none, as cell reads value with none.
    #   So does any mark but space before figure, as `~`.
    var count = 0
    for mark in ["**", "*", "_", "__", "***", "`"]:
      for written in [mark & "39,100,000" & mark & " tokens and $14.40",
          "39,100,000 tokens and " & mark & "$14.40" & mark, mark & "39,100,000 tokens" & mark &
          " and $14.40"]:
        check lined(written) == refusal(written)
        inc count
    check count == 6 * 3

    # Each scale that cell reads gives tokens, and each that cell refuses gives none.
    #   Space before group joins value to number before it, as `round 2 170 000`.
    #     So it gives none.
    for written in ["39.1M", "39100k", "39.1 M", "39.1 million", "0.0391 billion", "39,100 k",
        "39100000", "0.0391 Billion"]:
      check lined(written & " tokens and $14.40").len == 0
    for written in ["39.1 K", "39.1 Mio", "39.1m", "$39.1M", "39 100 000", "170 000",
        "2 170,000", "39.1\u00A0M", "0", "39,100,000.5", "~39.1M", "39.1M-"]:
      check lined(written & " tokens and $14.40") == refusal(written & " tokens and $14.40")
    for space in ["\u00A0", "\u202F", "\t"]:  # space but ASCII space opens no word `tokens`
      check lined("39,100,000" & space & "tokens and $14.40") ==
        refusal("39,100,000" & space & "tokens and $14.40")

    # Cost reads first `$` as cell reads value.
    #   As in cell, value takes no group after space, and nothing after it that value cannot read.
    for written in ["$14.40", "$0.0144k", "$0.0144 k", "$14.4"]:
      check lined("39,100,000 tokens and " & written).len == 0
    for written in ["$1,10", "$14 40", "14.40 dollars", "$0", "$14.40 m", "$ 14.40"]:
      check lined("39,100,000 tokens and " & written) ==
        refusal("39,100,000 tokens and " & written)

    # Reflection with no line `**Subagent:**` takes no finding of line.
    #   Reason: GUIDE.md asks line of it, and no rule of hook does.
    let bare = whole.replace(whole.splitLines[2] & "\n" & whole.splitLines[3], "")
    check opening notin bare
    check heldReflection(PREDICTION_TABLES, bare).len == 0


  test "line `**Subagent:**` that gives two figures of tokens or two costs is refused (#1028)":
    # Case as found (probe of line of critic of follow-up round, run again at its head):
    #   `builder at $3.00 per 1M tokens, 170,000 tokens and $1.10` gave 1,000,000 tokens and $3.00,
    #   with no finding.
    #   Domain, on line of subagent:
    #     One, two or no figure before ` tokens`.
    #     One, two or no `$` that opens figure.
    #   Mark that opens no figure, as `$` in code, counts none.
    const
      rule = "line `**Subagent:**` of reflection gives tokens right before ` tokens` and cost " &
        "at `$`, each one plain value after space, as cell holds it, and value of tokens holds " &
        "no group after space (GUIDE.md, Prediction, critic and reflection); got `"
      figures = "39,100,000 tokens and $14.40"
      opening = "**Subagent:** builder of the weekly release check, "
    let whole = REFLECTION_TABLES_POSTED.fixed
    proc lined(written: string): seq[string] =
      ## Read findings of fixed reflection whose line gives figures written.
      heldReflection(PREDICTION_TABLES, whole.replace(figures, written))
    func refusal(written: string): seq[string] =
      ## Write finding of line that gives figures written.
      @[rule & opening & written & " at list price, 120 calls, 47 min.`"]
    const found = "at $3.00 per 1M tokens, 170,000 tokens and $1.10"
    check lined(found) == refusal(found)  # case as found
    for written in ["39,100,000 tokens, of them 12,000 tokens of output, and $14.40",
        "39,100,000 tokens and $14.40, $0.50 of it cached",
        "39,100,000 tokens and $14.40, as $3 per 1M tokens"]:
      check lined(written) == refusal(written)
    for written in ["39,100,000 tokens, of `$HOME`, and $14.40",
        "of tokens, 39,100,000 tokens and $14.40", "39,100,000 tokens and $14.40 (US$ at list)",
        "39,100,000 tokens (12,000 output tokens) and $14.40"]:
      check lined(written).len == 0  # one figure of each; other mark opens none
    check lined("of tokens and $14.40") == refusal("of tokens and $14.40")

    # Log writes neither figure of such line, as hook refuses it.
    let read = whole.replace(figures, found).figuresLine(LABELS_SUBAGENT)
    check read.tokens.isNone and read.cost.isNone
    check whole.replace(figures, "of tokens, 39,100,000 tokens and $14.40")
      .figuresLine(LABELS_SUBAGENT).tokens == some(39_100_000)


  test "line `**Subagent:**` runs on to blank line or label in bold, so wrap gives figures (#1028)":
    # Case as found (finding 5 of third critic): sample line of GUIDE.md wrapped before `$1.10`
    #     took refusal.
    #   Cause: `figuresLine` read first line alone.
    #   Domain:
    #     Sample line wrapped at each space, and at each space at once.
    #     Line that ends at blank line, or at each form of label in bold, as line of critic.
    #     Line that runs on past bold that is no label, not into bullet.
    #   Figures are those that sample states, so its next figures break nothing here.
    const
      guide = staticRead("../../../../GUIDE.md")
      spaces_min = 12  #  Hold fewest places where sample line wraps, so loop runs over line.
    let
      start = guide.find("```md\n" & HEADING_PREDICTION & "\n")
      prediction = guide[start + "```md\n".len ..< guide.find("\n```", start)] & "\n"
      opening = guide.find("```md\n" & HEADING_REFLECTION & "\n")
      reflection = guide[opening + "```md\n".len ..< guide.find("\n```", opening)] & "\n"
      at = reflection.find("**Subagent:**")
      paragraph = reflection[at ..< reflection.find("\n\n", at)]
      flat = paragraph.splitLines.mapIt(it.strip).join(" ")
      dollar = flat.find("$")
      cost = flat[dollar ..< flat.find(" ", dollar)]
    proc held(line: string): seq[string] =
      ## Read findings of samples of GUIDE.md whose line of reflection is line.
      blocksHeld(lineUser("Review the diff.", "human") & lineSaid(prediction) &
        lineUser("<task-notification>timer</task-notification>", "task-notification") &
        linesAgent("reviewer") & lineSaid("Started.") & lineHandback("reviewer", "areviewer") &
        lineSaid(reflection.replace(paragraph, line)))
    func figures(text: string): (Option[int], Option[float]) =
      ## Read tokens and cost of line `**Subagent:**` of text.
      let read = text.figuresLine(LABELS_SUBAGENT)
      (read.tokens, read.cost)
    check flat.figures[0].isSome and flat.figures[1].isSome  # sample states both
    check held(flat.replace(" " & cost, "\n" & cost)).len == 0  # case as found
    var count = 0
    for i, c in flat:
      if c != ' ': continue
      let wrapped = flat[0 ..< i] & "\n" & flat[i + 1 .. ^1]
      check held(wrapped).len == 0
      check wrapped.figures == flat.figures
      check wrapped.figuresLine(LABELS_SUBAGENT).line == flat
      inc count
    check count >= spaces_min
    check held(flat.replace(" ", "\n  ")).len == 0  # each word on line of its own, indented

    # Blank line ends line, so figure after it gives none.
    #   Label in bold of each form ends it, so line of critic after it adds no figure.
    #     Bullet does so too.
    #   Bold that is no label runs on.
    let line = "**Subagent:** reviewer, 170,000 tokens and $1.10,"
    check (line & "\n\n57 calls.").figures == (some(170_000), some(1.1))
    check "**Subagent:** reviewer,\n\n170,000 tokens and $1.10.".figures ==
      (none(int), none(float))
    for label in ["**Critic:**", "**Critic**:", "**critic:**", "**Judgements.**",
        "**Not predicted:**", "  **Critic:**"]:
      check (line & "\n" & label & " 50,000 tokens and $0.35.").figures ==
        (some(170_000), some(1.1))
    for text in ["**Subagent:** reviewer,\n**fresh** context, 170,000 tokens and $1.10.",
        "**Subagent:** reviewer,\n**Critic** 170,000 tokens and $1.10."]:
      check text.figures == (some(170_000), some(1.1))  # bold that is no label runs on
    check (line & "\n50,000 tokens of the critic.").figures == (none(int), some(1.1))
    check (line & "\n- **Not predicted:** a fee of $2.").figures == (some(170_000), some(1.1))
    check held(flat.replace(" " & cost, "\n" & cost & " and $2")) == @["line `**Subagent:**` of " &
      "reflection gives tokens right before ` tokens` and cost at `$`, each one plain value " &
      "after space, as cell holds it, and value of tokens holds no group after space (GUIDE.md, " &
      "Prediction, critic and reflection); got `" & flat.replace(cost, cost & " and $2") & "`"]


  test "line `**Subagent:**` ends at bullet, table, quote or heading under it (#1028)":
    # Case as found (probe of fourth builder, after line ran on) holds line of no tokens.
    #   Bullet right under it gives `39,000 tokens`.
    #   Line gave 39,000 tokens with no finding.
    #   Domain:
    #     Each opening of other block under line that gives no figure, and under line that gives
    #         both.
    #     Text that opens no block, which runs on.
    #     Hook and log at case as found.
    const
      opening = "**Subagent:** builder of the fix, "
      found = opening & "$1.10 at list price.\n- **Not predicted:** the 39,000 tokens of the " &
        "critic."
      blocks = [
        "- ", "* ", "+ ", "1. ", "2) ", "  - ", "| 5 | ", "> ", "# ", "## ", "###### ", "##\t"
      ]
    func figures(text: string): (Option[int], Option[float]) =
      ## Read tokens and cost of line `**Subagent:**` of text.
      let read = text.figuresLine(LABELS_SUBAGENT)
      (read.tokens, read.cost)
    check found.figures == (none(int), some(1.1))  # case as found
    let whole = REFLECTION_TABLES_POSTED.fixed
    check heldReflection(PREDICTION_TABLES, whole.replace("39,100,000 tokens and $14.40 at list " &
      "price,\n120 calls, 47 min.", "$14.40 at list price.\n- **Not predicted:** the 39,000 " &
      "tokens of the critic.")).len == 1  # line gives no tokens

    # Each opening of block ends line, so its figure adds none; text that opens none runs on.
    var count = 0
    for start in blocks:
      check (opening & "57 calls.\n" & start & "170,000 tokens and $1.10.").figures ==
        (none(int), none(float))
      check (opening & "39,000 tokens and $0.35.\n" & start & "170,000 tokens and $1.10.")
        .figures == (some(39_000), some(0.35))
      inc count
    check count == blocks.len
    for text in ["#962 holds", "####### seven", "-x", "1.5 hours"]:
      check (opening & "57 calls,\n" & text & " 170,000 tokens and $1.10.").figures ==
        (some(170_000), some(1.1))

    # Law: each form of item at each indent, under line that gives no figure.
    #   It ends line, or runs on, where pandoc 3.1.3 of GFM breaks paragraph of bullet or not.
    #   Below two columns each marker of item ends line.
    #   From two, only marker or number of value 1 with text after it does (CommonMark, List items).
    #     So `01.` does as `1.` does.
    #   Figure stands on line below form, so it reads where line runs on over both.
    #     Form that ends with full stop, as `1.`, ends line too.
    const
      indents = ["", " ", "  ", "   ", "    ", "\t", "     "]
        #  List indents of zero to five columns, tab as four.
      forms = [("1. c", true), ("1) c", true), ("1.\tc", true), ("-\tc", true), ("*\tc", true),
        ("+\tc", true), ("- c", true), ("* c", true), ("01. c", true), ("001) c", true),
        ("2. c", false), ("10) c", false), ("123456789. c", false), ("2.\tc", false),
        ("0. c", false), ("02. c", false), ("1.", false), ("2)", false), ("*", false),
        ("+", false), ("1. ", false)]
        #  List lines that open item below two columns, and whether they open one from two columns.
      texts = ["1234567890. c", "1.c", "1: c", "c", "c (70%)"]
        #  List lines that open no item: ten digits, no space after mark, colon, and text.
      lines = 182  #  Count cases of law: each form and each text at each indent.
    var laid = 0
    for indent in indents:
      let is_inside = indent.len >= 2 or indent == "\t"
      for (form, is_inside_item) in @forms & texts.mapIt((it, false)):
        let is_ended = form.strip.endsWith(".") or
          (form notin texts and (not is_inside or is_inside_item))
        check (opening & "57 calls,\n" & indent & form & "\n170,000 tokens and $1.10.").figures ==
          (if is_ended: (none(int), none(float)) else: (some(170_000), some(1.1)))
        inc laid
    check laid == lines


  test "line `**Subagent:**` ends at full stop, label of each form, break or HTML (#1028)":
    # Case as found (fourth critic, R2, R3, S2 to S5 and K2): line that gives no tokens ran on.
    #   It ran into line under it that gives `39,000 tokens`.
    #   Forms of line under it:
    #     `__Critic:__ …`, and break and sentence.
    #     Comment of HTML, or plain sentence.
    #   It logged that figure with no finding.
    #   Line `**Critic:**` ran on too.
    #   Domain:
    #     Line that ends with full stop above each such line.
    #     Line with no full stop above each form of label, each break and each HTML block.
    #     Line of critic.
    #     Right read of plain label under full line.
    #     Wrap, which still runs on.
    const
      ended = "**Subagent:** builder of the fix, $1.10 at list price, 57 calls."
      open = "**Subagent:** builder of the fix, $1.10 at list price, 57 calls,"
      unders = ["__Critic:__ critic of the report, 39,000 tokens, 12 calls.",
        "***Critic:*** critic of the report, 39,000 tokens.", "Critic: critic, 39,000 tokens.",
        "The critic used 39,000 tokens.", "<!-- critic: 39,000 tokens -->"]
      breaks = ["***", "___", "---", "- - -", "<!-- critic -->", "<details>"]
    func figures(text: string, labels = LABELS_SUBAGENT): (Option[int], Option[float]) =
      ## Read tokens and cost of line of labels of text.
      let read = text.figuresLine(labels)
      (read.tokens, read.cost)
    check (ended & "\n" & unders[0]).figures == (none(int), some(1.1))  # case as found
    var count = 0
    for under in unders:
      check (ended & "\n" & under).figures == (none(int), some(1.1))
      inc count
    for under in unders[0 .. 2]:
      check (open & "\n" & under).figures == (none(int), some(1.1))  # label of each form
      inc count
    for mark in breaks:
      check (open & "\n" & mark & "\nThe critic used 39,000 tokens.").figures ==
        (none(int), some(1.1))
      inc count
    check count == unders.len + 3 + breaks.len
    check ("**Critic:** critic of the report, $0.50 at list price, 12 calls, 4 min.\nIt read " &
      "the 170,000 tokens of the report.").figures(LABELS_CRITIC) == (none(int), some(0.5))
    check ("**Subagent:** reviewer, 170,000 tokens and $1.10 at list price, 57 calls, 15 min." &
      "\nCritic: critic of the report, 39,000 tokens and $0.50, 12 calls.").figures ==
      (some(170_000), some(1.1))  # right read stays
    check "**Subagent:** builder of the fix,\n170,000 tokens and $1.10.".figures ==
      (some(170_000), some(1.1))  # wrap runs on

    # Law: capital, then each class of character, is label, plain and in each form of bold
    #     (7022872980 and 7027197745 of #969).
    #   Run that opens with other character, or holds space, is none, so line runs on.
    #     Bold run that colon closes ends line whatever it holds, as label in bold.
    const
      tails = ["", "1", "bc", "-up", "'s", ".", "_b", "/b", "(b)", "#2", "`b`", "*b", ":"]
        #  List rest of run after its capital: none, digit, letters, and each mark.
      openings = ["a1", "1a", "-a", "'a", ".a", "_a", "`a`", "(a)", "#a", "R b", "R1 b"]
        #  List runs that open with no capital, or hold space.
      laws = 72  #  Count lines of law: each tail and each opening, in three forms.
    var laid = 0
    for (runs, is_label) in [(tails.mapIt("R" & it), true), (openings.toSeq, false)]:
      for run in runs:
        for label in [run & ": ", "__" & run & ":__ ", "***" & run & ":*** "]:
          let is_ended = is_label or label.startsWith("***")
          check ("**Subagent:** builder of the fix,\n" & label & "170,000 tokens and $1.10.")
            .figures == (if is_ended: (none(int), none(float)) else: (some(170_000), some(1.1)))
          inc laid
    check laid == laws


  test "samples of GUIDE.md hold shape that block checks read (#962)":
    # Delegate copies form from samples, so sample reflection quotes sample prediction.
    #   Call takes that prediction, as section reads as committed.
    #   Reviewer takes no critic (`D3 a` of #1024).
    const guide = staticRead("../../../../GUIDE.md")
    func sample(heading: string): string =
      ## Read text of sample in fence that opens with heading; empty where guide holds none.
      let at = guide.find("```md\n" & heading & "\n")
      if at < 0: return ""
      guide[at + "```md\n".len ..< guide.find("\n```", at)] & "\n"
    check sample(HEADING_PREDICTION).len > 0 and sample(HEADING_REFLECTION).len > 0
    let transcript = lineUser("Review the diff.", "human") & lineSaid(sample(HEADING_PREDICTION)) &
      lineUser("<task-notification>timer</task-notification>", "task-notification") &
      linesAgent("reviewer") & lineSaid("Started.") & lineHandback("reviewer", "areviewer") &
      lineSaid(sample(HEADING_REFLECTION))
    check transcript.toEntries.toSubagents.predictions.len == 1
    check blocksHeld(transcript).len == 0

    # Samples take tables of claims of `D1 a` of #1028 (comment 7218520265):
    #   Each claim stands in row of its number, with its criterion.
    #   Each row of reflection names claim by number.
    #   Count of findings stands as estimate, in place of judgement on threshold (#1413).
    let read = sample(HEADING_PREDICTION).forecasts
    check read.len == 7
    check read.mapIt(it.position) == toSeq(1..7)
    check sample(HEADING_PREDICTION).findingsPrediction.len == 0
    check blocksHeld(lineUser("Review the diff.", "human") &
      lineSaid(sample(HEADING_PREDICTION))).len == 0  # stop of turn of block
    check read.filterIt(it.estimate.isSome).mapIt(it.estimate.get.unit) ==
      @[UnitNumber.Count, UnitNumber.Tokens, UnitNumber.Cost, UnitNumber.Time]
    let rows = sample(HEADING_REFLECTION).rowsReflection
    check rows.len == 7
    check rows.mapIt(it.number.get) == toSeq(1..7)
