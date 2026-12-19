## Replicate blocks of subagents: prediction before each call, reflection after each report.
##   Suite holds each claim of block, each quote of reflection, and each value of their cells.
##   Transcript reads through `toSubagents`, as `parseTurn` of `hooks.nim` reads it at stop.

{.experimental: "strictFuncs".}

import std/[algorithm, json, options, os, sequtils, strutils, tempfiles, unittest]
import ../../../audit/src/[findings, markdown, transcripts]
import ../../../audit/tests/suites/[fixtures, fixtures_transcripts]
import ../../src/knower/blocks
import ./[fixtures_blocks, fixtures_claims]


const  #  Hold reflection, refusals, rows and headers that suite writes blocks with.
  REFLECTION = """
## Reflection

**Subagent:** builder of the block check, 160,000 tokens and $2.10 at list price, 57 calls.
**Critic:** 50,000 tokens and $0.70, 20 calls, 6 min.

| State | Confidence | Predicted | Result | Cause |
| --- | --- | --- | --- | --- |
| ✅ | 70% | the race to save one shared key leads the findings | it leads, as high |
""" & "| 🚫 | 60% | four to eight findings, each with `file:line` | three, at `hooks.nim:12` | " &
    "the diff was smaller than the delegate read |\n"
    ## Hold block that answers report of critic, each cell under `Predicted` quoting `PREDICTION`.
    ##   Its miss gives its cause under `Cause` (#1216), and its hit, at 70%, needs none.
  RULE_CELL = "cell under `Predicted` is one whole claim of `## Prediction` block that call " &
    "took, up to its confidence, percentiles or resolution criterion, or before final full " &
    "stop of bullet with none, with or without its label of one word that opens with capital, " &
    "or `No prediction` (curator/knower/PROVENANCE.md, Quotes of claims)"
    ## State rule of finding of each cell under `Predicted`.
    ##   Rules of D2 c, D5 b, 7017902016, 7018501890 and 7022872980 of #969 give it.
    ##   Record states it, since GUIDE.md states tables alone (#1028).
  REFUSAL_NO_TABLE = "reflection holds table of claims: table whose header holds `#`, " &
    "`Judgement` or `Estimate @ 90%`, in form of judgements or estimates (GUIDE.md, Prediction, " &
    "critic and reflection), or table whose header holds `Predicted`, as block of bullets takes " &
    "it (curator/knower/PROVENANCE.md, Quotes of claims)"
    ## Hold finding of reflection with no table of claims: each form cites text that states it.
  REFUSAL_OUTCOME_BULLETS = "cell under `Result` of number of bullets marked ✅ or 🚫 opens with " &
    "its value, bare in unit its text names, with no scale for cost or time, or with mark of " &
    "that unit: `$` for cost, `s`, `min` or `h` after space for time " &
    "(curator/knower/PROVENANCE.md, Quotes of claims); got `"
    ## Open finding of result of number of bullets that reads no value in unit of its text.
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
  NUMBERS_BULLETS = "## Prediction\n\n**Subagent:** builder of the fix, fresh context.\n\n" &
    "- Work: tokens summed over its requests: 100,000, 160,000 and 300,000, as the 5th, 50th " &
    "and 95th percentiles.\n- Cost: cost at list price: $0.40, $0.90 and $2.00, as the 5th, " &
    "50th and 95th percentiles.\n- Time: time to its report, in minutes: 5, 12 and 30, as the " &
    "5th, 50th and 95th percentiles.\n- Count: findings that the report ranks: 3, 6 and 11, as " &
    "the 5th, 50th and 95th percentiles.\n"
    ## Hold block of bullets of number of each unit, as GUIDE.md wrote it before tables.
  CLAIMS_BULLETS = ["tokens summed over its requests: 100,000, 160,000 and 300,000",
    "cost at list price: $0.40, $0.90 and $2.00", "time to its report, in minutes: 5, 12 and 30",
    "Count: findings that the report ranks: 3, 6 and 11"]
    ## List claim of each number of `NUMBERS_BULLETS`, in order, as cell quotes it.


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


func refusalCell(cell: string): string =
  ## Write finding of cell under `Predicted` that is neither whole claim of block call took nor
  ##     `No prediction`.
  ##   Rules of D5 b, 7017902016 and 7018501890 of #969 state it so.
  RULE_CELL & "; got `" & cell & "`"


func refusalEmpty(row: int): string =
  ## Write finding of empty cell under `Predicted` in row, which states rule as `refusalCell` does.
  ##   So it names `No prediction` as form of miss.
  RULE_CELL & "; got empty cell in row `" & $row & "`"


func hintNamed(named: string): string =
  ## Write hint that block of turns call looks back over names other kind or none.
  ##   Rule of 7017187857 on #969 states it so.
  ##   Named is kind in backticks, or `no kind`.
  ", and block of such turn names " & named & ": block serves only call of kind that first " &
    "word of its `**Subagent:**` line names"


