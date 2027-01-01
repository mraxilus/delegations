## Replicate count of what subagent used, and check that holds reflection to it (`D1 a` of #2203).
##   Prices are those of page of prices, section Model pricing, as read on 2027-01-01.
##   Transcript is written here as harness writes it: each item of message as entry of its own.

{.experimental: "strictFuncs".}

import std/[json, math, options, os, strutils, tables, tempfiles, unittest]
import ../../../overseer/src/transcripts
import ../../../overseer/tests/suites/[fixtures, fixtures_transcripts]
import ../../src/knower/[blocks, usages]
import ./fixtures_blocks


const  #  Hold page of prices, and figures of reviewer that check reads.
  PAGE = {  # Base input, 5m cache writes, 1h cache writes, cache hits, output; dollars for MTok.
    "claude-fable-5-2": [8.0, 10.0, 16.0, 0.20, 40.0],
    "claude-fable-5-1": [10.0, 12.50, 20.0, 0.25, 50.0],
    "claude-fable-5": [10.0, 12.50, 20.0, 1.0, 50.0],
    "claude-opus-5-6": [4.0, 5.0, 8.0, 0.20, 20.0],
    "claude-opus-5-5": [4.0, 5.0, 8.0, 0.20, 20.0],
    "claude-opus-5": [5.0, 6.25, 10.0, 0.50, 25.0],
    "claude-opus-4-8": [5.0, 6.25, 10.0, 0.50, 25.0],
    "claude-sonnet-5-6": [2.0, 2.50, 4.0, 0.10, 10.0],
    "claude-sonnet-5-5": [2.0, 2.50, 4.0, 0.10, 10.0],
    "claude-sonnet-5": [2.0, 2.50, 4.0, 0.20, 10.0],
  }
    ## Hold each row of page that table of `usages.nim` holds, in order of `KindToken`.
  MODEL = "claude-opus-5-6"  ## Name model of each request whose model test leaves alone.
  AGENT = "areviewer"  ## Name agent that launch notice of `linesAgent` gives reviewer.
  RULE = "tokens and cost of reflection lie within 5% of those that transcript of its subagent " &
    "gives (GUIDE.md, Prediction, critic and reflection); got `"
    ## Open finding of figure too far from count.
  GIVES = "2,000,000 tokens and $2.00 at list price, 7 calls, 9.0 min"
    ## Hold figures of reviewer of `usageReviewer`, as line of reflection gives them.


func usageJson(tokens: Tokens): JsonNode =
  ## Write usage of request that used tokens, as API gives it.
  %*{
    "input_tokens": tokens[KindToken.Input],
    "cache_creation_input_tokens": tokens[KindToken.WriteShort] + tokens[KindToken.WriteLong],
    "cache_read_input_tokens": tokens[KindToken.Read],
    "output_tokens": tokens[KindToken.Output],
    "cache_creation": {
      "ephemeral_5m_input_tokens": tokens[KindToken.WriteShort],
      "ephemeral_1h_input_tokens": tokens[KindToken.WriteLong],
    },
    "speed": "standard", "service_tier": "standard", "inference_geo": "global",
  }


func lineRequest(
  request: string; usage: JsonNode; model = MODEL; call = ""; at = "2026-12-31T23:50:00.000Z"
): string =
  ## Write entry of request: call of tool under id where one is given, else text.
  let item =
    if call.len > 0: %*{"type": "tool_use", "id": call, "name": "Read", "input": {}}
    else: %*{"type": "text", "text": "Said."}
  $(%*{
    "type": "assistant", "requestId": request, "timestamp": at, "attributionAgent": "reviewer",
    "message": {"model": model, "content": [item], "usage": usage},
  }) & "\n"


func only(kind: KindToken; count: int): Tokens =
  ## Count tokens of one kind alone.
  result[kind] = count


func usageReviewer(tokens = 2_000_000, cost = some(2.0)): Table[string, Usage] =
  ## Give usage of reviewer under its agent.
  let usage = Usage(kind: "reviewer", tokens: KindToken.Read.only(tokens), cost: cost,
    lacking: (if cost.isNone: "claude-new" else: ""), calls: 7, minutes: some(9.0))
  {AGENT: usage}.toTable


func reflecting(line: string; cells: array[2, string] = ["2M", "$2.00"]; state = "✅"): string =
  ## Write reflection on `PREDICTION` whose line gives figures, and cells give tokens and cost.
  "## Reflection\n\n**Subagent:** reviewer of the block check, " & line & ".\n\n" &
    "| # | State | Estimate @ 90% | Result | Cause |\n| --- | --- | --- | --- | --- |\n" &
    "| 3 | " & state & " | The builder uses 1M to 4M tokens. | " & cells[0] & " | |\n" &
    "| 4 | " & state & " | The builder costs $1.00 to $4.00. | " & cells[1] & " | |\n"


proc subagentsAfter(reflection: string; kind = "reviewer"; later = ""): Subagents =
  ## Read transcript that closes with reflection on report of subagent of kind, then lines later.
  let origin = %*{"kind": "peer", "from": "a" & kind, "name": kind, "handback": true}
  (lineUser("Build it.", "human") & lineSaid(predicting(kind)) & lineUser("Timer.") &
    linesAgent(kind) & lineSaid("It runs.") &
    $(%*{"type": "user", "origin": origin, "message": {"content": "Report."}}) & "\n" &
    lineSaid(reflection) & later).toEntries.toSubagents


proc held(reflection: string; usages = usageReviewer()): seq[string] =
  ## Read messages of findings `checkBlocks` gives reflection on reviewer that used usages.
  reflection.subagentsAfter.checkBlocks(KINDS, usages).messages



suite "Usage of subagent":
  test "million tokens of each kind cost what page of prices gives, for each model of table":
    var count = 0
    for (model, prices) in PAGE:
      for kind in KindToken:
        let usage = lineRequest("r1", kind.only(1_000_000).usageJson, model).usageTranscript
        checkpoint model & " " & $kind
        check usage.tokens == kind.only(1_000_000)
        check usage.cost.isSome and usage.cost.get.almostEqual(prices[ord(kind)])
        inc count
    check count == 10 * 5


  test "request counts once over its entries, and its last one stands":
    let
      early = [2, 300, 40, 5000, 1].usageJson
      late = [2, 300, 40, 5000, 600].usageJson
      usage = (lineRequest("r1", early, call = "t1") & lineRequest("r1", late, call = "t2") &
        lineRequest("r1", late, call = "t2") & lineRequest("r2", early)).usageTranscript
    check usage.tokens == [4, 600, 80, 10_000, 601]
    check usage.calls == 2
    check usage.kind == "reviewer"
    check usage.cost.get.almostEqual(
      (4 * 4.0 + 600 * 5.0 + 80 * 8.0 + 10_000 * 0.2 + 601 * 20.0) / 1e6)


  test "iteration that other model ran counts beside totals, at price of that model":
    # Totals of usage leave iteration of advisor out, as page of advisor tool says.
    var usage = [0, 0, 0, 0, 1_000_000].usageJson
    usage["iterations"] = %*[
      {"type": "message", "output_tokens": 1_000_000},
      {"type": "advisor_message", "model": "claude-fable-5-1", "output_tokens": 1_000_000},
    ]
    let read = lineRequest("r1", usage).usageTranscript
    check read.tokens.count == 2_000_000
    check read.cost.get.almostEqual(20.0 + 50.0)


  test "usage that page prices by other rule takes no cost, and keeps its tokens":
    for (field, value, lacking) in [
      ("speed", "fast", MODEL & " at speed fast"),
      ("service_tier", "batch", MODEL & " at tier batch"),
      ("inference_geo", "us", MODEL & " in US alone"),
    ]:
      var usage = KindToken.Output.only(9).usageJson
      usage[field] = %value
      let read = (lineRequest("r1", usage) & lineRequest("r2", KindToken.Output.only(1).usageJson))
        .usageTranscript
      checkpoint lacking
      check read.cost.isNone and read.lacking == lacking
      check read.tokens.count == 10
      check read.toPhrase == "10 tokens at no known price, since table of `usages.nim` lacks `" &
        lacking & "`, 0 calls"
    let read = lineRequest("r1", KindToken.Output.only(9).usageJson, "claude-haiku-5-5")
      .usageTranscript
    check read.cost.isNone and read.lacking == "claude-haiku-5-5"

    # Entry that harness wrote itself used nothing, so its model needs no price.
    let written = lineRequest("r0", default(Tokens).usageJson, "<synthetic>") &
      lineRequest("r1", KindToken.Output.only(9).usageJson)
    check written.usageTranscript.cost.isSome


  test "time runs from prompt to last entry, and no entry before prompt counts":
    # Case as found: entry of harness stood 16 min before prompt (transcript of 2026-12-31).
    let
      before = $(%*{"type": "attachment", "timestamp": "2026-12-31T23:31:03.156Z"}) & "\n"
      prompt = $(%*{"type": "user", "timestamp": "2026-12-31T23:47:38.972Z"}) & "\n"
      said = lineRequest("r1", KindToken.Output.only(9).usageJson, at = "2026-12-31T23:54:24.377Z")
      usage = (before & prompt & said).usageTranscript
    check usage.minutes.isSome and usage.minutes.get.almostEqual(405.405 / 60)
    check usage.toPhrase == "9 tokens and $0.00 at list price, 0 calls, 6.8 min"
    check said.usageTranscript.minutes.isNone  # no prompt gives no start
    check "".usageTranscript.minutes.isNone


  test "file of subagent stands beside transcript of its delegate, and id names no other file":
    let root = createTempDir("knower", "usages")
    defer: removeDir(root)
    let transcript = root / "s1.jsonl"
    createDir(root / "s1" / "subagents" / "agent-x")  # so path through it reaches file above
    writeFile(root / "s1" / "subagents" / "agent-a1.jsonl",
      lineRequest("r1", KindToken.Output.only(9).usageJson))
    writeFile(root / "s1" / "subagents" / "agent-a2.jsonl", "no entry\n")
    writeFile(root / "s1" / "agent-a3.jsonl", lineRequest("r1", KindToken.Output.only(9).usageJson))
    let usages = transcript.readUsages(["a1", "a1", "a2", "a4", "", "x/../../agent-a3"])
    check usages.len == 1 and usages["a1"].tokens.count == 9

    # Notice gives each report that harness opened, of kinds alone.
    let opens = "<agent-message from=\"a1\">\n"
    const gives = "`reviewer` `a1` used 9 tokens and $0.00 at list price, 0 calls, by its " &
      "transcript. Give these figures in its reflection."
    check transcript.noticeUsage("Message:\n" & opens & "Report.", ["reviewer"]) == gives
    check transcript.noticeUsage(opens & opens, ["reviewer"]) == gives
    check transcript.noticeUsage(opens, ["builder"]).len == 0  # tool use, with no reflection
    check transcript.noticeUsage("  " & opens, ["reviewer"]).len == 0  # line of report itself
    check transcript.noticeUsage("<agent-message from=\"a4\">", ["reviewer"]).len == 0
    check transcript.noticeUsage("Status?", ["reviewer"]).len == 0