proc quoted(bullets, cell: string): seq[string] =
  ## Read findings of reflection whose one row holds cell under `Predicted`, after report of
  ##     critic.
  ##   Block that call of `reviewer` took holds bullets alone there.
  ##   Its result opens with bare value, which number of bullets of each unit reads (#1028).
  let prediction = "## Prediction\n\n**Subagent:** reviewer of the diff, fresh context.\n\n" &
    bullets & "\n"
  blocksHeld(lineUser("Review the diff.", "human") & lineSaid(prediction) &
    lineUser("<task-notification>timer</task-notification>", "task-notification") &
    linesAgent("reviewer") & lineSaid("Started.") & lineHandback("reviewer", "areviewer") &
    linesAgent("critic") & lineSaid("The critic runs.") & lineHandback("critic") &
    lineSaid("## Reflection\n\n| State | Confidence | Predicted | Result |\n" &
      "| --- | --- | --- | --- |\n| ✅ | 70% | " & cell & " | 1, it holds |\n"))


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
    const header = "| State | Confidence | Predicted | Result |\n| --- | --- | --- | --- |\n"
    for n in 1 .. 3:
      for m in 1 .. n:
        var blocks, rows: seq[string]
        for b in 1 .. n:
          blocks.add "## Prediction\n\n**Subagent:** builder of claim " & $b &
            ".\n\n- Judgement: claim " & $b & " holds (70%)."
          rows.add "| ✅ | 70% | claim " & $b & " holds | it holds |"
        let found = blocksHeld(asked & lineSaid(blocks.join("\n\n")) & wake &
          linesAgent("builder").repeat(m) & started & lineHandback("builder", "abuilder") &
          linesAgent("critic") & lineSaid("The critic runs.") & lineHandback("critic") &
          lineSaid("## Reflection\n\n" & header & rows.join("\n") & "\n"))
        check found == toSeq(m + 1 .. n).mapIt(refusalCell("claim " & $it & " holds"))

    # Kinds `critic` and `resolver` are exempt, named here and not read from code; each other
    #   kind is held.
    for kind in ["critic", "resolver"]:
      check blocksHeld(asked & read & wake & linesAgent(kind) & started).len == 0
    for kind in ["builder", "reviewer"]:
      check blocksHeld(asked & read & wake & linesAgent(kind) & started).len == 1

    # Each other kind of this repository is held, so no kind joins exempt kinds in silence.
    #   Critic of fixes on #962 found that for `surveyor`.
    let repository = readKinds(currentSourcePath().parentDir / "../../../..")
    var held = 0
    for kind in repository:
      if kind notin ["critic", "resolver"]:
        check blocksHeld(asked & read & wake & linesAgent(kind) & started, repository).len == 1
        inc held
    check held >= 1  # loop holds at least one kind

    # Type no template names is tool use; with no folder, no type is kind.
    for kind in ["general-purpose", "web-fetch", "Explore"]:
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
    const
      header = "| State | Confidence | Predicted | Result |\n| --- | --- | --- | --- |\n"
      refused = "got none for `reviewer` call `Do the work`"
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
    for kind in ["builder", "critic", "resolver", "web-fetch", "general-purpose", ""]:
      for between in [linesAgent(kind), linesForeground(kind, "false", "completed")]:
        let found = blocksHeld(asked & lineSaid(predicted & "\n" & predicted) & wake & between &
          started & called)
        check found.len == 1 and found[0].endsWith(refused)

    # Block in turn that starts subagent, before or after its call, is no evidence, and adds no
    #     hint.
    #   Block in turn of call adds its hint, after turns with no block.
    for kind in ["builder", "web-fetch"]:
      for earlier in [lineSaid(predicted, "tool_use") & linesAgent(kind),
          linesAgent(kind) & lineSaid(predicted, "tool_use")]:
        check blocksHeld(asked & earlier & started & waited & called) == @["call of subagent of " &
          "kind takes `## Prediction` block of model turn before its own, and after each " &
          "earlier turn that starts subagent (GUIDE.md, Prediction, critic and reflection); " &
          "got none for `reviewer` call `Do the work`"]
    let inside = blocksHeld(asked & lineSaid(predicted) & wake & linesAgent("web-fetch") &
      started & waited & wake & lineSaid(predicted, "tool_use") & linesAgent("reviewer") & started)
    check inside.len == 1 and inside[0].endsWith("block stands in earlier turn")

    # Each call takes block of nearest of turns hook looks back over (7017187857).
    #   Of n blocks, one in each turn, and m calls, blocks before last m are taken by no call.
    for n in 1 .. 3:
      for m in 1 .. n:
        var turns, rows: seq[string]
        for b in 1 .. n:
          turns.add lineSaid("## Prediction\n\n**Subagent:** builder of claim " & $b &
            ".\n\n- Judgement: claim " & $b & " holds (70%).")
          rows.add "| ✅ | 70% | claim " & $b & " holds | it holds |"
        let found = blocksHeld(asked & turns.join(wake) & wake &
          linesAgent("builder").repeat(m) & started & lineHandback("builder", "abuilder") &
          linesAgent("critic") & lineSaid("The critic runs.") & lineHandback("critic") &
          lineSaid("## Reflection\n\n" & header & rows.join("\n") & "\n"))
        check found == toSeq(1 .. n - m).mapIt(refusalCell("claim " & $it & " holds"))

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
      lineSaid(PREDICTION.replace("four to eight", "five to nine")) & wake &
      linesAgent("builder") & started & lineHandback("builder", "abuilder") &
      linesAgent("critic") & lineSaid("The critic runs.") & lineHandback("critic")
    check blocksHeld(fixed & lineSaid(REFLECTION.replace("four to eight", "five to nine")))
      .len == 0
    check blocksHeld(fixed & lineSaid(REFLECTION)) ==
      @[refusalCell("four to eight findings, each with `file:line`")]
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
    const
      header = "| State | Confidence | Predicted | Result |\n| --- | --- | --- | --- |\n"
      layouts = 48
        #  Count cases of law of nearest turn.
        #    Cases are each layout of one or two blocks to turn, over two or three turns.
        #      Each takes each count of calls up to count of blocks.
    func predictedProbe(kind, claim: string): string =
      ## Write block of probe for subagent of kind, holding one claim, with its working line.
      "## Prediction\n\n**Subagent:** " & kind & " of the fix, fresh context.\n**Basis:** what " &
        "this delegate knows, with no new read.\n\n- Judgement: " & claim & " (60%). " &
        "Resolution criterion: the report says so.\n\n**Working:** a timer of 5 s wakes " &
        "this delegate, and the next turn starts it."

    func reflectedProbe(cells: varargs[string]): string =
      ## Write reflection of probe, whose rows hold cells under `Predicted`.
      "## Reflection\n\n**Subagent:** builder, 170,000 tokens and $1.10 at list price, 57 " &
        "calls, 15 min.\n**Critic:** 50,000 tokens and $0.35 at list price, 20 calls, 6 min." &
        "\n\n" & header & cells.mapIt("| ✅ | 60% | " & it & " | it holds |").join("\n") &
        "\n\n- **Cause of each miss:** none.\n- **Change:** none."

    func named(kind, claim: string): string =
      ## Write block for subagent of kind, holding one claim.
      "## Prediction\n\n**Subagent:** " & kind & " of the fix.\n\n- Judgement: " & claim & " (70%)."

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
      lineSaid(reflectedProbe("the builder adds two commits"))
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
      lineSaid(reflectedProbe("the reviewer finds no race"))
    check blocksHeld(hindsight) == @[refusalCell("the reviewer finds no race")]

    # Q4: optional block of critic, written after report of builder, serves critic called two
    #     turns later.
    #   Break Z2 of critic of D1 c asks so.
    let optional = build & timer &
      lineSaid(predictedProbe("builder", "the builder adds two commits")) & wake &
      linesAgent("builder", "Build the fix") & ran & lineHandback("builder", "abuilder") & timer &
      lineSaid(predictedProbe("critic", "the critic fails one claim")) &
      lineUser("Is the critic running?", "human") & lineSaid("Not yet.") & wake & checked &
      lineSaid(reflectedProbe("the builder adds two commits", "the critic fails one claim"))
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
    check blocksHeld(grouped) == @[refusalCall("reviewer", "Review the fix")]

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
    for kind in ["builder", "critic", "resolver", "web-fetch", ""]:
      for answer in unnamed:
        check retried(answered(kind, error, answer)).len == 0

    # Call that launched names its agent, so it keeps its effect with `is_error` too.
    #   It takes block of its kind and ends turns, so retry is refused.
    #   So does result with no `is_error`, or with one that is false or no boolean.
    for kind in ["builder", "web-fetch"]:
      check retried(answered(kind, error, %*{"agentId": "a1", "status": "completed"})) ==
        @[refusalCall("builder", "Build the fix")]
      for flag in [nil, %false, %"true", %1]:
        check retried(answered(kind, flag, %"Error: The tool use was rejected.")) ==
          @[refusalCall("builder", "Build the fix")]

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
      lineSaid(reflectedProbe("the builder adds two commits"))).len == 0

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
      blocksHeld(build & lineSaid("## Prediction\n\n" & text & "\n\n- Judgement: it builds " &
        "(70%).") & wake & linesAgent("builder", "Build the fix") & ran, kinds)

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
    check blocksHeld(build & lineSaid("## Prediction\n\n**Subagent:** builder of the fix.\n\n" &
      "- Judgement: it builds (70%).") & wake & linesAgent("Builder", "Build the fix") & ran,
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
      forms = 816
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
          check blocksHeld(build & lineSaid("## Prediction\n\n" & line &
            " of the fix.\n\n- Judgement: it builds (70%).") & wake &
            linesAgent(kind, "Do it") & ran & lineHandback(kind, "a" & kind) & checked &
            lineSaid(reflectedProbe("it builds"))).len == 0
          inc lenient
    check lenient == forms

    # Hint names what nearest free block names, earliest first inside its turn.
    #   It stands where no call took that block, inside turns call looks back over.
    #   Hint of turn of call follows it.
    let nameless = "## Prediction\n\n- Judgement: it builds (70%)."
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
    #   It never takes block of other exempt kind.
    #   Call of type no template names, or of no type, takes none, though block names no kind.
    #     So reflection quotes none of it.
    for (prediction, count) in [(predicting("resolver"), 0), (PREDICTION, 2),
        (predicting("critic"), 2)]:
      check blocksHeld(review & lineSaid(prediction) & wake & linesAgent("resolver") & ran &
        checked & lineSaid(REFLECTION)).len == count

    # Exempt call looks back over turns any call does.
    #   Block of critic before call of builder serves no later critic (C25).
    #   Of two blocks of critic it takes nearest (C26).
    let
      refused = @[refusalCell("the race to save one shared key leads the findings"),
        refusalCell("four to eight findings, each with `file:line`")]
      far = named("critic", "the critic fails one claim")
      near = named("critic", "the critic holds each claim")
    check blocksHeld(review & lineSaid(predicting("critic")) & wake &
      linesAgent("builder", "Build the fix") & ran & lineHandback("builder", "abuilder") &
      checked & lineSaid(REFLECTION)) == refused
    check blocksHeld(review & lineSaid(far) & wake & lineSaid(near) & wake & checked &
      lineSaid(reflectedProbe("the critic fails one claim", "the critic holds each claim"))) ==
      @[refusalCell("the critic fails one claim")]

    # Two blocks of one kind in two text items of one turn, with tool call between them.
    #   Call takes earliest, so reflection that quotes it passes.
    #   Claim of later one is refused (C12).
    check blocksHeld(build & lineSaid(named("builder", "claim 1 holds"), "tool_use") &
      linesCall("ls") & lineSaid(named("builder", "claim 2 holds")) & wake &
      linesAgent("builder") & ran & lineHandback("builder", "abuilder") & checked &
      lineSaid(reflectedProbe("claim 1 holds", "claim 2 holds"))) ==
      @[refusalCell("claim 2 holds")]

    # Cost: later block of kind, written before call, replaces earlier block of that kind.
    #   Guide states so (7022770415).
    #   So of two blocks for two subagents of one kind, first call takes block of nearer turn.
    #     Reflection that quotes other one is refused (probe F4).
    check blocksHeld(review & lineSaid(named("reviewer", "diff one has a race")) &
      lineUser("Review diff two too.", "human") &
      lineSaid(named("reviewer", "diff two has no race")) & wake &
      linesAgent("reviewer", "Review diff one") & ran & lineHandback("reviewer", "areviewer") &
      checked & lineSaid(reflectedProbe("diff one has a race"))) ==
      @[refusalCell("diff one has a race")]
    for kind in ["", "web-fetch"]:
      check blocksHeld(review & lineSaid(nameless) & wake & linesAgent(kind) & ran & checked &
        lineSaid(reflectedProbe("it builds"))) == @[refusalCell("it builds")]

    # Calls of two kinds in one turn each take block of own kind from nearest turn.
    #   They do so in either order of calls.
    #   So claims of blocks of farther turn are refused.
    for calls in [@["reviewer", "builder"], @["builder", "reviewer"]]:
      check blocksHeld(review &
        lineSaid(named("builder", "b0") & "\n\n" & named("reviewer", "r0")) & wake &
        lineSaid(named("reviewer", "r1") & "\n\n" & named("builder", "b1")) & wake &
        calls.mapIt(linesAgent(it)).join & ran & checked & lineSaid("## Reflection\n\n" & header &
        ["b0", "r0", "r1", "b1"].mapIt("| ✅ | 70% | " & it & " | it holds |").join("\n") & "\n")) ==
        @[refusalCell("b0"), refusalCell("r0")]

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
        let rows = toSeq(1 .. count).mapIt("| ✅ | 70% | claim " & $it & " holds | it holds |")
        for m in 1 .. count:
          let found = blocksHeld(build & texts.mapIt(lineSaid(it)).join(wake) & wake &
            linesAgent("builder").repeat(m) & ran & lineHandback("builder", "abuilder") &
            checked & lineSaid("## Reflection\n\n" & header & rows.join("\n") & "\n"))
          check found == toSeq(1 .. count).filterIt(it notin order[0 ..< m])
            .mapIt(refusalCell("claim " & $it & " holds"))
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
    writeFile(agents / "draft.md", "name: draft\n")  # no front matter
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
        kinds = [kind, "critic", "resolver"]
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

    # Builder, investigator and measurer reflect after their critic, and resolver takes answer.
    #   So hand-back of each, or of type outside kinds, asks for none.
    let taken = lineUser("Build the check.", "human") & lineSaid(PREDICTION) &
      lineUser("<task-notification>timer</task-notification>", "task-notification") &
      linesAgent("builder") & lineSaid("Started.")
    const others = ["builder", "investigator", "measurer", "critic", "resolver"]
    for kind in ["builder", "investigator", "measurer", "resolver", "general-purpose", "web-fetch"]:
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
      working = "**Working:** the resolver runs next.\n"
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


  test "each cell under `Predicted` quotes block that call took, word for word (#962)":
    # Ruling 6975486646: hook refuses reflection whose cells under `Predicted` stand in no earlier
    #   block. Ruling 6980006567: reflection quotes only block that call used.
    const header = "| State | Confidence | Predicted | Result | Cause |\n" &
      "| --- | --- | --- | --- | --- |\n"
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

    # Whitespace collapses on both sides, and `\|` reads as `|`.
    let wrapped = PREDICTION.replace("shared key leads", "shared key\n  leads")
      .replace("each with `file:line`", "each with `a | b`")
    check reflected(header &
      "| ✅ | 70% |  the race  to save one shared key leads the findings | it leads |").len == 0
    check reflected(header & "| ✅ | 70% | the race to save one shared key leads the findings | " &
      "it leads |\n| 🚫 | 60% | four to eight findings, each with `a \\| b` | three | small diff |",
      asked & lineSaid(wrapped) & calls).len == 0
    check reflected(header & "| 🚫 | 60% | four to eight findings, each with `file:line` | three |")
      .anyIt("under `Cause`" in it)  # miss of block of bullets gives cause too (#1216)

    # Case as found: sample of `GUIDE.md` before #962 quotes claims short, with percentage.
    #   Refusal states rule of D5 b of #969.
    check reflected(header & "| ✅ | 70% | The race leads (70%) | it leads |") ==
      @[refusalCell("The race leads (70%)")]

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
    #   Record states table of bullets, since GUIDE.md states tables alone (#1028).
    const bullets = "holds `Predicted`, as block of bullets takes it (curator/knower/PROVENANCE.md"
    check reflected("No table.").anyIt(bullets in it)
    check reflected("| State | Result |\n| --- | --- |\n| ✅ | it leads |").anyIt(bullets in it)
    check reflected(header).anyIt("got none under `| State | Confidence | Predicted |" in it)
    check reflected(header & "| ✅ | 70% |  | it leads |").anyIt("empty cell in row `1`" in it)
    check reflected(header & "| ✅ | 70% |").anyIt("empty cell in row `1`" in it)  # short row

    # Row whose cell is `-` is row: separator holds dashes or colons in each cell, not in one.
    check reflected(header & "| 🚫 | - | the race to save one shared key leads the findings | - " &
      "| it ran long |").len == 0

    # Each reflection of turn takes quote check.
    #   So does one below sign-off or working line, which answers no report.
    for cut in ["## Sign-off\n\n**Role:** curator, at `main`\n", "**Working:** it runs.\n"]:
      check blocksHeld(taken & lineSaid(REFLECTION & "\n" & cut & "\n## Reflection\n\n" & header &
        "| 🚫 | 60% | not quoted | x |\n")) == @[refusalCell("not quoted")]

    # First table with column `Predicted` is read, and no other.
    check reflected("| Item | Cost |\n| --- | --- |\n| run | $1 |\n\n" & header &
      "| ✅ | 70% | the race to save one shared key leads the findings | it leads |\n\n" & header &
      "| ✅ | 1% | not quoted | x |").len == 0

    # Reflection of earlier turn was held at its own stop.
    check blocksHeld(taken & lineSaid("## Reflection\n\nNo table.\n") & lineUser("Next.", "human") &
      lineSaid("Noted.")).len == 0


  test "each cell is whole claim of block call took, or `No prediction` (D2 c and D5 b of #969)":
    # Ruling 7016134603, D5 b of #969: each cell under `Predicted` equals one claim of block that
    #     call took.
    #   Cell may quote it with or without its label.
    #   Claim runs up to its percentage, its percentiles or its resolution criterion.
    #   Runs of whitespace collapse as before.
    #   Ruling 7015791554, D2 c of #969: reflection counts missing prediction in row of its own.
    #     Its cell holds exactly `No prediction`, with cause of miss under `Cause`
    #         (7466945693 of #1216).
    #     Quote check passes that one exact cell.
    #   Cases as found are costs of record, Blocks of subagents:
    #     Cell standing in block passed, as `-`.
    #     Reflection of missing prediction where no call took block could not pass.
    const
      header = "| State | Confidence | Predicted | Result |\n| --- | --- | --- | --- |\n"
      predicted = """
## Prediction

**Subagent:** reviewer of the diff, fresh context.
**Basis:** what this delegate knows, with no new read.

- Judgement: the race leads the findings (70%). Resolution criterion: it is the first finding.
- Work: tokens summed over its requests: 100,000, 160,000 and 300,000, as the 10th, 50th and
  90th percentiles. Resolution criterion: the sum of the usage of its requests.
- Calls: 10th 150, 50th 260, 90th 420. Resolution criterion: the count of its calls.
- Judgement: no test is weakened.

**Working:** a timer of 5 s wakes this delegate, and the next turn starts the reviewer.
"""
        ## Hold block in form of `GUIDE.md`, with each mark that ends claim, and bullet with none.
      claims = [
        ("Judgement: ", "the race leads the findings"),
        ("Work: ", "tokens summed over its requests: 100,000, 160,000 and 300,000"),
        ("Calls: ", "10th 150, 50th 260, 90th 420"),
        ("Judgement: ", "no test is weakened"),
      ]
        ## List label and claim of each bullet of `predicted`, as rulings cut them.
      fragments = 111
        #  Count runs of words of `claims` that are neither claim nor claim without its label.
    let
      asked = lineUser("Review the diff.", "human")
      wake = lineUser("<task-notification>timer</task-notification>", "task-notification")
      calls = wake & linesAgent("reviewer") & lineSaid("Started.") &
        lineHandback("reviewer", "areviewer") & linesAgent("critic") &
        lineSaid("The critic runs.") & lineHandback("critic")
      taken = asked & lineSaid(predicted) & calls
    proc reflected(cells: openArray[string]; before = taken): seq[string] =
      ## Read findings of reflection whose rows hold cells under `Predicted`, after report of
      ##   critic.
      var rows = ""
      for cell in cells: rows.add "| ✅ | 70% | " & cell & " | 1, it holds |\n"
      blocksHeld(before & lineSaid("## Reflection\n\n" & header & rows))
    proc passes(bullets, cell: string): bool =
      ## Decide whether cell passes, where block that call took holds bullets alone.
      ##   Bullets stand after line that names kind of call (7017187857).
      reflected([cell], asked & lineSaid("## Prediction\n\n**Subagent:** reviewer of the diff." &
        "\n\n" & bullets & "\n") & calls).len == 0

    # Each claim passes, with and without its label, one to table and all in one.
    for (label, claim) in claims:
      check reflected([label & claim]).len == 0
      check reflected([claim]).len == 0
    check reflected(claims.mapIt(it[0] & it[1]) & claims.mapIt(it[1])).len == 0

    # Each other run of words of claim is fragment, and refused.
    #   Cases: each word alone, cut that drops end or start of claim, and part after second `: `.
    var runs = 0
    for (label, claim) in claims:
      let words = (label & claim).splitWhitespace
      for first in 0 ..< words.len:
        for last in first ..< words.len:
          let cell = words[first .. last].join(" ")
          if cell in [label & claim, claim]: continue
          check reflected([cell]) == @[refusalCell(cell)]
          inc runs
    check runs == fragments

    # Marker of bullet, cut inside word, and line of block that is no bullet each are no claim.
    for cell in ["-", "- Judgement: the race leads the findings", "he race leads the findings",
        "the race leads the finding", "reviewer of the diff, fresh context.",
        "**Basis:** what this delegate knows, with no new read."]:
      check reflected([cell]) == @[refusalCell(cell)]

    # Claim that keeps its percentage, percentiles, resolution criterion or whole bullet is
    #     refused.
    #   So is claim of bullet with no mark that keeps its final full stop (7017902016).
    for cell in ["the race leads the findings (70%)",
        "Judgement: the race leads the findings (70%)", "the race leads the findings (70%).",
        "the race leads the findings (70%). Resolution criterion: it is the first finding.",
        "tokens summed over its requests: 100,000, 160,000 and 300,000, as the 10th, 50th and " &
          "90th percentiles", "10th 150, 50th 260, 90th 420.", "no test is weakened.",
        "Judgement: no test is weakened."]:
      check reflected([cell]) == @[refusalCell(cell)]

    # Claim ends at its confidence (7018501890, test below).
    #   Confidence is last percentage in brackets of any count of digits before first mark, or
    #       before end.
    #   Marks are `, as the 10th` and `. Resolution criterion`, in any order.
    #   With no percentage there, claim ends at that first mark.
    #   With no percentage and no mark, claim runs to end of bullet (7017902016, test below).
    #     It ends before one final full stop.
    #   Claim whose percentiles come first runs to them, and keeps each percentage (7023048202,
    #       test below).
    for (bullet, claim) in [("- a b (5%) c", "a b"), ("- a b (70%) c", "a b"),
        ("- a b (100%) c", "a b"), ("- a b, as the 10th c", "a b"),
        ("- a b, as the 5th c", "a b"), ("- a b, as the 10th c, as the 5th d", "a b"),
        ("- a b (70%), as the 5th c. Resolution criterion: d", "a b (70%)"),
        ("- a b, as the 5th c (70%). Resolution criterion: d", "a b"),
        ("- a b. Resolution criterion: c", "a b"),
        ("- a b (70%), as the 10th c. Resolution criterion: d", "a b (70%)"),
        ("- a b, as the 10th c (70%). Resolution criterion: d", "a b"),
        ("- a b. Resolution criterion: c (70%), as the 10th d", "a b"),
        ("- a b. Resolution criterion: c, as the 10th d (70%)", "a b"),
        ("- a b c (60%) d (70%)", "a b c (60%) d"), ("- a b", "a b"), ("- a b.", "a b")]:
      check passes(bullet, claim)
      check passes(bullet, bullet[2 .. ^1]) == (bullet[2 .. ^1] == claim)

    # Brackets with no percentage in them, and other words, end nothing, so claim reads them.
    #   Criterion in lower case is mark, by choice of delegate (test below).
    for bullet in ["- a (duty 2) b", "- a (70 %) b", "- a (about 70%) b", "- a(70%) b",
        "- a (%) b", "- a (70% b", "- a, as the 50th b", "- a as the 10th b",
        "- a as the 5th b", "- a, as the 95th b"]:
      check passes(bullet, bullet[2 .. ^1])
      check not passes(bullet, "a")
    check passes("- a. resolution criterion. b", "a")
    check not passes("- a. resolution criterion. b", "a. resolution criterion. b")

    # Label is one word that opens with capital, then `: `, at start of claim (7018501890, test
    #     below).
    #   `: ` of resolution criterion alone opens none.
    for (bullet, cells, refused) in [
        ("- Judgement: a b (70%).", @["Judgement: a b", "a b"], @["Judgement:", "b"]),
        ("- Judgement: a: b (70%).", @["Judgement: a: b", "a: b"], @["b", "Judgement: a"]),
        ("- a b. Resolution criterion: c d.", @["a b"], @["c d.", "a b. Resolution criterion"]),
        ("- Judgement:a b (70%).", @["Judgement:a b"], @["a b"])]:
      for cell in cells: check passes(bullet, cell)
      for cell in refused: check not passes(bullet, cell)

    # Bullet runs over each line to next blank line or bullet, indented or not, whitespace
    #     collapsed.
    #   So claim and its mark may wrap.
    #   Nested bullet ends it and opens no claim.
    for (bullets, claim) in [("- Judgement: a\n  b (70%)", "a b"),
        ("- Judgement: a\nb (70%)", "a b"), ("- a b\n  (70%) c", "a b"),
        ("- a b, as the\n  10th c", "a b"), ("- a b.\n  Resolution criterion: c", "a b"),
        ("- a  b\t(70%)", "a b"), ("- a b\n- c d (70%)", "c d")]:
      check passes(bullets, claim)
    for (bullets, claim, refused) in [("- a b\n\n  c (70%)", "a b", "a b c"),
        ("- a b\n- c d (70%)", "a b", "a b - c d"), ("- a b\n  - c d (70%)", "a b", "c d"),
        ("- a b\n  - c d (70%)", "a b", "a b - c d"), ("- a b\n  * c d (70%)", "a b", "a b * c d")]:
      check passes(bullets, claim)
      check not passes(bullets, refused)

    # Bullet opens with `-`, `*` or `+` and space, at no indent; other line opens no claim.
    for marker in ["-", "*", "+"]:
      check passes(marker & " a b (70%)", "a b")
    for bullets in ["  - a b (70%)", "\t- a b (70%)", "1. a b (70%)", "-a b (70%)", "a b (70%)",
        "> - a b (70%)"]:
      check not passes(bullets, "a b")

    # Pipe of claim reads as `\|` in cell.
    check passes("- a `x | y` b (70%)", "a `x \\| y` b")

    # `No prediction` passes where no call took block, where critic alone ran, and where call
    #     took block, beside claims.
    #   Its whitespace collapses, as each cell's does.
    let
      missed = asked & lineSaid("Read.") & calls
      alone = asked & wake & linesAgent("critic") & lineSaid("The critic runs.") &
        lineHandback("critic")
    for before in [missed, alone, taken]:
      check reflected(["No prediction"], before).len == 0
      check reflected(["No  prediction", "No\tprediction"], before).len == 0
    check reflected(claims.mapIt(it[1]) & @["No prediction", "No prediction"]).len == 0

    # Each other case of letters, and each mark or word added, is refused.
    var cased = 0
    for i, c in "No prediction":
      if c notin Letters: continue
      var cell = "No prediction"
      cell[i] = (if c.isUpperAscii: c.toLowerAscii else: c.toUpperAscii)
      for before in [missed, alone, taken]:
        check reflected([cell], before) == @[refusalCell(cell)]
      inc cased
    check cased == "Noprediction".len
    for cell in ["no prediction", "NO PREDICTION", "No prediction.", "No prediction:",
        "No predictions", "Noprediction", "No prediction (70%)", "No prediction of builder"]:
      for before in [missed, alone, taken]:
        check reflected([cell], before) == @[refusalCell(cell)]

    # Claim of block no call took is refused, with its label or without it.
    #   Cases: block in turn of call, and block of turn after which no call starts.
    let
      late = asked & lineSaid("Read.") & wake & lineSaid(predicted, "tool_use") &
        linesAgent("reviewer") & lineSaid("Started.") & lineHandback("reviewer", "areviewer") &
        linesAgent("critic") & lineSaid("The critic runs.") & lineHandback("critic")
      unused = asked & lineSaid(predicted) & wake & lineSaid("No subagent.") &
        lineHandback("critic")
    for before in [late, unused]:
      for (label, claim) in claims:
        for cell in [label & claim, claim]:
          check reflected([cell], before) == @[refusalCell(cell)]


  test "claim with no mark ends before one final full stop of its bullet (7017902016 of #969)":
    # Ruling 7017902016 of #969: claim ends before one final full stop of its bullet.
    #   This holds for claim with no percentage, no percentiles and no resolution criterion.
    #   Case as found is stop of entry 882 of copy of transcript of delegate on #962.
    #     Source: record at `522cae46`, Runs of block check.
    #     Reflection quoted two bullets of block of entry 817 that hold no mark.
    #     It cut final full stop of each, which build `b8491db8` refused.
    let
      asked = lineUser("Research the practice of forecasting.", "human")
      calls = lineUser("<task-notification>timer</task-notification>", "task-notification") &
        linesAgent("researcher") & lineSaid("Started.") &
        lineHandback("researcher", "aresearcher") & linesAgent("critic") &
        lineSaid("The critic runs.") & lineHandback("critic")
    proc passes(bullets, cell: string): bool =
      ## Decide whether cell passes, where block that call of `researcher` took holds bullets
      ##   alone.
      blocksHeld(asked & lineSaid("## Prediction\n\n**Subagent:** researcher of forecasting " &
        "practice, fresh context.\n\n" & bullets & "\n") & calls & lineSaid("## Reflection\n\n" &
        "| State | Confidence | Predicted | Result |\n| --- | --- | --- | --- |\n| ✅ | 80% | " &
        cell & " | 1, it holds |\n"), ["critic", "researcher"]).len == 0

    # Case as found: each cell drops final full stop of its bullet, and passes.
    #   Cell that keeps it is refused.
    #   Text before `: ` of each bullet is several words, so it is no label.
    #     Part after it is refused (7018501890, test below).
    const found = "- Tokens, summed over its requests: 10th percentile 1 million, median 3 " &
      "million, 90th percentile 8 million.\n- Cost at list price: 10th percentile $1.50, median " &
      "$3.50, 90th percentile $8."
    for cell in ["Tokens, summed over its requests: 10th percentile 1 million, median 3 " &
        "million, 90th percentile 8 million",
        "Cost at list price: 10th percentile $1.50, median $3.50, 90th percentile $8"]:
      check passes(found, cell)
      check not passes(found, cell & ".")
    for cell in ["10th percentile 1 million, median 3 million, 90th percentile 8 million",
        "10th percentile $1.50, median $3.50, 90th percentile $8"]:
      check not passes(found, cell)
      check not passes(found, cell & ".")

    # Claim with no mark ends before one final full stop, whatever whitespace or wrap ends its
    #     bullet.
    #   It ends before no other mark.
    #   Full stop inside claim stays.
    #   So does one before mark, since claim with mark ends at mark.
    for (bullet, cells, refused) in [
        ("- a b", @["a b"], @["a b.", "a"]),
        ("- a b.", @["a b"], @["a b.", "a"]),
        ("- a b..", @["a b."], @["a b..", "a b"]),
        ("- a b.\t ", @["a b"], @["a b."]),
        ("- a\n  b.", @["a b"], @["a b.", "a"]),
        ("- a. b.", @["a. b"], @["a. b.", "a"]),
        ("- Judgement: a b.", @["Judgement: a b", "a b"], @["Judgement: a b.", "a b."]),
        ("- a b?", @["a b?"], @["a b"]),
        ("- a b!", @["a b!"], @["a b"]),
        ("- a b.)", @["a b.)"], @["a b.", "a b"]),
        ("- a b. (70%)", @["a b."], @["a b", "a b. (70%)"]),
        ("- a b. (70%).", @["a b."], @["a b", "a b. (70%)"]),
        ("- a b., as the 10th c.", @["a b."], @["a b"]),
        ("- a b. Resolution criterion: c.", @["a b"], @["a b.", "a b. Resolution criterion: c"]),
        ("- a b (70%).", @["a b"], @["a b.", "a b (70%)"])]:
      for cell in cells: check passes(bullet, cell)
      for cell in refused: check not passes(bullet, cell)


  test "confidence ends claim: last percentage in brackets before its marks (7018501890 of #969)":
    # Ruling 7018501890 of #969: claim runs up to its own confidence.
    #   It is last percentage in brackets before its percentiles, its resolution criterion or its
    #       end.
    #   Percentage inside text of claim stays in claim.
    #   So for `- the replay refuses 2 of 54 stops (4%) or fewer (70%).`, cell
    #       `the replay refuses 2 of 54 stops (4%) or fewer` passes, and its part is refused.
    #   Cases as found are probes M1 and M2 of critic of build of D5 b.
    #     Build `b8491db8` ended claim at its first percentage.
    #     So it refused whole claim and passed its part.
    const found = "- Result: the replay refuses 2 of 54 stops (4%) or fewer (70%). Resolution " &
      "criterion: the report says so.\n- Judgement: no test is weakened (85%). Resolution " &
      "criterion: the report says so."
    for cell in ["the replay refuses 2 of 54 stops (4%) or fewer",
        "Result: the replay refuses 2 of 54 stops (4%) or fewer", "no test is weakened"]:
      check quoted(found, cell).len == 0
    for cell in ["the replay refuses 2 of 54 stops", "Result: the replay refuses 2 of 54 stops",
        "the replay refuses 2 of 54 stops (4%) or fewer (70%)"]:
      check quoted(found, cell) == @[refusalCell(cell)]

    # Example of ruling, with no label and no resolution criterion.
    const example = "- the replay refuses 2 of 54 stops (4%) or fewer (70%)."
    check quoted(example, "the replay refuses 2 of 54 stops (4%) or fewer").len == 0
    for cell in ["the replay refuses 2 of 54 stops", "the replay refuses 2 of 54 stops (4%)",
        "the replay refuses 2 of 54 stops (4%) or fewer (70%)",
        "the replay refuses 2 of 54 stops (4%) or fewer (70%)."]:
      check quoted(example, cell) == @[refusalCell(cell)]

    # Law over one to three percentages, with words after last one or none, before each end:
    #   Claim runs up to last percentage and keeps each one before it.
    #   Cut before earlier one, claim that keeps last one, and whole bullet are refused.
    #   Claim with percentiles runs up to them and keeps each percentage (7023048202).
    #     So each cut before them is refused.
    const
      ends = ["", ".", ". Resolution criterion: z.", ", as the 10th z."]
        #  List ends of bullet after its words: none, full stop, and each mark.
      layouts = 24
        #  Count bullets of law: three counts of percentages, two tails, and each end.
    var laid = 0
    for count in 1 .. 3:
      for tail in ["", " y"]:
        for ending in ends:
          var
            text = "w0"
            cuts: seq[string]  # Text before each percentage, in order.
          for n in 1 .. count:
            cuts.add text
            text.add " (" & $(10 * n) & "%)"
            if n < count: text.add " w" & $n
          let bullet = "- " & text & tail & ending
          if ending.startsWith(", as the 10th"):
            check quoted(bullet, text & tail).len == 0
            for cell in cuts & (if tail.len > 0: @[text] else: @[]) & @[bullet[2 .. ^1]]:
              check quoted(bullet, cell) == @[refusalCell(cell)]
          else:
            check quoted(bullet, cuts[^1]).len == 0
            for cell in cuts[0 ..< cuts.high] & @[text, bullet[2 .. ^1]]:
              check quoted(bullet, cell) == @[refusalCell(cell)]
          inc laid
    check laid == layouts

    # Percentage after first mark is no confidence, and two percentages may stand side by side.
    for (bullet, claim, refused) in [
        ("- a (10%) b. Resolution criterion: c (20%).", "a", @["a (10%) b"]),
        ("- a (10%) b, as the 10th c (20%). Resolution criterion: d (30%).", "a (10%) b", @["a"]),
        ("- a b. Resolution criterion: c (20%).", "a b", @["a b. Resolution criterion: c"]),
        ("- a (10%) (20%).", "a (10%)", @["a", "a (10%) (20%)"]),
        ("- a (10%) b. (20%).", "a (10%) b.", @["a", "a (10%) b"])]:
      check quoted(bullet, claim).len == 0
      for cell in refused: check quoted(bullet, cell) == @[refusalCell(cell)]

    # Mark between two percentages ends no claim, full stop too.
    #   So confidence stays last one (KC3 of critic of claim build).
    for joint in [". ", ", ", "; ", " "]:
      let bullet = "- a (10%)" & joint & "b (20%)."
      check quoted(bullet, "a (10%)" & joint & "b").len == 0
      check quoted(bullet, "a") == @[refusalCell("a")]

    # Mark that stands twice in bullet ends claim at its first place (KC1).
    for (bullet, refused) in [
        ("- a. Resolution criterion: b. Resolution criterion: c.", "a. Resolution criterion: b"),
        ("- a, as the 10th b, as the 10th c.", "a, as the 10th b"),
        ("- a (70%). Resolution criterion: b (20%). Resolution criterion: c.",
          "a (70%). Resolution criterion: b")]:
      check quoted(bullet, "a").len == 0
      check quoted(bullet, refused) == @[refusalCell(refused)]


  test "percentage in brackets may hold decimal part, as `(62.5%)` (D5 b of #969)":
    # Ruling 7016134603, D5 b of #969: claim runs up to its percentage.
    #   Ruling 7018501890 names that percentage its confidence.
    #   Digits alone narrowed it.
    #   Case as found is probe M6 of critic of build of D5 b.
    #     Build `b8491db8` read no percentage in `(62.5%)`.
    #     So it refused claim cut before it, and passed claim that keeps it.
    const found = "- Judgement: the race to save one shared key leads the findings (62.5%). " &
      "Resolution criterion: the report says so.\n- Judgement: no test is weakened (85%). " &
      "Resolution criterion: the report says so."
    for cell in ["the race to save one shared key leads the findings",
        "Judgement: the race to save one shared key leads the findings"]:
      check quoted(found, cell).len == 0
    for cell in ["the race to save one shared key leads the findings (62.5%)",
        "Judgement: the race to save one shared key leads the findings (62.5%)"]:
      check quoted(found, cell) == @[refusalCell(cell)]

    # Percentage is digits, then point and digits where it has decimal part, then `%)`.
    #   Other text in brackets is none, so claim keeps it.
    for percentage in ["(0.5%)", "(62.5%)", "(99.99%)", "(100.0%)", "(7%)", "(05%)"]:
      let whole = "a b " & percentage & " c"
      check quoted("- " & whole & ".", "a b").len == 0
      check quoted("- " & whole & ".", whole) == @[refusalCell(whole)]
    for brackets in ["(62.%)", "(.5%)", "(62,5%)", "(6.2.5%)", "(62.5 %)", "(62. 5%)",
        "(62 .5%)", "( 62.5%)", "(62.5)", "(62.5%", "(62..5%)"]:
      let whole = "a b " & brackets & " c"
      check quoted("- " & whole & ".", whole).len == 0
      check quoted("- " & whole & ".", "a b") == @[refusalCell("a b")]

    # Decimal percentage is confidence where it stands last, and stays in claim where it does not.
    #   So it does in claim with percentiles (7023048202).
    for (bullet, claim) in [("- a (1.5%) b (62.5%).", "a (1.5%) b"),
        ("- a (62.5%) b (70%).", "a (62.5%) b"), ("- a b (62.5%)", "a b"),
        ("- a b (62.5%), as the 10th c.", "a b (62.5%)")]:
      check quoted(bullet, claim).len == 0
      check quoted(bullet, bullet[2 .. ^1]) == @[refusalCell(bullet[2 .. ^1])]


  test "claim with percentiles runs to them, and keeps each percentage (7023048202 of #969)":
    # Ruling 7023048202 of #969: percentiles of number claim state its confidence.
    #   So claim with percentiles takes no confidence in brackets.
    #   It runs to its percentiles, and percentage in brackets in its text, as `(10% cached)`,
    #       stays in claim.
    #   Cases as found are probe F11 of critic of claim build, and cost that record named.
    #     Build `1f4d159a` ended such claim at last percentage of its text.
    #     So it refused cell that quotes claim whole.
    const found = "- Work: refused stops (of 54): 2 (4%), 3 (6%) and 5 (9%), as the 10th, 50th " &
      "and 90th percentiles. Resolution criterion: the replay."
    for cell in ["refused stops (of 54): 2 (4%), 3 (6%) and 5 (9%)",
        "Work: refused stops (of 54): 2 (4%), 3 (6%) and 5 (9%)"]:
      check quoted(found, cell).len == 0
    for cell in ["refused stops (of 54): 2 (4%), 3 (6%) and 5", "refused stops (of 54): 2",
        "refused stops (of 54): 2 (4%), 3 (6%) and 5 (9%), as the 10th, 50th and 90th " &
          "percentiles"]:
      check quoted(found, cell) == @[refusalCell(cell)]

    # Example of ruling, and cost that record named, whose expected result changes by ruling.
    const
      cached = "- Work: tokens: 1, 2 and 3 million (10% cached), as the 10th, 50th and 90th " &
        "percentiles."
      ranged = "- Work: a (5%) b: 1, 2 and 3, as the 10th, 50th and 90th percentiles."
    check quoted(cached, "tokens: 1, 2 and 3 million (10% cached)").len == 0
    check quoted(cached, "tokens: 1, 2 and 3 million") ==
      @[refusalCell("tokens: 1, 2 and 3 million")]
    for cell in ["a (5%) b: 1, 2 and 3", "Work: a (5%) b: 1, 2 and 3"]:
      check quoted(ranged, cell).len == 0
    for cell in ["Work: a", "a"]: check quoted(ranged, cell) == @[refusalCell(cell)]

    # Percentiles must be first mark: percentage after them ends nothing.
    #   Criterion before them leaves claim at its confidence.
    #     It does so since percentiles then belong to criterion.
    for (bullet, claim, refused) in [
        ("- Work: tokens: 1, 2 and 3, as the 10th, 50th and 90th percentiles (80%). Resolution " &
          "criterion: the sum.", "tokens: 1, 2 and 3", @["tokens: 1, 2 and 3, as the 10th"]),
        ("- a (5%) b (70%), as the 10th c (20%).", "a (5%) b (70%)", @["a (5%) b", "a"]),
        ("- a (5%) b (70%). Resolution criterion: c, as the 10th d.", "a (5%) b",
          @["a (5%) b (70%)", "a"]),
        ("- a (62.5%) b (7.5%), as the 10th c.", "a (62.5%) b (7.5%)", @["a (62.5%) b", "a"])]:
      check quoted(bullet, claim).len == 0
      for cell in refused: check quoted(bullet, cell) == @[refusalCell(cell)]


  test "criterion with or without bold, in any case, is mark that ends claim (choice on #969)":
    # Choice of delegate, which no comment names, sets how mark of resolution criterion is read.
    #   It is read with or without bold marks and in any case of letters.
    #   So `**Resolution criterion:**` and `Resolution Criterion:` end claim too.
    #   Percentage of criterion is no confidence.
    #   Cases as found are probes F02, F03 and F07 of critic of claim build.
    #     Build `1f4d159a` read words of samples alone, so percentage of such criterion ended claim.
    #   Ruling 7027197745 of #969 covers criterion after full stop.
    #     It ends claim too in italics, in bold, or in both.
    #     E.g. `. *Resolution criterion:*`.
    #     Build `9d4b7eff` read italics as text.
    for (found, refused) in [
        ("- Judgement: the race leads the findings (70%). **Resolution criterion:** the critic " &
          "holds at least 4 of 5 claims (80%).", "the race leads the findings (70%). " &
          "**Resolution criterion:** the critic holds at least 4 of 5 claims"),
        ("- Judgement: the race leads the findings (70%). **Resolution criterion:** it is the " &
          "first finding.", "the race leads the findings (70%)"),
        ("- Judgement: the race leads the findings (70%). Resolution Criterion: at least 4 of 5 " &
          "claims (80%) hold.", "the race leads the findings (70%). Resolution Criterion: at " &
          "least 4 of 5 claims")]:
      check quoted(found, "the race leads the findings").len == 0
      check quoted(found, refused) == @[refusalCell(refused)]

    # Law: words of criterion end claim at confidence before them (7027197745).
    #   Where no confidence stands there, they end it at them.
    #   Words stand in each case, plain, or in each form of italics, bold or both.
    #   Colon stands inside or outside marks.
    const
      cases = ["Resolution criterion", "resolution criterion", "Resolution Criterion",
        "RESOLUTION CRITERION", "rEsOlUtIoN cRiTeRiOn"]
        ## List cases of letters of words of criterion.
      wraps = [("*", "*"), ("_", "_"), ("**", "**"), ("__", "__"), ("***", "***"),
        ("_**", "**_"), ("**_", "_**"), ("*__", "__*"), ("__*", "*__"), ("___", "___")]
        ## List opening and closing of each form of italics, bold, and both.
      marks = 210
        #  Count bullets of law: each case, plain and in twenty forms of marks, with confidence
        #    before or none.
    var laid = 0
    for words in cases:
      var forms = @[words & ":"]
      for (opening, closing) in wraps:
        forms.add opening & words & ":" & closing
        forms.add opening & words & closing & ":"
      for form in forms:
        for (bullet, claim) in [("- a (70%). " & form & " b (80%).", "a"),
            ("- a c. " & form & " b (80%).", "a c")]:
          check quoted(bullet, claim).len == 0
          check quoted(bullet, bullet[2 .. ^2]) == @[refusalCell(bullet[2 .. ^2])]
          inc laid
    check laid == marks

    # Choice leaves out each other form, so later percentage stays confidence there.
    #   Other forms (probes F04, F05 and F06):
    #     Criterion after semicolon or comma, in italics there too.
    #     Plural, and on next line with no full stop.
    #     With no space after full stop, in four marks, and struck.
    #     Other words.
    for form in ["; resolution criterion:", ", resolution criterion:", "; *Resolution criterion:*",
        ". Resolution criteria:", "\n  Resolution criterion:", ".*Resolution criterion:*",
        ". ****Resolution criterion:****", ". ~~Resolution criterion:~~", ". Criterion:",
        ". Resolution:"]:
      let bullet = "- a (70%)" & form & " b (80%)."
      check quoted(bullet, "a") == @[refusalCell("a")]
      check quoted(bullet, ("a (70%)" & form & " b").splitWhitespace.join(" ")).len == 0

    # Of two forms of criterion in one bullet, first one ends claim, whichever form it is.
    #   First of `, as the 10th` and criterion ends claim so too.
    for (first, second) in [("Resolution criterion:", "**Resolution criterion:**"),
        ("**Resolution criterion:**", "Resolution criterion:"),
        ("resolution criterion:", "Resolution Criterion:"),
        ("*Resolution criterion:*", "Resolution criterion:"),
        ("Resolution criterion:", "_**Resolution criterion:**_")]:
      let bullet = "- a (70%). " & first & " b (80%). " & second & " c (90%)."
      check quoted(bullet, "a").len == 0
      check quoted(bullet, "a (70%). " & first & " b") ==
        @[refusalCell("a (70%). " & first & " b")]


  test "label is one word that opens with capital, then `: ` (7018501890 of #969)":
    # Ruling 7018501890 of #969: label is one word that opens with capital, then `: `.
    #   E.g. `Judgement:` or `Work:`.
    #   Colon inside sentence makes no label, so cell quotes whole claim there.
    #   Cases as found are probes M3, M4 and M5 of critic of build of D5 b.
    #     Build `b8491db8` read text before first `: ` of claim as label.
    #     So it passed part after colon of claim with no label (M4).
    #     It passed claim without its words before colon (M5) too.
    #   Ruling 7022872980 makes bold label (M3) label, so cell may drop it (test below).
    for (found, cells, refused) in [
        ("- **Judgement:** the race to save one shared key leads the findings (70%). " &
          "Resolution criterion: the report says so.",
          @["**Judgement:** the race to save one shared key leads the findings",
            "the race to save one shared key leads the findings"],
          @["Judgement: the race to save one shared key leads the findings"]),
        ("- the refusal names one cause: the missing block (70%). Resolution criterion: the " &
          "report says so.", @["the refusal names one cause: the missing block"],
          @["the missing block", "the refusal names one cause"]),
        ("- Cost at list price: $15 to $35 (60%). Resolution criterion: the sum of its requests.",
          @["Cost at list price: $15 to $35"], @["$15 to $35", "list price: $15 to $35"])]:
      for cell in cells: check quoted(found, cell).len == 0
      for cell in refused: check quoted(found, cell) == @[refusalCell(cell)]

    # Label of one word whose first is capital, then `: `, at start of claim.
    #   Claim passes with it and without it.
    #   Part after first `: ` of rest of claim is refused.
    #   Ruling 7022872980 makes any run with no space such word, as `Q1` (test below).
    for label in ["Judgement", "Work", "Result", "Cost", "Tokens", "A", "NOTE", "WorK", "Q1",
        "Follow-up", "Judgement's", "Judgement."]:
      let bullet = "- " & label & ": a: b (70%)."
      for cell in [label & ": a: b", "a: b"]: check quoted(bullet, cell).len == 0
      for cell in ["b", label & ": b", "a"]: check quoted(bullet, cell) == @[refusalCell(cell)]

    # Other text before `: ` is no label, so cell quotes whole claim.
    #   Cases: word in lower case, two or more words, word that opens with mark, and words of
    #       sentence.
    #   Bold word before `: ` is label (7027197745, test below).
    for opening in ["judgement", "jUDGEMENT", "work", "Cost at list price", "Big Work",
        "Tokens, summed over its requests", "*Judgement*", "`Judgement`", "_Judgement_",
        "the refusal names one cause"]:
      let bullet = "- " & opening & ": a b (70%)."
      check quoted(bullet, opening & ": a b").len == 0
      check quoted(bullet, "a b") == @[refusalCell("a b")]

    # Capital word and `: ` inside claim make no label: label opens claim.
    for (bullet, whole, refused) in [
        ("- a Judgement: b (70%).", "a Judgement: b", @["b", "Judgement: b", "a"]),
        ("- the hook says Work: b c (70%).", "the hook says Work: b c", @["b c", "Work: b c"]),
        ("- Judgement:  a b (70%).", "Judgement: a b", @["Judgement:", "Judgement: a"]),
        ("- Judgement: (70%).", "Judgement:", @["Judgement"])]:
      check quoted(bullet, whole).len == 0
      for cell in refused: check quoted(bullet, cell) == @[refusalCell(cell)]

    # Other label before whole claim, label before claim that has none, and label twice are
    #   refused.
    for (bullet, refused) in [
        ("- Judgement: a b (70%).", @["Work: a b", "Result: a b", "judgement: a b",
          "Judgement: Judgement: a b", "Work: Judgement: a b"]),
        ("- a b (70%).", @["Judgement: a b", "Work: a b"]),
        ("- Cost at list price: a b (70%).", @["Cost: a b", "Work: Cost at list price: a b"])]:
      for cell in refused: check quoted(bullet, cell) == @[refusalCell(cell)]

    # Cell that differs from claim only in case of one letter is refused, with label or without.
    const
      claimed = "- Judgement: the Race leads (70%)."
        #  Hold bullet whose claim holds letters of each case, in its label and after it.
      letters = 33
        #  Count letters of `Judgement: the Race leads` and of `the Race leads`, each flipped once.
    var flipped = 0
    for claim in ["Judgement: the Race leads", "the Race leads"]:
      check quoted(claimed, claim).len == 0
      for i, c in claim:
        if c notin Letters: continue
        var cell = claim
        cell[i] = (if c.isUpperAscii: c.toLowerAscii else: c.toUpperAscii)
        check quoted(claimed, cell) == @[refusalCell(cell)]
        inc flipped
    check flipped == letters


  test "label in bold is label, so cell may drop it (7022872980 of #969)":
    # Ruling 7022872980 of #969: label in bold, as `**Judgement:**`, is label, so cell may drop
    #     it.
    #   Case as found is probe M3 of critic of build of D5 b, as test above holds it.
    #     Build `1f4d159a` read bold label as text, so it refused cell that drops it.
    # Ruling 7027197745 of #969: bold label with its colon outside bold is label too.
    #   So are `__Judgement:__` and `***Judgement:***`.
    #   Cases as found are in D2 of report of last build, and its critic.
    #     Build `9d4b7eff` read each as text, so it refused cell that drops it.
    # Label and its colon in each form of bold, then space, at start of claim.
    #   Claim passes with it and without it.
    #   Part after first `: ` of rest is refused.
    #   So are label with no bold or no colon, and claim that drops label but keeps its marks.
    const forms = [("**", ":**"), ("**", "**:"), ("__", ":__"), ("***", ":***")]
      #  List opening and closing of each form of bold label, with colon inside or outside bold.
    for (opening, closing) in forms:
      for label in ["Judgement", "Work", "Result", "Cost", "A", "NOTE", "WorK", "Q1", "Follow-up"]:
        let
          bold = opening & label & closing
          bullet = "- " & bold & " a: b (70%)."
        for cell in [bold & " a: b", "a: b"]: check quoted(bullet, cell).len == 0
        for cell in ["b", bold & " b", label & ": a: b", opening & label & opening & " a: b",
            opening & opening & " a: b", closing & " a: b"]:
          check quoted(bullet, cell) == @[refusalCell(cell)]

    # Other bold or marked text makes no label, so cell quotes whole claim.
    #   Cases:
    #     Italic, and bold of underscores or bold and italic with colon outside.
    #     Italic around bold, and bold around italic.
    #     Two words, lower case, empty bold, space inside bold, and no space after.
    for opening in ["*Judgement:*", "_Judgement:_", "__Judgement__:", "***Judgement***:",
        "_**Judgement:**_", "**_Judgement:_**", "**Big Work:**", "**judgement:**", "**:**",
        "** Judgement:**", "**Judgement: **", "**Judgement** :"]:
      let bullet = "- " & opening & " a b (70%)."
      check quoted(bullet, opening & " a b").len == 0
      check quoted(bullet, "a b") == @[refusalCell("a b")]
    for opening in ["**Judgement:**", "**Judgement**:"]:
      check quoted("- " & opening & "a b (70%).", opening & "a b").len == 0
      check quoted("- " & opening & "a b (70%).", "a b") == @[refusalCell("a b")]

    # Claim drops one label alone, bold or not, at its start; bold label inside claim is text.
    for (bullet, cells, refused) in [
        ("- **Judgement:** Work: b (70%).", @["**Judgement:** Work: b", "Work: b"], @["b"]),
        ("- Judgement: **Work:** b (70%).", @["Judgement: **Work:** b", "**Work:** b"], @["b"]),
        ("- a **Judgement:** b (70%).", @["a **Judgement:** b"], @["b", "**Judgement:** b"])]:
      for cell in cells: check quoted(bullet, cell).len == 0
      for cell in refused: check quoted(bullet, cell) == @[refusalCell(cell)]


  test "label is any run with no space that opens with capital, then `: ` (7022872980 of #969)":
    # Ruling 7022872980 of #969: label is any run with no space that opens with capital letter.
    #   Then `: ` follows, so `Q1:` and `Follow-up:` are labels.
    #   Cases as found are probes F21 and F22 of critic of claim build.
    #     Build `1f4d159a` read label as letters alone.
    #     So it refused cell that drops `Follow-up:` or `Q1:`.
    for (found, cell) in [
        ("- Follow-up: the critic asks for one more test (60%). Resolution criterion: its " &
          "report.", "the critic asks for one more test"),
        ("- Q1: the race leads the findings (70%). Resolution criterion: it is first.",
          "the race leads the findings")]:
      check quoted(found, cell).len == 0
      check quoted(found, found[2 ..< found.find(" (")]).len == 0

    # Law: capital, then each class of character, is label, in each form of bold or not
    #     (7027197745).
    #   Run that opens with other character, or holds space, is none.
    const
      tails = ["", "1", "bc", "-up", "'s", ".", "_b", "/b", "(b)", "#2", "`b`", "*b", ":"]
        #  List rest of run after its capital: none, digit, letters, and each mark.
      openings = ["a1", "1a", "-a", "'a", ".a", "_a", "`a`", "(a)", "#a", "R b", "R1 b"]
        #  List runs that open with no capital, or hold space.
      laws = 120
        #  Count bullets of law: each tail and each opening, plain and in four forms of bold.
    var laid = 0
    for (runs, is_label) in [(tails.mapIt("R" & it), true), (openings.toSeq, false)]:
      for run in runs:
        for label in [run & ": ", "**" & run & ":** ", "**" & run & "**: ", "__" & run & ":__ ",
            "***" & run & ":*** "]:
          let bullet = "- " & label & "a: b (70%)."
          check quoted(bullet, label & "a: b").len == 0
          check (quoted(bullet, "a: b").len == 0) == is_label
          check quoted(bullet, "b") == @[refusalCell("b")]
          inc laid
    check laid == laws


  test "finding of empty cell names `No prediction` as form of miss (D2 c of #969)":
    # Ruling 7015791554, D2 c of #969: row of missing prediction holds exactly `No prediction`
    #     under `Predicted`.
    #   Guide names form.
    #   Case as found is item 13 of part 5 of report of critic of build of D5 b.
    #     Finding of empty cell asked for claim word for word alone, and named no `No prediction`.
    #     Yet cell left empty most likely counts missed prediction.
    const
      header = "| State | Confidence | Predicted | Result | Cause |\n" &
        "| --- | --- | --- | --- | --- |\n"
      missing = "| 🚫 | - | No prediction | it never ran | I started it before its block. |\n"
        #  Hold row of missing prediction, which passes wherever its reflection stands.
    let
      asked = lineUser("Build the check.", "human")
      wake = lineUser("<task-notification>timer</task-notification>", "task-notification")
      calls = wake & linesAgent("builder") & lineSaid("Started.") &
        lineHandback("builder", "abuilder") & linesAgent("critic") & lineSaid("The critic runs.") &
        lineHandback("critic")
      taken = asked & lineSaid(PREDICTION) & calls
      missed = asked & lineSaid("Read.") & calls
      alone = asked & wake & linesAgent("critic") & lineSaid("The critic runs.") &
        lineHandback("critic")

    # Empty cell in each row, two empty cells, short row, and cell of whitespace alone.
    #   Each stands where call took block, where no call took one, and where critic alone ran.
    #   Finding states rule of each cell, `No prediction` in it.
    for before in [taken, missed, alone]:
      for (rows, found) in [
          ("| 🚫 | 60% |  | missed |\n", @[refusalEmpty(1)]),
          (missing & "| 🚫 | 60% |  | missed |\n" & missing, @[refusalEmpty(2)]),
          (missing & missing & "| 🚫 | 60% |  | missed |\n", @[refusalEmpty(3)]),
          ("| 🚫 | 60% |  | a |\n| 🚫 | 60% |  | b |\n", @[refusalEmpty(1), refusalEmpty(2)]),
          ("| 🚫 | 60% |\n", @[refusalEmpty(1)]),
          ("| 🚫 | 60% |  \t  | missed |\n", @[refusalEmpty(1)])]:
        let held = blocksHeld(before & lineSaid("## Reflection\n\n" & header & rows))
        check held == found
        check held.allIt("`No prediction` (curator/knower/PROVENANCE.md, Quotes of claims)" in it)


  test "claim reads `\\|` as `|`, as cell does (7022872980 of #969)":
    # Ruling 7022872980 of #969: check reads `\|` as `|` in claim too, as it does in cell.
    #   So cell that quotes such claim with `\|` passes.
    #   Case as found is cost that record named.
    #     Build `1f4d159a` kept `\|` in claim, so cell that copied it was refused.
    #     Only cell that wrote `\\|` quoted it.
    #   Expected result of that check changes by ruling.
    const piped = "- Judgement: a \\| b (70%)."
    for cell in ["a \\| b", "Judgement: a \\| b"]: check quoted(piped, cell).len == 0
    for cell in ["a \\\\| b", "Judgement: a \\\\| b"]:
      check quoted(piped, cell) == @[refusalCell(cell.replace("\\\\|", "\\|"))]

    # Law: each count of pipes up to three, each one bare or escaped in block.
    #   Each quotes as cell that escapes each one, and refuses cell that escapes any one twice.
    const pipes = 14  #  Count bullets of law: two forms of each of one, two and three pipes.
    var laid = 0
    for count in 1 .. 3:
      for mask in 0 ..< (1 shl count):  # Pipe `n` is escaped in block where bit `n` is set.
        var written, cell: string
        for n in 0 ..< count:
          written.add "w" & $n & (if (mask shr n and 1) == 1: " \\| " else: " | ")
          cell.add "w" & $n & " \\| "
        let bullet = "- " & written & "end (70%)."
        check quoted(bullet, cell & "end").len == 0
        for n in 0 ..< count:
          let twice = cell.replace("w" & $n & " \\| ", "w" & $n & " \\\\| ") & "end"
          check quoted(bullet, twice).len == 1
        inc laid
    check laid == pipes

    # Two backslashes before pipe of block read as one, as in cell, and other escape stays.
    check quoted("- a \\\\| b (70%).", "a \\\\| b").len == 0
    check quoted("- a \\\\| b (70%).", "a \\| b") == @[refusalCell("a | b")]
    check quoted("- a \\* b (70%).", "a \\* b").len == 0
    check quoted("- Q\\|1: a (70%).", "a").len == 0  # pipe of label reads first


  test "line right under claim that opens item ends claim (choice on #969)":
    # Choice of delegate, which no comment names, covers line right under claim.
    #   Line that Markdown opens as item, as `1. ` or marker with tab, ends that claim.
    #     It ends it since Markdown reads it as new item.
    #   Cases as found are probes F08 and F09 of critic of claim build.
    #     Build `1f4d159a` read such line as text of claim above it.
    #     So its percentage became confidence of that claim.
    for (bullets, cells) in [
        ("- Judgement: the race leads the findings (70%). Resolution criterion: it is first.\n" &
          "- Judgement: no test is weakened (85%).\n1. Work: four commits (60%).",
          @["the race leads the findings", "no test is weakened"]),
        ("- Judgement: no test is weakened (85%).\n-\tWork: four commits (60%).",
          @["no test is weakened"])]:
      for cell in cells: check quoted(bullets, cell).len == 0
      check quoted(bullets, "four commits") == @[refusalCell("four commits")]  # opens no claim

    # Law: each form under claim `a b`, or under claim `a b d` that wraps once, at each indent:
    #   It ends claim where pandoc 3.1.3 of GFM breaks paragraph.
    #   It goes on with claim where pandoc reads text of claim.
    #   Below two columns each marker of item ends claim.
    #   From two, line stands inside bullet.
    #     There only marker or number of value 1 with text after it ends claim (CommonMark, List
    #         items).
    #     So `01.` does as `1.` does.
    #   Cases as found are `01. c` and `001) c` of critic of last build.
    #     There build `9d4b7eff` compared text `01` with `1`.
    #   Breaks X9 and X2 of that critic are cases too, which no test caught.
    #     They are wrapped claim, and colon after number.
    const
      indents = ["", " ", "  ", "   ", "    ", "\t", "     "]
        #  List indents of zero to five columns, tab as four.
      forms = [("1. c", true), ("1) c", true), ("1.\tc", true), ("-\tc", true), ("*\tc", true),
        ("+\tc", true), ("- c", true), ("* c", true), ("01. c", true), ("001) c", true),
        ("2. c", false), ("10) c", false), ("123456789. c", false), ("2.\tc", false),
        ("0. c", false), ("02. c", false), ("1.", false), ("2)", false), ("*", false),
        ("+", false), ("1. ", false)]
        ## List lines that open item below two columns, and whether they open one from two columns.
      texts = ["1234567890. c", "1.c", "1: c", "c", "c (70%)"]
        #  List lines that open no item: ten digits, no space after mark, colon, and text.
      openers = [("- a b\n", "a b"), ("- a b\n  d\n", "a b d")]
        #  List claims above each line: on one line, and wrapped once.
      lines = 364
        #  Count cases of law: each form and each text at each indent, under each claim.
    var laid = 0
    for (opener, claim) in openers:
      for indent in indents:
        let is_inside = indent.len >= 2 or indent == "\t"
        for (form, is_inside_item) in @forms & texts.mapIt((it, false)):
          let
            bullets = opener & indent & form
            is_item = form notin texts and (not is_inside or is_inside_item)
          check (quoted(bullets, claim).len == 0) == is_item
          inc laid
    check laid == lines


  test "costs of read of claim stay as record names them (#969)":
    # Record, Quotes of claims, names these costs, which critic of build of D5 b found by probe.
    #   Each holds here so that change to it shows.
    # Indent of one to three spaces, `1.`, or tab after marker opens no claim, so no cell quotes
    #   that bullet.
    for bullet in [" - a b (70%).", "   - a b (70%).", "-\ta b (70%).", "*\ta b (70%).",
        "1. a b (70%).", "1) a b (70%)."]:
      for cell in ["a b", bullet.strip.split(maxsplit = 1)[1]]:
        check quoted(bullet, cell) == @[refusalCell(cell)]

    # Bullet that is no claim, as question, reads as one.
    check quoted("- Judgement: does it hold?", "does it hold?").len == 0

    # Percentage in brackets after confidence, before mark or end, is last one.
    #   So claim runs past its confidence up to it (probe F20 of critic of claim build).
    const after = "- Judgement: the replay refuses fewer stops (70%), as 2 of 54 (4%). " &
      "Resolution criterion: the replay."
    for cell in ["the replay refuses fewer stops (70%), as 2 of 54",
        "Judgement: the replay refuses fewer stops (70%), as 2 of 54"]:
      check quoted(after, cell).len == 0
    check quoted(after, "the replay refuses fewer stops") ==
      @[refusalCell("the replay refuses fewer stops")]

    # From six columns of indent, Markdown reads line under claim as text of claim.
    #   Yet item or bullet there ends claim, as each does at two columns (test of line under
    #       claim above).
    for form in ["1. c", "1) c", "-\tc", "- c", "* c"]:
      check quoted("- a b\n      " & form, "a b").len == 0
      check quoted("- a b\n      " & form, "a b " & form.splitWhitespace.join(" ")).len == 1

    # Capital word and colon that open claim make label, whatever sentence they open.
    #   E.g. `Koch:` of probe F17 of critic of claim build (7022872980).
    #   Capital outside `A` to `Z` makes none.
    const capital = "- Koch: the check passes at the head (80%). Resolution criterion: the log."
    for cell in ["Koch: the check passes at the head", "the check passes at the head"]:
      check quoted(capital, cell).len == 0
    check quoted("- Écart: a b (70%).", "Écart: a b").len == 0
    check quoted("- Écart: a b (70%).", "a b") == @[refusalCell("a b")]

    # Each capital from `A` to `Z` opens label (break X14 of critic of last build, which dropped
    #   `Z`).
    for capital in 'A' .. 'Z':
      check quoted("- " & capital & "b: a (70%).", "a").len == 0

    # Words of percentiles read in lower case alone.
    #   So `, As the 10th` opens none, and claim runs to its criterion.
    #   Break X1 of critic of last build read them in any case.
    const upper = "- Work: cost: $1, $2 and $3, As the 10th, 50th and 90th percentiles. " &
      "Resolution criterion: the usage."
    check quoted(upper, "cost: $1, $2 and $3, As the 10th, 50th and 90th percentiles").len == 0
    check quoted(upper, "cost: $1, $2 and $3") == @[refusalCell("cost: $1, $2 and $3")]

    # Words of criterion that claim quotes in its text end it there, as mark does (critic of
    #     last build).
    #   So cell quotes claim up to them.
    const quoting = "- Judgement: the hook reads `. **Resolution criterion:**` as mark (70%). " &
      "Resolution criterion: the report."
    check quoted(quoting, "the hook reads `").len == 0
    check quoted(quoting, "the hook reads `. **Resolution criterion:**` as mark") ==
      @[refusalCell("the hook reads `. **Resolution criterion:**` as mark")]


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
    check read.allIt(it.is_row and it.forms.len == 1)
    check read[0].forms == @["Its last commit passes `nim r koch check` with 0 findings."]
    check read[7].forms == @["The builder takes 20 to 120 min."]
    check read.mapIt(it.is_number) == @[false, false, false, false, false, true, true, true]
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

    # Block of bullets takes none of these, so block of delegate that runs at merge still serves.
    check heldBlock(PREDICTION).len == 0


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
    # Block of bullets states confidence in brackets where its claim ends, and takes same check.
    #   It is form of #1117, whose reflection quoted under `Predicted`.
    for cell in ["40%", "98.5%"]:
      check heldBlock(PREDICTION.replace("(60%)", "(" & cell & ")")) ==
        @[side & " (GUIDE.md, Prediction, critic and reflection); got `" & cell &
          "` for claim `2`"]
    check heldBlock(PREDICTION.replace("(60%)", "(51%)")).len == 0
    check heldBlock(PREDICTION).len == 0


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

    # Block of bullets takes neither, whatever it counts (cost).
    #   Its 3 numbers and 1 count stand under floor of tables.
    check heldBlock(NUMBERS_BULLETS).len == 0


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


  test "block of tables holds no bullet beside them, as bullet and row take one key (#1028)":
    # Case as found: bullet at position 1 and row 1 of table of one block took one key of log.
    #   So `appendClaims` dropped one row.
    #   Domain: bullet of each marker before, between and after tables, and two bullets.
    #     Bullet holds number of claim of table or none.
    const rule = "block that holds table whose header holds `#`, `Judgement`, `Estimate @ 90%` " &
      "or `Resolution criterion` holds no bullet beside it (GUIDE.md, Prediction, critic and " &
      "reflection); got `"
    let found = PREDICTION_TABLES.replace("**Judgements.**",
      "- Work: four to eight findings (60%).\n\n**Judgements.**")
    check found.forecasts.mapIt(it.position).count(1) == 2  # bullet and row share one number
    check heldBlock(found) == @[rule & "Work: four to eight findings`"]  # case as found
    for marker in ["-", "*", "+"]:
      for before in ["**Judgements.**", "**Estimates.**", "**Working:**"]:
        for (bullet, claim) in [("Work: four to eight findings (60%).",
            "Work: four to eight findings"), ("the report ranks 9 findings (60%).",
            "the report ranks 9 findings")]:
          let text = PREDICTION_TABLES.replace(before, marker & " " & bullet & "\n\n" & before)
          check heldBlock(text) == @[rule & claim & "`"]
    let two = PREDICTION_TABLES.replace("**Working:**",
      "- Work: a (60%).\n- Work: b (70%).\n\n**Working:**")
    check heldBlock(two) == @[rule & "Work: a`", rule & "Work: b`"]
    check heldBlock(PREDICTION).len == 0  # bullets alone, as block of delegate that runs at merge

    # Table of claims that reads no row of claims still makes bullet beside it refused.
    #   E.g. one of criteria alone, form that #1466 replaced, or one character off its form.
    #   It does so since its rows share numbers too.
    let criteria = "## Prediction\n\n**Subagent:** builder of the fix, fresh context.\n\n" &
      "- Work: four to eight findings (60%).\n\n| # | Resolution criterion |\n| --- | --- |\n" &
      "| 1 | The line. |\n"
    check heldBlock(criteria)[0] == rule & "Work: four to eight findings`"
    check heldBlock(criteria.replace("| # | Resolution criterion |",
      "| # | Resolution criteria |"))[0] == rule & "Work: four to eight findings`"


  test "bullet with indent, or item of number, under basis passes, as it holds no claim (#1028)":
    # Case as found (finding 3 of third critic): bullet indented under `**Basis:**` passed.
    #   Yet GUIDE.md said hook refuses bullet beside tables.
    #   Domain, under basis of block of tables:
    #     Each marker of bullet at each indent of one to four spaces or tab.
    #     Item of number.
    #   None reads as claim, so none takes key of log that row takes.
    #   Bullet with no indent does.
    const
      basis = "**Basis:** what this delegate knows, with no new read."
      rule = "block that holds table whose header holds `#`, `Judgement`, `Estimate @ 90%` " &
        "or `Resolution criterion` holds no bullet beside it (GUIDE.md, Prediction, critic and " &
        "reflection); got `"
    func listed(opening: string): string =
      ## Write block of tables whose basis lists two items, each opening with opening.
      PREDICTION_TABLES.replace(basis, "**Basis:** what this delegate knows:\n\n" & opening &
        "the diff of `main`\n" & opening & "the report")
    var count = 0
    for marker in ["- ", "* ", "+ "]:
      for indent in [" ", "  ", "   ", "    ", "\t"]:
        check listed(indent & marker).forecasts.len == 8  # claims of tables alone
        check heldBlock(listed(indent & marker)).len == 0
        inc count
      check heldBlock(listed(marker)) == @[rule & "the diff of `main``", rule & "the report`"]
    check count == 3 * 5
    for item in ["1. ", "1) ", "  1. "]:
      check heldBlock(listed(item)).len == 0 and listed(item).forecasts.len == 8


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
    check subagents.blocksTaken(KINDS) == @[1]
    check blocksHeld(text).len == 0  # broken block stands in earlier turn


  test "row of reflection quotes claim by its number and its text (7200557915 of #1028)":
    let whole = REFLECTION_TABLES_POSTED.fixed
    func refusal(number, text: string): string =
      ## Write finding of row of table with `#` that quotes no claim.
      "row of table of judgements or estimates of reflection names claim of `## Prediction` " &
        "block that call took by its number under `#`, and quotes that claim whole, or holds " &
        "`No prediction` (GUIDE.md, Prediction, critic and reflection); got `" & number &
        "` and `" & text & "`"
    const three = "It adds no network call to the start hook."
    check heldReflection(PREDICTION_TABLES, whole.replace("| 3 | ✅ |", "| 4 | ✅ |")) ==
      @[refusal("4", three)]  # number of other claim
    check heldReflection(PREDICTION_TABLES, whole.replace("| 3 | ✅ |", "| 9 | ✅ |")) ==
      @[refusal("9", three)]  # number of no claim
    check heldReflection(PREDICTION_TABLES, whole.replace("| 3 | ✅ |", "| three | ✅ |")) ==
      @[refusal("three", three)]
    check heldReflection(PREDICTION_TABLES, whole.replace(three, "It adds no network call.")) ==
      @[refusal("3", "It adds no network call.")]
    check heldReflection(PREDICTION_TABLES, whole.replace(three,
      three.replace(" ", "   "))).len == 0  # each run of whitespace reads as one space
    const eight = "The builder takes 20 to 120 min."
    check heldReflection(PREDICTION_TABLES, whole.replace("| 8 | ✅ | " & eight,
      "| 7 | ✅ | " & eight)) == @[refusal("7", eight)]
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

    # Bullets of delegate that runs at merge quote either way:
    #   Cell under `Predicted` quotes claim of table.
    #   Row with `#` quotes bullet by its position, with or without its label.
    check heldReflection(PREDICTION_TABLES, "## Reflection\n\n| State | Confidence | " &
      "Predicted | Result |\n| --- | --- | --- | --- |\n| ✅ | 75% | " & three & " | yes |\n").len ==
      0
    for (number, cell) in [("1", "the race to save one shared key leads the findings"),
        ("1", "Judgement: the race to save one shared key leads the findings"),
        ("2", "four to eight findings, each with `file:line`")]:
      let reflection = "## Reflection\n\n| # | State | % | Judgement | Result |\n" &
        "| --- | --- | --- | --- | --- |\n| " & number & " | ✅ | 70% | " & cell & " | yes |\n"
      check heldReflection(PREDICTION, reflection).len == 0
      check heldReflection(PREDICTION, reflection.replace("| " & number & " |", "| 3 |")) ==
        @[refusal("3", cell)]

    # Block that holds bullets and tables reads claims of both, so row quotes claim of either.
    let
      mixed = PREDICTION_TABLES.replace("**Judgements.**",
        "- Work: four to eight findings (60%).\n\n**Judgements.**")
      bullet = "## Reflection\n\n| # | State | % | Judgement | Result |\n" &
        "| --- | --- | --- | --- | --- |\n| 1 | ✅ | 60% | four to eight findings | five |\n"
    check mixed.forecasts.len == 9
    check mixed.forecasts[0].forms == @["Work: four to eight findings", "four to eight findings"]
    check heldReflection(mixed, whole).len == 0
    check heldReflection(mixed, bullet).len == 0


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
    #     Each in row of judgement, of estimate, of `No prediction`, and of table with `Predicted`.
    #   Table with `Predicted` and no column `State` reads each cell under it as empty.
    let
      whole = REFLECTION_TABLES_POSTED.fixed
      three = whole.splitLines.filterIt(it.startsWith("| 3 |"))[0]
      five = whole.splitLines.filterIt(it.startsWith("| 5 |"))[0]
      six = whole.splitLines.filterIt(it.startsWith("| 6 |"))[0]
      predicted = "## Reflection\n\n| State | Confidence | Predicted | Result | Cause |\n" &
        "| --- | --- | --- | --- | --- |\n| ✅ | 75% | It adds no network call to the start " &
        "hook. | no | It ran long. |\n"
    const ruled = "cell under `State` of each row of reflection opens with state of claim: " &
      "✅, 🚫, ⬜ or ➖ (GUIDE.md, Prediction, critic and reflection); got `"
      ## Open finding of row whose state opens with no state of claim, up to cell it read.
    proc marked(state: string): array[4, (string, string)] =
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
        (predicted.replace("| ✅ |", "| " & state & " |").replace("It ran long.", state.cause),
          "for claim `3`"),
      ]
    for state in ["✅", "🚫", "⬜", "⬜️", "➖"]:
      for (reflection, _) in marked(state):
        check heldReflection(PREDICTION_TABLES, reflection).len == 0
    for state in ["❌", "", "☑️", "✔️", "held", "held ✅", "⏸", "⏸️"]:
      for (reflection, place) in marked(state):
        check heldReflection(PREDICTION_TABLES, reflection) ==
          @[ruled & state & "` under `State` " & place]
    check heldReflection(PREDICTION_TABLES, "## Reflection\n\n| Confidence | Predicted | " &
      "Result |\n| --- | --- | --- |\n| 75% | It adds no network call to the start hook. " &
      "| no |\n") == @[ruled & "` under `State` for claim `3`"]  # no column `State`


  test "row marked ⬜ holds no cause and no arrow, as only claim with result holds them (#1425)":
    # Cause and arrow mark claim with result, so ⬜ row that holds either is miss under wrong state.
    #   Log keeps row marked ⬜ as claim that waits, so such miss would leave figures in silence.
    #   Domain: ⬜ and ⬜️, with cause, arrow, both or neither.
    #     Each in row of judgement, of estimate, of `No prediction`, and of table with `Predicted`.
    #   Row of `No prediction` with no cause passes, as log keeps no row of it (choice).
    let
      whole = REFLECTION_TABLES_POSTED.fixed
      three = whole.splitLines.filterIt(it.startsWith("| 3 |"))[0]
      five = whole.splitLines.filterIt(it.startsWith("| 5 |"))[0]
      six = whole.splitLines.filterIt(it.startsWith("| 6 |"))[0]
      predicted = "## Reflection\n\n| State | Confidence | Predicted | Result | Cause |\n" &
        "| --- | --- | --- | --- | --- |\n| ⬜ | 75% | It adds no network call to the start " &
        "hook. | no | It ran long. |\n"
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
      check heldReflection(PREDICTION_TABLES, predicted.replace("| ⬜ |", "| " & state & " |")) ==
        @[REFUSAL_OPEN & "It ran long.` under `Cause` and `no` under `Result` for claim `3`"]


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
    #   Table with no column that names form, and table with column `Predicted`, read as before.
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
        (REFUSAL_NO_TABLE, @reflection_naming), (heldBlock(PREDICTION_TABLES.replace(
        "**Working:**", "- a (60%).\n\n**Working:**"))[0], @block_naming)]:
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


  test "result of number of bullets hit or missed opens with value in unit of its text (#1028)":
    # Case as found: bullet of tokens took `170k, inside` as first number of cell, with no finding.
    #   Bullet of time took `1.5h, inside` too.
    #   Domain: each unit of bullet, each form of value and each state.
    #     Each stands under `Predicted` and under `#`.
    #   Bare value reads in unit text names, as its percentiles stand bare.
    #   Value of other unit is refused, as is cell that opens with no value.
    #     Source: finding 1 of critic of follow-up round.
    const
      numbers = "## Prediction\n\n**Subagent:** builder of the fix, fresh context.\n\n" &
        "- Work: tokens summed over its requests: 100,000, 160,000 and 300,000, as the 5th, " &
        "50th and 95th percentiles.\n- Cost: cost at list price: $0.40, $0.90 and $2.00, as " &
        "the 5th, 50th and 95th percentiles.\n- Time: time to its report, in minutes: 5, 12 and " &
        "30, as the 5th, 50th and 95th percentiles.\n- Count: findings that the report ranks: " &
        "3, 6 and 11, as the 5th, 50th and 95th percentiles.\n"
      rule = REFUSAL_OUTCOME_BULLETS
      forms = [
        ("tokens summed over its requests: 100,000, 160,000 and 300,000",
          @["170,000, inside", "170000", "170k, inside", "0.17M"],
          @["$170k", "170m, inside", "inside", "~170k"]),
        ("cost at list price: $0.40, $0.90 and $2.00",
          @["$1.10, inside", "1.10", "$1.1k"], @["1.10m", "inside"]),
        ("time to its report, in minutes: 5, 12 and 30",
          @["15 min, inside", "15, inside", "1.5 h", "900 s"],
          @["$15", "inside", "15m, inside", "1.5h", "15 m"]),
        ("Count: findings that the report ranks: 3, 6 and 11", @["12, above the 95th", "1.2k"],
          @["$12", "12m", "12 min"]),
      ]
    var count = 0
    for k, (claim, held, refused) in forms:
      for state in ["✅", "🚫", "➖", "⬜"]:
        for cell in held & refused:
          for table in ["| State | Confidence | Predicted | Result | Cause |\n" &
              "| --- | --- | --- | --- | --- |\n| " & state & " | 90% | ",
              "| # | State | Estimate @ 90% | Result | Cause |\n" &
              "| --- | --- | --- | --- | --- |\n| " & $(k + 1) & " | " & state & " | "]:
            let found = heldReflection(numbers, "## Reflection\n\n" & table & claim & " | " & cell &
              " | " & state.cause & " |\n")
            if cell in refused and state in ["✅", "🚫"]:
              check found == @[rule & cell & "` for claim `" & $(k + 1) & "`"]
              inc count
            else: check found.len == 0
    check count == 2 * 2 * (4 + 2 + 5 + 3)  # two states and two tables of each refused cell

    # Number whose text names no unit, as `Cost: $0.40, …`, takes value of any mark.
    #   It does so since it takes no score (GUIDE.md before tables: label names no unit but
    #       `Count:`).
    let unnamed = "## Prediction\n\n**Subagent:** builder of the fix, fresh context.\n\n- Cost: " &
      "$0.40, $0.90 and $2.00, as the 5th, 50th and 95th percentiles.\n"
    for cell in ["$1.10, inside", "1.10, inside", "15 min, inside", "1.1k"]:
      check heldReflection(unnamed, "## Reflection\n\n| State | Confidence | Predicted | Result " &
        "|\n| --- | --- | --- | --- |\n| ✅ | 90% | $0.40, $0.90 and $2.00 | " & cell & " |\n")
        .len == 0


  test "result of number of bullets that opens with no value is refused, as log reads none (#1028)":
    # Case as found (finding 1 of critic of follow-up round): each cell below logged no outcome.
    #   Each did so with no finding, as check read only cell that opens with value.
    #   Domain, through hook and through reader of log:
    #     Each state of each case.
    #     Each result of scored number of log of root curator (`RESULTS_LOGGED`).
    #   Hook refuses each result whose value log reads as none.
    const found = [(0, "s08, 170,000, inside"), (1, "m01: $1.10, inside"), (0, "✅ 170,000"),
      (1, "✅ $1.10, in $0.40–$2.00"), (2, "r1: 15"), (0, "~170k, inside"), (1, "about $1.10")]
    for (k, cell) in found:
      check cell.outcomeResult(CLAIMS_BULLETS[k].unitText, as_bare = true).isNone
      for state in ["✅", "🚫", "➖", "⬜"]:
        let held = heldReflection(NUMBERS_BULLETS, "## Reflection\n\n| State | Confidence | " &
          "Predicted | Result | Cause |\n| --- | --- | --- | --- | --- |\n| " & state &
          " | 90% | " & CLAIMS_BULLETS[k] & " | " & cell & " | " & state.cause & " |\n")
        check held == (if state in ["✅", "🚫"]:
          @[REFUSAL_OUTCOME_BULLETS & cell & "` for claim `" & $(k + 1) & "`"] else: @[])

    # Of results logged:
    #   These read value row holds.
    #   These read other value, as cell of four places of cost whose row of #963 logged cents.
    #   Hook refuses these, as label, marker or word before value, or no value.
    #     E.g. `r01: $0.16`, `✅ $0.35` or `🚫`.
    const
      read_same = 148  #  Count results that read value row logged.
      read_other = 17  #  Count results that read value of four places, where row logged cents.
      refused_logged = 186  #  Count results that hook refuses, as they read no value.
    var same, other, refused = 0
    for (text, cell, logged) in RESULTS_LOGGED:
      let
        prediction = "## Prediction\n\n**Subagent:** builder of the fix, fresh context.\n\n- " &
          text & ", as the 5th, 50th and 95th percentiles.\n"
        held = heldReflection(prediction, "## Reflection\n\n| State | Confidence | Predicted " &
          "| Result |\n| --- | --- | --- | --- |\n| ✅ | 90% | " & text & " | " & cell & " |\n")
        outcome = cell.outcomeResult(text.unitText, as_bare = true)
      check held == (if outcome.isNone: @[REFUSAL_OUTCOME_BULLETS & cell & "` for claim `1`"]
        else: @[])
      if outcome.isNone: inc refused
      elif outcome.get == logged: inc same
      else:
        check abs(outcome.get - logged) < 0.005  # four places, where row logged cents
        inc other
    check (same, other, refused) == (read_same, read_other, refused_logged)
    check RESULTS_LOGGED.len == read_same + read_other + refused_logged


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

    # Result of estimate or of bullet refuses digit, letter or word of time after space.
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
    const
      numbers = "## Prediction\n\n**Subagent:** builder of the fix, fresh context.\n\n" &
        "- Work: tokens summed over its requests: 100,000, 160,000 and 300,000, as the 5th, " &
        "50th and 95th percentiles.\n- Time: time to its report, in minutes: 5, 12 and 30, as " &
        "the 5th, 50th and 95th percentiles.\n"
      bullets = REFUSAL_OUTCOME_BULLETS
    for (k, claim, held, refused) in [
        (1, "tokens summed over its requests: 100,000, 160,000 and 300,000",
          @["170 k, inside", "170 000, inside"], @["170 K", "170 0, inside"]),
        (2, "time to its report, in minutes: 5, 12 and 30",
          @["15, inside", "1.5 h, inside", "15 min", "900 s"],
          @["1.5 m, inside", "15 mins", "900 sec"])]:
      for cell in held & refused:
        let found = heldReflection(numbers, "## Reflection\n\n| State | Confidence | Predicted | " &
          "Result |\n| --- | --- | --- | --- |\n| ✅ | 90% | " & claim & " | " & cell & " |\n")
        check found == (if cell in refused: @[bullets & cell & "` for claim `" & $k & "`"]
          else: @[])


  test "result refuses scale of bare cost or time, two marks of group, and other space (#1028)":
    # Case as found is finding 2 of critic of follow-up round.
    #   Bullet of time took `15 M, inside` as 15,000,000 minutes.
    #   Result `39 100,000, inside` took 39,100.
    #   `39.1 M` with no-break space took 39.1.
    #   Each took it with no finding.
    #   Domain:
    #     Each scale on bare value of each unit of bullets.
    #     Each order of two marks of group, and comma before digit.
    #     Each space of Unicode before group, scale or mark of time.
    #   Cell reads each run of ASCII whitespace as one space.
    proc bullet(k: int, cell: string): seq[string] =
      ## Read findings of reflection whose one row quotes number `k` of `NUMBERS_BULLETS`.
      heldReflection(NUMBERS_BULLETS, "## Reflection\n\n| State | Confidence | Predicted | " &
        "Result |\n| --- | --- | --- | --- |\n| ✅ | 90% | " & CLAIMS_BULLETS[k] & " | " & cell &
        " |\n")
    func refusal(k: int, cell: string): seq[string] =
      ## Write finding of result of number `k` of `NUMBERS_BULLETS` that reads no value.
      @[REFUSAL_OUTCOME_BULLETS & cell & "` for claim `" & $(k + 1) & "`"]
    check bullet(2, "15 M, inside") == refusal(2, "15 M, inside")  # case as found

    # Bare value takes unit of cost or time of its text with no scale alone.
    #   It does so since `M` of million and `m` of minutes differ by case alone.
    #   Tokens and count read each scale.
    var count = 0
    for scale in ["k", " k", "M", " M", " thousand", " million"]:
      for k in 0 .. 3:
        let cell = "15" & scale & ", inside"
        if k in [1, 2]:
          check bullet(k, cell) == refusal(k, cell)
          inc count
        else: check bullet(k, cell).len == 0
      check bullet(1, "$15" & scale).len == 0  # mark of cost reads its scale
    check count == 6 * 2

    # Value with two marks of group, or comma before digit that opens no group, reads none.
    let
      whole = REFLECTION_TABLES_POSTED.fixed
      line = whole.splitLines.filterIt(it.startsWith("| 6 |"))[0]
    proc estimate(cell: string): seq[string] =
      ## Read findings of fixed reflection whose result of estimate 6, of tokens, is cell.
      heldReflection(PREDICTION_TABLES, whole.replace(line, line.replace("39.1M, inside", cell)))
    for cell in ["39 100,000, inside", "39,100 000, inside", "39 100 000,000", "39,100,000 000",
        "39,1M, inside", "1,5"]:
      check estimate(cell) == @[REFUSAL_OUTCOME & cell & "` for claim `6`"]
      check bullet(0, cell) == refusal(0, cell)
    for text in ["39 100,000", "1 000,000", "1,23", "1,5 h", "$1,10", "12,5k"]:
      check text.valueAt.isNone
    check bullet(1, "$1,10, inside") == refusal(1, "$1,10, inside")
    check bullet(2, "1,5 h, inside") == refusal(2, "1,5 h, inside")
    check bullet(0, "170,000, inside").len == 0 and estimate("39,100,000, inside").len == 0

    # Each space of Unicode before group, scale or mark of time runs on.
    #   Spaces: no-break, figure, narrow no-break and thin space.
    #   It does so since value reads group and scale after ASCII space alone.
    count = 0
    for space in ["\u00A0", "\u2007", "\u202F", "\u2009"]:
      for (written, after) in [("39.1", "M"), ("39.1", "k"), ("39.1", "million"),
          ("39", "100 000"), ("0.0391", "Billion")]:
        let cell = written & space & after & ", inside"
        check estimate(cell) == @[REFUSAL_OUTCOME & cell & "` for claim `6`"]
        check bullet(0, cell) == refusal(0, cell)
        inc count
      check bullet(2, "1.5" & space & "h") == refusal(2, "1.5" & space & "h")
      check bullet(2, "15" & space & "inside").len == 0  # word after space ends value
    check count == 4 * 5
    check estimate("39.1 M, inside").len == 0  # one ASCII space reads scale


  test "value reads none where mark but space joins its digits, or point opens count (#1028)":
    # Case as found is finding 1 of third critic.
    #   Cell of tokens logged 1.234 for `1.234.567, inside`, and 170 for `170_000, inside` and
    #       `170'000, inside`.
    #   Bullets logged 1.234 for `1.234.567`, 170 for `170.000`, and 15 for `15:30, inside` of time.
    #   Line gave 170 tokens for `170.000 tokens`.
    #   `39.1` with zero-width space before `M` gave 39.1.
    #   Domain:
    #     Each ASCII mark but `|`, and marks of group of Unicode, glued between digits.
    #       Each stands in cell, bullets and line.
    #     Each rune of no width before group, scale or mark of time.
    #     Point in each unit.
    proc bullet(k: int, cell: string): seq[string] =
      ## Read findings of reflection whose one row quotes number `k` of `NUMBERS_BULLETS`.
      heldReflection(NUMBERS_BULLETS, "## Reflection\n\n| State | Confidence | Predicted | " &
        "Result |\n| --- | --- | --- | --- |\n| ✅ | 90% | " & CLAIMS_BULLETS[k] & " | " & cell &
        " |\n")
    func refusal(k: int, cell: string): seq[string] =
      ## Write finding of result of number `k` of `NUMBERS_BULLETS` that reads no value.
      @[REFUSAL_OUTCOME_BULLETS & cell & "` for claim `" & $(k + 1) & "`"]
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
    for (k, cell) in [(0, "1.234.567"), (0, "170.000"), (2, "15:30, inside"),
        (0, "39.1\u200BM, inside")]:
      check bullet(k, cell) == refusal(k, cell)  # case as found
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
        for k in 0 .. 3: check bullet(k, thousands) == refusal(k, thousands)
        check lined(thousands & " tokens and $14.40").len == 1
        check lined("39,100,000 tokens and $" & thousands).len == 1
        inc count
    check count == marks.len - 2
    for mark in ["\u2019", "\u02BC", "\u00B7", "\u066C", "\u2032"]:  # marks of group of Unicode
      let thousands = "170" & mark & "000"
      check thousands.valueAt.isNone
      check estimate(thousands & ", inside") ==
        @[REFUSAL_OUTCOME & thousands & ", inside` for claim `6`"]
      check bullet(0, thousands) == refusal(0, thousands)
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
        check bullet(0, cell) == refusal(0, cell)
        inc count
      check bullet(2, "1.5" & rune & "h") == refusal(2, "1.5" & rune & "h")
      check lined("39.1" & rune & "M tokens and $14.40").len == 1
      check lined("39,100,000 tokens and $14.40" & rune & "k").len == 1
      check estimate("39,100,000" & rune & ", inside").len == 0
      check bullet(1, "$1.10" & rune & ", inside").len == 0
    check count == 6 * 5

    # Tokens and count read point only where scale moves it, as each is count.
    #   Cost and time read it as decimal part, as `$1.10` and `1.5 h`.
    for cell in ["170.000", "170.5", "39.1 bn", "1.0"]:
      check estimate(cell & ", inside") == @[REFUSAL_OUTCOME & cell & ", inside` for claim `6`"]
      for k in [0, 3]: check bullet(k, cell) == refusal(k, cell)
      check lined(cell & " tokens and $14.40").len == 1
    for cell in ["39.1M", "39100k", "0.0391 billion", "39,100,000"]:
      check estimate(cell & ", inside").len == 0
      check lined(cell & " tokens and $14.40").len == 0
    for (k, cell) in [(0, "0.17M"), (3, "1.2k"), (1, "1.10"), (1, "$1.10"), (2, "1.5"),
        (2, "1.5 h")]:
      check bullet(k, cell).len == 0
    check lined("39,100,000 tokens and $14.405").len == 0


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
    const
      guide = staticRead("../../../../GUIDE.md")
      spaces = 17  #  Count places where sample line wraps, one at each space.
    let
      start = guide.find("```md\n" & HEADING_PREDICTION & "\n")
      prediction = guide[start + "```md\n".len ..< guide.find("\n```", start)] & "\n"
      opening = guide.find("```md\n" & HEADING_REFLECTION & "\n")
      reflection = guide[opening + "```md\n".len ..< guide.find("\n```", opening)] & "\n"
      at = reflection.find("**Subagent:**")
      paragraph = reflection[at ..< reflection.find("\n\n", at)]
      flat = paragraph.splitLines.mapIt(it.strip).join(" ")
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
    check held(flat.replace(" $1.10", "\n$1.10")).len == 0  # case as found
    var count = 0
    for i, c in flat:
      if c != ' ': continue
      let wrapped = flat[0 ..< i] & "\n" & flat[i + 1 .. ^1]
      check held(wrapped).len == 0
      check wrapped.figures == (some(170_000), some(1.1))
      check wrapped.figuresLine(LABELS_SUBAGENT).line == flat
      inc count
    check count == spaces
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
    check held(flat.replace(" $1.10", "\n$1.10 and $2")) == @["line `**Subagent:**` of " &
      "reflection gives tokens right before ` tokens` and cost at `$`, each one plain value " &
      "after space, as cell holds it, and value of tokens holds no group after space (GUIDE.md, " &
      "Prediction, critic and reflection); got `" & flat.replace(" $1.10", " $1.10 and $2") & "`"]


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
      blocks = ["- ", "* ", "+ ", "1. ", "2) ", "  - ", "| 5 | ", "> ", "# ", "## ", "###### "]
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


  test "each refusal of bullets cites section that states its rule (#1028)":
    # Case as found: `RULE_CELL` of `hooks.nim` cited GUIDE.md, Prediction, critic and reflection.
    #   Rules there name tables alone since #1028.
    #   So refusal of bullets cited rule that is gone.
    #   Domain: refusal of cell, of empty cell, and of reflection with no table, for bullets.
    const
      guide = staticRead("../../../../GUIDE.md")
      record = staticRead("../../PROVENANCE.md")
      heading = "### Prediction, critic and reflection"
      cited = "(curator/knower/PROVENANCE.md, Quotes of claims)"
    func textSection(text, heading: string): string =
      ## Read `##` section of heading of text, fenced lines blank, each run of whitespace as one.
      text.sections.filterIt(it.heading == heading)[0].text.fencedOut.collapsed
    let
      work = guide.textSection("## Work for subagents")
      start = work.find(heading)
      rules = work[start ..< work.find("### ", start + heading.len)]
      quotes = record.textSection("## Quotes of claims")
    check start >= 0
    check rules.count("`" & COLUMN_PREDICTED & "`") == 1  # guide states tables alone (#1028)
    check "The hook also reads the first table of a reflection whose header holds `" &
      COLUMN_PREDICTED & "` as one, for a block of bullets." in rules  # as table of claims alone
    check "A cell under `Predicted` is one whole claim of a block that a call took, or " &
      "`No prediction`." in quotes  # record states rule of cell
    check "**A claim of bullets is a bullet" in quotes  # and where claim of bullets ends

    # Each refusal that rules of bullets alone state cites record, and never guide.
    const bullet = "- Judgement: the race leads the findings (70%)."
    let refusals = quoted(bullet, "the race") & quoted(bullet, "") &
      heldReflection(PREDICTION, "## Reflection\n\nNone.\n")
    check refusals == @[refusalCell("the race"), refusalEmpty(1), REFUSAL_NO_TABLE]
    check refusals.allIt(cited in it)
    check refusals[0 .. 1].allIt("GUIDE.md" notin it)  # cell is rule of bullets alone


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
    check read.len == 7 and read.allIt(it.is_row)
    check read.mapIt(it.position) == toSeq(1..7)
    check sample(HEADING_PREDICTION).findingsPrediction.len == 0
    check blocksHeld(lineUser("Review the diff.", "human") &
      lineSaid(sample(HEADING_PREDICTION))).len == 0  # stop of turn of block
    check read.filterIt(it.estimate.isSome).mapIt(it.estimate.get.unit) ==
      @[UnitNumber.Count, UnitNumber.Tokens, UnitNumber.Cost, UnitNumber.Time]
    let rows = sample(HEADING_REFLECTION).rowsReflection
    check rows.len == 7 and rows.allIt(it.is_numbered)
    check rows.mapIt(it.number.get) == toSeq(1..7)