suite "Check of usage":
  test "line and cell of tokens and of cost lie within 5% of count, bound included":
    const right = "2,000,000 tokens and $2.00"
    for (tokens, cost, is_near) in [
      ("1,900,000", "$1.90", true), ("2,100,000", "$2.10", true), ("2M", "$2.00", true),
      ("1,899,999", "$1.89", false), ("2,100,001", "$2.11", false), ("1M", "$3.60", false),
    ]:
      for (line, cells) in [
        (tokens & " tokens and $2.00", ["2M", "$2.00"]), ("2M tokens and " & cost, ["2M", "$2.00"]),
        (right, [tokens, "$2.00"]), (right, ["2M", cost]),
      ]:
        let found = reflecting(line, cells).held
        checkpoint line & " " & $cells & " " & $found
        check found.len == (if is_near: 0 else: 1)
    check reflecting("2M tokens and $3.60").held == @[RULE & "**Subagent:** reviewer of the " &
      "block check, 2M tokens and $3.60.`, where transcript of `reviewer` gives " & GIVES]
    check reflecting(right, ["2M", "$3.60"]).held == @[RULE & "$3.60` for claim `4`, where " &
      "transcript of `reviewer` gives " & GIVES]


  test "line with both figures wrong takes one finding, and cost in whole cents passes":
    check reflecting("1M tokens and $3.60").held.len == 1
    let cents = usageReviewer(20_000, some(0.0149))
    const line = "20k tokens and $0.01"
    check reflecting(line, ["20k", "$0.01"], "➖").held(cents).len == 0
    check reflecting("20k tokens and $0.02", ["20k", "$0.02"], "➖").held(cents).len == 2


  test "call whose usage is unknown, or that table prices not, takes no check":
    const wrong = "1M tokens and $3.60"
    check reflecting(wrong).held(initTable[string, Usage]()).len == 0
    check reflecting(wrong).held(usageReviewer(cost = none(float))).len == 0
    check reflecting(wrong).subagentsAfter.checkBlocks(KINDS).len == 0


  test "critic that line `**Subagent:**` names not is held on line `**Critic:**`":
    let reflection = reflecting("9M tokens and $9.00").replace("reviewer of the block check",
      "builder of the block check").replace(".\n\n|", ".\n**Critic:** 2M tokens and $3.60.\n\n|")
    let usages = {"acritic": usageReviewer()[AGENT]}.toTable
    check reflection.subagentsAfter("critic").checkBlocks(KINDS, usages).messages == @[RULE &
      "**Critic:** 2M tokens and $3.60.`, where transcript of `critic` gives " & GIVES]


  test "hook reads transcript of each call that reflection of this turn is about, and no other":
    let subagents = reflecting("2M tokens and $2.00").subagentsAfter
    check subagents.agentsReflected(KINDS) == @[AGENT]
    check "Nothing yet.".subagentsAfter.agentsReflected(KINDS).len == 0
    let other = reflecting("2M tokens and $2.00").replace("1M to 4M", "1M to 5M")
      .replace("$4.00", "$5.00").subagentsAfter
    check other.agentsReflected(KINDS).len == 0  # no row quotes claim of its block

    # Turn after reflection reads no transcript, and holds its figures no more.
    let past = reflecting("1M tokens and $3.60").subagentsAfter(
      later = lineUser("Status?", "human") & lineSaid("All done."))
    check past.agentsReflected(KINDS).len == 0
    check past.checkBlocks(KINDS, usageReviewer()).len == 0
