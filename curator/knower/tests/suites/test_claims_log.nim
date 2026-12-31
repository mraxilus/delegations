## Replicate log of claims.
##   Suite holds rows of reflection read from transcript, line of each, and its key.
##   It holds path and project by branch, and file `stop` writes, reads back and moves.
##   Text format of each line is read back through `protoc` against `claims.proto`, field by
##       field.
##     `--encode` refuses misspelt field, which `buf convert` drops with no error.
##     Architect ruled so on #989 (comment 7053329096).
##   Cost: round trip runs `protoc`, which `tools/build.nim` declares, so machine lacking it fails.

{.experimental: "strictFuncs".}

import std/[algorithm, json, math, options, os, osproc, sequtils, sets, streams, strformat,
  strutils, tables, tempfiles, unicode]
import std/unittest
import ../../../overseer/src/[commits, domains, hooks, transcripts]
import ../../../overseer/tests/suites/fixtures
import ../../src/knower/[blocks, claims_log, claims_map, sums_exact]
import ./fixtures_limits


const  #  Name branch whose log suite writes, and hold parts of entry its rows come from.
  KINDS = ["builder", "critic", "resolver", "reviewer"]
    ## List kinds templates of scratch root name.
    ##   `resolver` stays, since log still reads each row that resolver marked.
  UUID_DELEGATE = "06f787d6-e4d8-50f2-be13-7dd6e7b6391d"
    ## Name delegate by `sessionId` of each entry of reflection: UUIDv5, as harness writes it.
  UUID_ENTRY = "c9df8686-c1c7-4069-8bd0-556fe7a6f9da"  ## Name `uuid` of entry of reflection.
  STAMP = "2026-11-20T11:57:03.512Z"  ## Hold `timestamp` of entry of reflection.
  MODEL = "model-a"  ## Name model result of each call names, unless test names other.
  PROJECT = "contributor/bangu/rictadni"  ## Name project rows of `BRANCH` belong to.
  BRANCH = "contributor/bangu/rictadni/outside-names"  ## Name branch whose log suite writes.
  SIGNOFF_DECISION = """## Sign-off

**Role:** contributor/bangu/rictadni, branch `outside-names`

**Context:** The log of picks waits on one decision.

---

**Summary:** One decision waits.

**State:** blocked, at `3f2a9c1`, pushed

**Decisions:**

**⚠️ #1435D1. Order the decisions by home?** It blocks this delegate, and its ruling goes on
#1435.

- **a. Keep** (70%): the order stays.
- **b. Home** (20%): each home groups its decisions.
- **c. Chance** (10%): the most likely ruling comes first.

**I predict you choose a**, because the order works today.

**I recommend a (80%)**, because it costs nothing.

**Delay costs:** nothing waits.

**Next step:** Architect: rule on #1435D1.
"""
    ## Hold sign-off that asks one decision of three options, which ruling of Architect answers.
  PREDICTION_REVIEWER = """## Prediction

**Subagent:** reviewer of the diff, fresh context.

| # | % | Form | Judgement | Resolution criterion |
| --- | --- | --- | --- | --- |
| 1 | 70% | some | the race leads the findings | It is the first finding. |

| # | Estimate @ 90% | 5th | 50th | 95th | Resolution criterion |
| --- | --- | ---: | ---: | ---: | --- |
| 2 | it uses 100k to 300k tokens | 100k | 160k | 300k | The sum of its requests. |
"""
    ## Hold block of reviewer: one judgement, and one number.
  PREDICTION_CRITIC = """## Prediction

**Subagent:** critic of the report, fresh context.

| # | % | Form | Judgement | Resolution criterion |
| --- | --- | --- | --- | --- |
| 1 | 65% | some | it fails one claim of the report | The report of the critic. |
"""
    ## Hold optional block of critic.
  REFLECTION = """## Reflection

**Subagent:** reviewer of the diff, 170,000 tokens and $1.10 at list price, 57 calls, 15 min.
**Critic:** 50,000 tokens and $0.35 at list price, 20 calls, 6 min.

| # | State | % | Judgement | Result |
| --- | --- | --- | --- | --- |
| 1 | ✅ | 70% | the race leads the findings | it leads, as "high" \| first |

| # | State | Estimate @ 90% | Result |
| --- | --- | --- | --- |
| 2 | 🚫 | it uses 100k to 300k tokens | 320,000 ↑ |

| # | State | % | Judgement | Result |
| --- | --- | --- | --- | --- |
| – | 🚫 | 60% | No prediction | the resolver took none |
| 3 | 🚫 | 60% | a claim of no block | none |
| 1 | ⬜ | 65% | it fails one claim of the report | waits on the resolver |
"""
    ## Hold reflection whose rows are claim of reviewer, number, and missed prediction.
    ##   Its other rows are cell quoting no claim, and claim of critic.
  ROW_RACE = "| 1 | ✅ | 70% | the race leads the findings | it leads, as \"high\" \\| first |"
    ## Hold row of `REFLECTION` that marks claim of race as hit.
  ROW_RACE_MISSED = "| 1 | 🚫 | 70% | the race leads the findings | it leads second |"
    ## Hold that row written again in reply to refusal, as miss.
  REFLECTION_RACE = """## Reflection

**Subagent:** reviewer of the diff, 90,000 tokens and $0.60 at list price, 30 calls, 8 min.

| # | State | % | Judgement | Result |
| --- | --- | --- | --- | --- |
| 1 | ✅ | 70% | the race leads the findings | it leads |
"""
    ## Hold reflection on reviewer whose one row quotes claim that several blocks hold.
  PREDICTION_TABLE = """## Prediction

**Subagent:** reviewer of the diff, fresh context.

**Judgements.** One claim.

| # | % | Form | Judgement | Resolution criterion |
| --- | :---: | :---: | --- | --- |
| 1 | 85% | none | The diff weakens no test. | No assertion goes. |

**Estimates.** Four numbers.

| # | Estimate @ 90% | 5th | 50th | 95th | Resolution criterion |
| --- | --- | ---: | ---: | ---: | --- |
| 2 | The reviewer uses ~160k tokens. | 100k | 160k | 300k | The sum of its requests. |
| 3 | The reviewer costs ~$0.90. | $0.40 | $0.90 | $2.00 | The line `**Subagent:**`. |
| 4 | The reviewer takes ~12 min. | 5 min | 12 min | 30 min | The line `**Subagent:**`. |
| 5 | The report ranks ~6 findings. | 3 | 6 | 11 | The count of findings. |
"""
    ## Hold block in tables of comment 7200557915 on #1028: judgement, and number of each unit.
    ##   Each criterion stands in row of its claim, as #1466 rules.
  REFLECTION_TABLE = """## Reflection

**Subagent:** reviewer of the diff, 170,000 tokens and $1.10 at list price, 57 calls, 15 min.

**Judgements.** It held.

| # | State | % | Judgement | Result |
| --- | :---: | :---: | --- | --- |
| 1 | ✅ | 85% | The diff weakens no test. | Each assertion stands. |

**Estimates.** Three inside, one above.

| # | State | Estimate @ 90% | Result |
| --- | :---: | --- | --- |
| 2 | ✅ | The reviewer uses ~160k tokens. | 170,000, inside |
| 3 | ✅ | The reviewer costs ~$0.90. | $1.10, inside |
| 4 | ✅ | The reviewer takes ~12 min. | 15 min, inside |
| 5 | 🚫 | The report ranks ~6 findings. | 12, above the 95th |
"""
    ## Hold reflection on `PREDICTION_TABLE`.
  JUDGEMENT_TABLE = "The diff weakens no test."  ## Hold judgement both of these tables state.
  ESTIMATES_TABLE = ["The reviewer uses ~160k tokens.", "The reviewer costs ~$0.90.",
    "The reviewer takes ~12 min.", "The report ranks ~6 findings."]
    ## List estimates of `PREDICTION_TABLE`, in order, from number 2: tokens, cost, time, count.
  PARALLEL_MAX = 7  ## Bound calls that one turn starts at once, as turn of case started.
  KINDS_LAW = ["reviewer", "critic"]  ## List kinds of calls whose blocks share words in law.
  CALLS_LAW = 3  ## Bound calls whose blocks share words in law.
  LAYOUTS_FLOOR = 100  ## Bound layouts of each side of 60% from below, so law reads both.


func uuidEntry(n: int): string =
  ## Name `uuid` of entry `n` of transcript: UUIDv4 whose last group holds `n`.
  "00000000-0000-4000-8000-" & align($n, 12, '0')


func claimNamed(text: string, n: int): string =
  ## Give block or reflection of tables judgement and tokens of its own, by number `n`.
  ##   Each estimate keeps its words, so blocks of two numbers share it.
  text.replace(JUDGEMENT_TABLE, JUDGEMENT_TABLE & " " & $n).replace("170,000 tokens and",
    insertSep($(170_000 + n), ',') & " tokens and")


func idDelegate(): TypeId[Delegate] =
  ## Name `UUID_DELEGATE` as TypeID of its type, as row holds it.
  TypeId[Delegate](uuid: UUID_DELEGATE.toUuid.get)


func idEntry(text: string): TypeId[EntryTranscript] =
  ## Name entry of `uuid` text as TypeID of its type, as row holds it.
  TypeId[EntryTranscript](uuid: text.toUuid.get)


func lineEarlier(claim: Claim): string =
  ## Write row of claim in earlier form: bare delegate, with key and address stored (#1442).
  ##   Form stands before `result`, where `claims.proto` placed both fields.
  claim.lineClaim
    .replace("delegate: \"" & $claim.delegate & "\"", "delegate: \"" & $claim.delegate.uuid & "\"")
    .replace(" entry: \"" & $claim.entry & "\" row: " & $claim.row & " position: " &
      $claim.position, "")
    .replace(" result: ", " address: \"" & claim.address & "\" key: \"" & claim.key &
      "\" result: ")


func lineUser(text, kind: string): string =
  ## Write transcript line of user entry holding text, from origin of kind.
  $(%*{"type": "user", "origin": {"kind": kind}, "message": {"content": text}}) & "\n"


func lineSaid(text: string, uuid = ""): string =
  ## Write transcript line of assistant entry holding text that ends model turn.
  ##   Line is entry of delegate `UUID_DELEGATE` at `STAMP`, with uuid.
  $(%*{"type": "assistant", "uuid": uuid, "timestamp": STAMP, "sessionId": UUID_DELEGATE,
    "message": {"content": [{"type": "text", "text": text}], "stop_reason": "end_turn"}}) & "\n"


func lineFeedback(text: string): string =
  ## Write transcript line of entry harness writes where `stop` refuses turn, with its reason.
  $(%*{"type": "user", "isMeta": true, "message": {"content": "Stop hook feedback:\n" & text}}) &
    "\n"


func inputAgent(kind, effort, model: string): JsonNode =
  ## Write input of `Agent` call of kind, with effort and model where each is given.
  result = %*{"subagent_type": kind, "description": "Do the work", "prompt": "Do it."}
  if effort.len > 0: result["effort"] = %effort
  if model.len > 0: result["model"] = %model


func lineResult(id: string, resolved: string): string =
  ## Write transcript line of launch notice of call of id.
  ##   Its result names model resolved, or none where it is empty.
  var result_tool = %*{"status": "async_launched", "agentId": "a" & id}
  if resolved.len > 0: result_tool["resolvedModel"] = %resolved
  $(%*{"type": "user", "message": {"content": [{
    "type": "tool_result", "tool_use_id": id, "content": "Async agent launched.",
  }]}, "toolUseResult": result_tool}) & "\n"


func linesAgent(kind: string; effort = ""; id = ""; model = ""; resolved = MODEL): string =
  ## Write transcript lines of `Agent` call of kind, and its launch notice.
  ##   Its input holds effort and model where given.
  ##   Id is `toolu_<kind>` where none is given.
  let
    named = (if id.len > 0: id else: "toolu_" & kind)
    call = %*{"type": "assistant", "message": {"content": [{
      "type": "tool_use", "id": named, "name": "Agent", "input": inputAgent(kind, effort, model),
    }], "stop_reason": "tool_use"}}
  $call & "\n" & lineResult(named, resolved)


func linesCalling(text, kind, effort, id: string): string =
  ## Write transcript lines of one assistant entry holding text, then `Agent` call of kind.
  ##   Call stands in same message, and its launch notice and text that ends model turn follow.
  let entry = %*{"type": "assistant", "uuid": UUID_ENTRY, "timestamp": STAMP,
    "sessionId": UUID_DELEGATE,
    "message": {"content": [
      {"type": "text", "text": text},
      {"type": "tool_use", "id": id, "name": "Agent", "input": inputAgent(kind, effort, "")},
    ], "stop_reason": "tool_use"}}
  $entry & "\n" & lineResult(id, MODEL) & lineSaid("Done.")


func lineHandback(name: string): string =
  ## Write transcript line of hand-back of subagent of kind name.
  $(%*{"type": "user", "isMeta": true, "origin": {
    "kind": "peer", "from": "a" & name, "name": name, "handback": true,
  }, "message": {"content": "[Subagent hand-back] Report."}}) & "\n"


func linesPredicted(prediction, kind: string; effort = ""; id = ""; model = ""): string =
  ## Write transcript lines of block in turn of its own, timer, and call of kind it serves.
  lineSaid(prediction) & lineUser("timer", "task-notification") &
    linesAgent(kind, effort, id, model) & lineSaid("Started.") & lineHandback(kind)


iterator transcriptsShared(): (string, string) =
  ## Yield transcript of each layout of calls whose blocks share words, and each kind to name.
  ##   Block of call holds claim 1 at 85% and tokens from 100k, or claim 1 at 55% and from 200k.
  ##   Calls start in one turn after all blocks, or each after its own block.
  let blocks = [PREDICTION_TABLE, PREDICTION_TABLE.replace("| 1 | 85% |", "| 1 | 55% |")
    .replace("| 100k | 160k | 300k |", "| 200k | 250k | 300k |")]
  var layouts = @[newSeq[(string, string)]()]  # Kind of each call, and its block.
  for count in 1..CALLS_LAW:
    # Give each layout one more call, of each kind and with each block.
    var grown: typeof(layouts)
    for calls in layouts:
      for kind in KINDS_LAW:
        for written in blocks:
          grown.add calls & (kind, written.replace("**Subagent:** reviewer",
            "**Subagent:** " & kind))
    layouts = grown

    # Write calls one after other, then all at once, since hook read those two apart.
    for calls in layouts:
      let
        opening = lineUser("Review the diff.", "human")
        in_turn = toSeq(0..<count)
          .mapIt(linesPredicted(calls[it][1], calls[it][0], id = "toolu_" & $it)).join
        at_once = lineSaid(calls.mapIt(it[1]).join("\n")) &
          lineUser("timer", "task-notification") &
          toSeq(0..<count).mapIt(linesAgent(calls[it][0], id = "toolu_" & $it)).join &
          lineSaid("Started.") & calls.mapIt(lineHandback(it[0])).join
      for text in [in_turn, at_once]:
        for kind in KINDS_LAW: yield (opening & text, kind)


proc messagesHook(text: string): seq[string] =
  ## Read message of each finding that hook gives last turn of transcript.
  text.parseTurn.subagents.checkBlocks(KINDS).mapIt(it.message)


func transcriptOne(prediction, kind, reflection: string): string =
  ## Write transcript of one call of kind, with block prediction in turn of its own.
  ##   Reflection then stands in last turn.
  lineUser("Do the work.", "human") & linesPredicted(prediction, kind) &
    lineSaid(reflection, UUID_ENTRY)


func transcript(reflection = REFLECTION): string =
  ## Write transcript of reviewer and its critic, each with its block in turn of its own.
  ##   Reflection then stands in last turn.
  lineUser("Review the diff.", "human") &
    linesPredicted(PREDICTION_REVIEWER, "reviewer", "medium") &
    linesPredicted(PREDICTION_CRITIC, "critic") & lineSaid(reflection, UUID_ENTRY)


proc claimsRead(text: string; is_reply = false): seq[Claim] =
  ## Read claims of last turn of transcript, with effort `xhigh` for template of critic.
  ##   Reply to refusal reads turn before it too.
  text.parseTurn.subagents.claimsTurn(KINDS, {"critic": "xhigh"}.toTable, PROJECT, is_reply)


proc claimsProject(project: string): seq[Claim] =
  ## Read claims of last turn of transcript as project writes them, key unique to project.
  ##   Call names project, so key unique to it, since reader derives key from fields (#1442).
  ##     Key parts by `/`, so call takes `_` in place of each `/` of project.
  for claim in transcript().claimsRead:
    var each = claim
    each.project = project
    each.call = each.call & "_" & project.replace('/', '_')
    result.add each


func rowsNumbered(name: string, count: int; project = PROJECT): seq[Claim] =
  ## Make claims of project whose keys differ, by call that joins name and number of each.
  for i in 0..<count:
    result.add Claim(
      date: STAMP[0..9],
      delegate: idDelegate(),
      project: project,
      kind: "reviewer",
      call: "toolu_" & name.replace('/', '_') & "_" & $i,
      text: "it finds nothing",
      confidence: 0.8,
      state: State.Hit,
      position: 1,
    )


proc rowsProject(project: string): string =
  ## Render claims of project (`claimsProject`) as rows of log, one line each.
  project.claimsProject.mapIt(it.lineClaim & "\n").join


proc rowKind(kind: string, n: int): string =
  ## Render row `n` of first claim of transcript under kind, one line of log, key unique to `n`.
  ##   Position `n` makes key unique, since reader derives key from fields (#1442).
  var each = transcript().claimsRead[0]
  each.kind = kind
  each.position = n
  each.lineClaim & "\n"


proc repoBranch(branch: string): string =
  ## Make throwaway repository on branch, with identity commit of hook takes from config.
  result = repoTemp()
  for setting in ["user.name Test", "user.email test@example.invalid", "commit.gpgsign false"]:
    discard result.git("config " & setting)
  discard result.git("checkout -q -b " & branch)


proc subject(root: string): string =
  ## Read subject of last commit.
  root.git("log -1 --format=%s").strip


proc rootTemplates(): string =
  ## Make scratch root whose templates name each of `KINDS`, critic with effort `xhigh`.
  result = createTempDir("claims_", "_root")
  createDir(result / DIRECTORY_AGENTS)
  for kind in KINDS:
    let effort = (if kind == "critic": "effort: xhigh\n" else: "")
    writeFile(result / DIRECTORY_AGENTS / kind & ".md", "---\nname: " & kind & "\n" & effort &
      "---\n")


proc protoc(verb, input: string): tuple[output: string, code: int] =
  ## Run `protoc` with verb `--encode` or `--decode` of `claims.Log`, in folder of `claims.proto`.
  ##   Feed it input, and give its output whole and its exit code.
  ##   Output is read whole, never by line, since `--encode` writes bytes that reading by line
  ##       changes.
  ##   Input is small, so writing all of it first fills no pipe.
  let process = startProcess(
    "protoc",
    currentSourcePath().parentDir / "../../src/knower",
    [verb & "=claims.Log", "claims.proto"],
    options = {poUsePath, poStdErrToStdOut},
  )
  process.inputStream.write(input)
  process.inputStream.close()
  result.output = process.outputStream.readAll
  result.code = process.waitForExit
  process.close


func fieldsMessage(schema, message: string; label = ""): seq[string] =
  ## Read name of each field of message of schema text, in order of lines.
  ##   Label, as `repeated`, keeps each field that it opens alone; empty label keeps each.
  var is_inside = false
  for line in schema.splitLines:
    let row = line.strip
    if row.startsWith("message " & message & " {"):
      is_inside = true
    elif is_inside and row.startsWith("}"):
      break
    elif is_inside and row.len > 0 and not row.startsWith("//") and not row.startsWith("reserved"):
      let
        words = row.split({' ', '='}).filterIt(it.len > 0)
        at = (if words[0] in ["optional", "repeated"]: 2 else: 1)
      if label.len > 0 and words[0] != label: continue
      if words.len > at: result.add words[at]


proc outcomeLogged(k: int, cell: string): Option[float] =
  ## Read outcome that log gives estimate `k` of `ESTIMATES_TABLE`, whose result is cell.
  let claims = transcriptOne(PREDICTION_TABLE, "reviewer", "## Reflection\n\n**Subagent:** " &
    "reviewer of the diff, 170,000 tokens and $1.10 at list price.\n\n| # | State | Estimate @ " &
    "90% | Result |\n| --- | --- | --- | --- |\n| " & $(k + 2) & " | ✅ | " & ESTIMATES_TABLE[k] &
    " | " & cell & " |\n").claimsRead
  doAssert claims.len == 1 and claims[0].position == k + 2, cell
  claims[0].number.get.outcome



suite "Log of claims":
  test "each number of text reads with its groups and decimal part, and nothing around it":
    check "100,000, 160,000 and 300,000".numbersIn == @[100_000.0, 160_000.0, 300_000.0]
    check "$0.06, $0.13 and $0.30".numbersIn == @[0.06, 0.13, 0.30]
    check "52 of 60, 2.4°, 1,23".numbersIn == @[52.0, 60.0, 2.4, 1.0, 23.0]
    check "1.75.0 and 9.".numbersIn == @[1.75, 9.0]  # digit after point opens no number
    check "none here".numbersIn.len == 0


  test "each row quoting claim of block call took is claim, with its call, marks and figures":
    let claims = transcript().claimsRead
    check claims.mapIt(it.text) == @[
      "the race leads the findings",
      "it uses 100k to 300k tokens",
      "it fails one claim of the report",
    ]
    let first = claims[0]
    check first.date == "2026-11-20"
    check first.delegate == idDelegate()
    check first.project == PROJECT
    check (first.kind, first.call) == ("reviewer", "toolu_reviewer")
    check first.model == ""  # `D1 b` of #1025: row names no model
    check first.effort == "medium"  # input of call, ahead of template
    check first.confidence == 0.7
    check first.state == State.Hit
    check (first.tokens, first.cost) == (170_000, 1.1)
    check (first.entry, first.row, first.position) == (idEntry(UUID_ENTRY), 1, 1)
    check first.address == UUID_DELEGATE & "/" & UUID_ENTRY & "/1"
    check first.key == UUID_DELEGATE & "/toolu_reviewer/1/STATE_HIT"
    check first.result == "it leads, as \"high\" | first"
    check first.number.isNone


  test "number takes its percentiles from its cells, and its outcome from its result":
    let number = transcript().claimsRead[1]
    check number.state == State.Miss
    check number.confidence == 0.9  # each estimate states it
    check number.key == UUID_DELEGATE & "/toolu_reviewer/2/STATE_MISS"
    check number.number.isSome
    let percentiles = number.number.get
    check (percentiles.low, percentiles.median, percentiles.high) == (1e5, 1.6e5, 3e5)
    check percentiles.outcome == some(320_000.0)
    let silent = transcript(REFLECTION.replace("320,000 ↑", "above")).claimsRead[1]
    check silent.number.get.outcome.isNone


  test "claim of block of critic takes call of critic, with its line and effort of template":
    let critic = transcript().claimsRead[2]
    check (critic.kind, critic.call) == ("critic", "toolu_critic")
    check critic.effort == "xhigh"
    check (critic.tokens, critic.cost) == (50_000, 0.35)
    check critic.state == State.Waiting
    check critic.address == UUID_DELEGATE & "/" & UUID_ENTRY & "/5"
    check critic.key == UUID_DELEGATE & "/toolu_critic/1/STATE_WAITING"


  test "line of subagent reads each scale of its figures as cell does (#1028)":
    # Case as found: `39.1M tokens` read 39, and `39100k tokens` read 39,100.
    #   Each read as last number before ` tokens`, since tables teach `k` and `M`.
    #   Domain: each form of value that cell reads, before ` tokens` and after `$`.
    #     Each stands on line of subagent and of critic.
    #   No value that ends right before ` tokens` gives none, nor does group after space, as hook
    #       refuses each.
    #     Source is finding 2 of critic of follow-up round, where `round 2 170 000 tokens` read
    #         2,170,000.
    const
      tokens = ["39,100,000", "39100000", "39.1M", "39100k", "39.1 M", "39.1 million",
        "0.0391 billion", "39,100 k"]
      costs = ["$14.40", "$14.4", "$0.0144k", "$0.0144 k"]
    var whole = REFLECTION_TABLES_POSTED
    for (part, claim) in QUOTES_PART: whole = whole.replace(part, claim)
    for written in tokens:
      for cost in costs:
        let claims = transcriptOne(PREDICTION_TABLES, "builder", whole.replace(
          "39,100,000 tokens and $14.40", written & " tokens and " & cost)).claimsRead
        check claims.len == 8
        check claims.allIt(it.tokens == 39_100_000 and it.cost == 14.4)
    for written in ["39.1 K", "39.1 Mio", "about", "39 100 000", "round 2 170 000", "**39.1M**",
        "`39.1M`"]:
      let claims = transcriptOne(PREDICTION_TABLES, "builder", whole.replace("39,100,000 tokens",
        written & " tokens")).claimsRead
      check claims.allIt(it.tokens == 0)  # no value ends right before ` tokens`
    for (written, figures) in [("0.05M tokens and $0.35", (50_000, 0.35)),
        ("50 k tokens and $0.35", (50_000, 0.35)), ("50,000 tokens and $0.0035k", (50_000, 3.5)),
        ("50,000 tokens and **$0.35**", (50_000, 0.0)), ("50,000 tokens and $0 35", (50_000, 0.0))]:
      let critic = transcript(REFLECTION.replace("50,000 tokens and $0.35", written)).claimsRead[2]
      check (critic.tokens, critic.cost) == figures


  test "wrapped line of subagent writes its figures, and line of critic after it its own (#1028)":
    # Case as found (finding 5 of third critic): line read first line alone.
    #   So figure after wrap gave none.
    #   Domain: line wrapped before each figure, and line of critic right after it.
    const line = "**Subagent:** reviewer of the diff, 170,000 tokens and $1.10 at list price,"
    for wrap in [" 170,000", " tokens", " $1.10", " at"]:
      let claims = transcript(REFLECTION.replace(line, line.replace(wrap, "\n" & wrap.strip)))
        .claimsRead
      check claims.len == 3
      check claims[0 .. 1].allIt((it.tokens, it.cost) == (170_000, 1.1))
      check (claims[2].tokens, claims[2].cost) == (50_000, 0.35)

    # Bullet right under line ends it, so figure of bullet gives none (probe of fourth builder).
    let bulleted = transcript(REFLECTION.replace("170,000 tokens and $1.10 at list price, 57 " &
      "calls, 15 min.", "$1.10 at list price.\n- **Not predicted:** the 39,000 tokens of the " &
      "critic.")).claimsRead
    check bulleted[0 .. 1].allIt((it.tokens, it.cost) == (0, 1.1))
    check (bulleted[2].tokens, bulleted[2].cost) == (50_000, 0.35)


  test "critic that line `**Subagent:**` names reads that line, as replay of critic does":
    let
      reflection = "## Reflection\n\n**Subagent:** critic of replay C2, 12,709,459 tokens and " &
        "$5.57 at list price, 40 calls, 31 min.\n\n| # | State | % | Judgement | Result |\n" &
        "| --- | --- | --- | --- | --- |\n| 1 | ✅ | 65% | it fails one claim of the report | it " &
        "does |\n"
      text = lineUser("Check the report.", "human") &
        linesPredicted(PREDICTION_CRITIC, "critic", "max") & lineSaid(reflection, UUID_ENTRY)
      claims = text.claimsRead
    check claims.len == 1
    check (claims[0].kind, claims[0].effort) == ("critic", "max")
    check (claims[0].tokens, claims[0].cost) == (12_709_459, 5.57)


  test "claim takes latest call before reflection, of kind that reflection names":
    # Two calls of reviewer, critic, and reviewer after reflection each hold one claim.
    #   Reflection names reviewer, so second call of reviewer takes it.
    let
      critic = PREDICTION_CRITIC.replace("it fails one claim of the report",
        "the race leads the findings")
      text = lineUser("Review the diff.", "human") &
        linesPredicted(PREDICTION_REVIEWER, "reviewer", "low", "toolu_r1") &
        linesPredicted(PREDICTION_REVIEWER, "reviewer", "high", "toolu_r2") &
        linesPredicted(critic, "critic", "", "toolu_c1") & lineSaid(PREDICTION_REVIEWER) &
        lineUser("timer", "task-notification") &
        linesCalling(REFLECTION_RACE, "reviewer", "max", "toolu_r3")
      claims = text.claimsRead
    check claims.len == 1
    check (claims[0].call, claims[0].effort) == ("toolu_r2", "high")


  test "row that quotes block of later call alone is refused, as log keeps none of it":
    # Hook read blocks of every call of session, so it passed such row, and log dropped it.
    let
      opening = lineUser("Review the diff.", "human") &
        linesPredicted(PREDICTION_TABLE, "reviewer", id = "toolu_a") &
        lineSaid(PREDICTION_TABLE.claimNamed(1)) & lineUser("timer", "task-notification")
      text_own = opening & linesCalling(REFLECTION_TABLE, "reviewer", "max", "toolu_b")
      text_later = opening &
        linesCalling(REFLECTION_TABLE.claimNamed(1), "reviewer", "max", "toolu_b")
    check text_later.claimsRead.allIt(it.position != 1)
    check text_later.messagesHook.countIt("names claim of" in it) == 1
    check text_own.claimsRead.anyIt(it.position == 1)
    check text_own.messagesHook.allIt("names claim of" notin it)


  test "reflections of parallel calls whose blocks share claims write each row at its own call":
    # Case as found on 2026-12-21: turn reflected on seven reviewers, whose estimates shared words.
    #   Each shared claim took latest call, so 42 rows wrote 29 claims.
    # Domain: each count of parallel calls to `PARALLEL_MAX`, with reflections in each rotation.
    for count in 2..PARALLEL_MAX:
      for turned in 0..<count:
        let
          calls = toSeq(0..<count)
          started = calls.mapIt(linesAgent("reviewer", id = "toolu_" & $it)).join
          reflected = calls.mapIt((it + turned) mod count)
          text = lineUser("Review the diff.", "human") &
            lineSaid(calls.mapIt(PREDICTION_TABLE.claimNamed(it)).join("\n")) &
            lineUser("timer", "task-notification") & started & lineSaid("Started.") &
            lineHandback("reviewer") &
            lineSaid(reflected.mapIt(REFLECTION_TABLE.claimNamed(it)).join("\n"), UUID_ENTRY)
          claims = text.claimsRead
        check claims.len == 5 * count  # judgement of its own, and four shared estimates
        for k in calls:
          let own = claims.filterIt(it.call == "toolu_" & $k)
          check own.mapIt(it.position) == @[1, 2, 3, 4, 5]
          check own.allIt(it.tokens == 170_000 + k)  # line of its own reflection
          check own[0].text == JUDGEMENT_TABLE & " " & $k


  test "hook asks of each row what claim that log keeps asks, whichever calls share its words":
    # Cases as found by two reviews of 2026-12-24:
    #   Two parallel blocks hold claim 1, at 85% and at 55%.
    #     Hook checked first block taken, so log kept hit at 55% with no cause.
    #   Reviewer holds claim 1 at 85%, and later critic holds it at 55%.
    #     Hook checked each block, so it asked cause that hit at 85% does not need.
    # Domain: each list of one to `CALLS_LAW` calls, each of either kind and with either block.
    #   Calls start at once and one after other, and reflection names either kind.
    var (rows_doubted, rows_sure) = (0, 0)
    for transcript, kind_named in transcriptsShared():
      let text = transcript & lineSaid(REFLECTION_TABLE.replace("**Subagent:** reviewer",
        "**Subagent:** " & kind_named), UUID_ENTRY)
      let
        kept = text.claimsRead.filterIt(it.position == 1)
        asked = text.messagesHook.anyIt("says under `Cause`" in it and "for claim `1`" in it)
      check kept.len == 1  # one call takes row, and it holds no cause
      check asked == (kept[0].confidence <= 0.6)
      if asked: inc rows_doubted
      else: inc rows_sure
    check min(rows_doubted, rows_sure) >= LAYOUTS_FLOOR


  test "hook takes one mark of estimate alone, side that cells log keeps give its value":
    # Case as found by review of 2026-12-24: two blocks share words of estimate, from 100k and 200k.
    #   Hook checked cells of each block, so no mark of `170,000` passed.
    # Domain: that of law above, where block at 55% holds higher 5th percentile.
    const marks = [("✅", "170,000, inside"), ("🚫", "170,000 ↑"), ("🚫", "170,000 ↓")]
    for transcript, kind_named in transcriptsShared():
      for k, (state, value) in marks:
        let
          text = transcript & lineSaid(REFLECTION_TABLE.replace("**Subagent:** reviewer",
            "**Subagent:** " & kind_named).replace("| 2 | ✅ |", "| 2 | " & state & " |")
            .replace("170,000, inside", value), UUID_ENTRY)
          kept = text.claimsRead.filterIt(it.position == 2)
          refused = text.messagesHook.anyIt("no other arrow" in it and "for claim `2`" in it)
        check kept.len == 1
        check refused == (k != (if kept[0].number.get.low == 100_000: 0 else: 2))


  test "call of kind that reflection names takes row, though block of other kind holds more rows":
    # Critic holds both claims of reviewer, and reflection on reviewer quotes one of other critic.
    let
      block_critic = PREDICTION_TABLE.replace("**Subagent:** reviewer", "**Subagent:** critic")
      block_reviewer = PREDICTION_TABLE.claimNamed(1)
      text = lineUser("Review the diff.", "human") &
        linesPredicted(block_reviewer, "reviewer", id = "toolu_r1") &
        linesPredicted(block_critic, "critic", id = "toolu_c1") &
        lineSaid(REFLECTION_TABLE, UUID_ENTRY)
      claims = text.claimsRead
    check claims.mapIt(it.call) == @["toolu_c1"] & newSeqWith(4, "toolu_r1")


  test "row names no model, whatever result or input of call names (`D1 b` of #1025)":
    let
      text = lineUser("Review the diff.", "human") &
        lineSaid(PREDICTION_REVIEWER) & lineUser("timer", "task-notification") &
        linesAgent("reviewer", "", "", "opus", "") & lineSaid("Started.") &
        lineHandback("reviewer") & lineSaid(REFLECTION_RACE, UUID_ENTRY)
      claims = text.claimsRead
    check claims.len == 1
    check claims[0].model == ""  # input names `opus`, and result names none
    check claims[0].effort == ""  # neither call nor template of reviewer names one
    check transcript().claimsRead.allIt(it.model == "")  # each result names `MODEL`


  test "missed prediction, cell quoting no claim, row with no marker, and earlier turn give none":
    let rows = transcript().claimsRead
    check rows.allIt(it.text notin ["No prediction", "a claim of no block"])
    check transcript(REFLECTION.replace("| ✅ | 70% |", "| yes | 70% |")).claimsRead.len == 2
    check (transcript() & lineSaid("Done.")).claimsRead.len == 0  # reflection is of earlier turn


  test "reflection of tables writes eight rows of case as found, each with its unit (#1028)":
    # Case as found: example of comment 7200557915, which `D1 a` of comment 7218520265 rules.
    #   Rows 2, 4 and 5 as posted quote part of their claim, so they give none until fixed.
    var whole = REFLECTION_TABLES_POSTED
    for (part, claim) in QUOTES_PART: whole = whole.replace(part, claim)
    let
      posted = transcriptOne(PREDICTION_TABLES, "builder", REFLECTION_TABLES_POSTED).claimsRead
      claims = transcriptOne(PREDICTION_TABLES, "builder", whole).claimsRead
    check posted.mapIt(it.key.split('/')[2]) == @["1", "3", "6", "7", "8"]
    check claims.len == 8
    check claims.mapIt(it.text) == PREDICTION_TABLES.forecasts.mapIt(it.text)
    check claims.mapIt(it.confidence) == @[0.8, 0.8, 0.75, 0.75, 0.55, 0.9, 0.9, 0.9]
    check claims.allIt(it.state == State.Hit and it.kind == "builder")
    check claims.allIt((it.tokens, it.cost) == (39_100_000, 14.4))
    check claims.mapIt(it.key) == toSeq(1..8).mapIt(UUID_DELEGATE & "/toolu_builder/" & $it &
      "/STATE_HIT")
    check claims.mapIt(it.address) ==
      toSeq(1..8).mapIt(UUID_DELEGATE & "/" & UUID_ENTRY & "/" & $it)
    check claims[0 .. 4].allIt(it.number.isNone)
    check claims[5].number == some(Number(low: 5e6, median: 15e6, high: 45e6,
      outcome: some(39_100_000.0), unit: UnitNumber.Tokens))
    check claims[6].number == some(Number(low: 2.5, median: 7, high: 20, outcome: some(14.4),
      unit: UnitNumber.Cost))
    check claims[7].number == some(Number(low: 20, median: 50, high: 120, outcome: some(47.0),
      unit: UnitNumber.Time))
    check claims[7].result == "47 min, inside"


  test "judgement takes its form, and each number percentiles and unit of its cells (#1028)":
    # Domain: judgement, and number of each unit, each scale of cells, and hit and miss.
    let table = transcriptOne(PREDICTION_TABLE, "reviewer", REFLECTION_TABLE).claimsRead
    check table.mapIt(it.form) == @[FormClaim.None] & FormClaim.Unspecified.repeat(4)
    check table.mapIt(it.number.map(proc (n: Number): UnitNumber = n.unit)) == @[
      none(UnitNumber), some(UnitNumber.Tokens), some(UnitNumber.Cost), some(UnitNumber.Time),
      some(UnitNumber.Count)]
    check table[1].number.get == Number(low: 1e5, median: 1.6e5, high: 3e5,
      outcome: some(170_000.0), unit: UnitNumber.Tokens)
    check table[4].number.get == Number(low: 3, median: 6, high: 11, outcome: some(12.0),
      unit: UnitNumber.Count)


  test "estimate whose cells rise in no unit logs no row, and other claims of its block log theirs":
    # Case as found (review of #1604): estimate with `10m`, which hook refuses at stop of block.
    #   Block never mended still serves its call.
    #   Its row logged as judgement at 90%, and took score and place in rates at that level.
    # Domain: glued mark, cell that does not rise, cells of two units, and empty cell.
    let whole = transcriptOne(PREDICTION_TABLE, "reviewer", REFLECTION_TABLE).claimsRead
    for cells in ["| 10m | 15 min | 40 min |", "| 15 min | 15 min | 40 min |",
        "| 5 min | $15 | 40 min |", "| 5 min | | 40 min |"]:
      let
        block_unmended = PREDICTION_TABLE.replace("| 5 min | 12 min | 30 min |", cells)
        claims = transcriptOne(block_unmended, "reviewer", REFLECTION_TABLE).claimsRead
      check claims.mapIt(it.text) == whole.mapIt(it.text).filterIt(it != ESTIMATES_TABLE[2])
      check claims.allIt(it.number.isSome or it.form != FormClaim.Unspecified)


  test "row of block with no text is no claim, and judgement with no `%` takes that of its row":
    # Hook refuses each at stop of its block, and block never mended still serves its call.
    let
      empty = PREDICTION_TABLE.replace(JUDGEMENT_TABLE, "")
      bare = PREDICTION_TABLE.replace("| 1 | 85% |", "| 1 | |")
    check empty.forecasts.mapIt(it.position) == @[2, 3, 4, 5]
    check transcriptOne(bare, "reviewer", REFLECTION_TABLE).claimsRead[0].confidence == 0.85


  test "result of estimate reads its scale and its mark, in unit of its cells (#1028)":
    # Domain: each unit against each form of value, bare, scaled and marked.
    #   Mark of other unit, bare cost or time, or no value, gives no outcome.
    const results = [
      @[("170,000, inside", some(170_000.0)), ("170000", some(170_000.0)),
        ("170k, inside", some(170_000.0)), ("0.17M, inside", some(170_000.0)),
        ("$170k", none(float)), ("170m, inside", none(float)), ("inside", none(float))],
      @[("$1.10, inside", some(1.1)), ("1.10, inside", none(float)), ("$1.1k", some(1100.0)),
        ("1.10m", none(float)), ("about $1", none(float))],
      @[("15 min, inside", some(15.0)), ("15, inside", none(float)), ("1.5 h, inside", some(90.0)),
        ("0.25 h", some(15.0)), ("$15", none(float)), ("15m, inside", none(float)),
        ("1.5h", none(float))],
      @[("12, above the 95th", some(12.0)), ("1.2k", some(1200.0)), ("$12", none(float)),
        ("12m", none(float))],
    ]
    for k, cells in results:
      for (cell, outcome) in cells: check outcomeLogged(k, cell) == outcome


  test "result with space before scale or between groups logs whole value (#1028)":
    # Case as found: `39.1 M, inside`, `39.1 million, inside` and `39 100 000, inside` logged 39.1
    #     or 39 for estimate of tokens.
    #   Domain: each form against estimate of tokens, and against one of time.
    #   Space before mark of time, or before letter, logs no outcome.
    var whole = REFLECTION_TABLES_POSTED
    for (part, claim) in QUOTES_PART: whole = whole.replace(part, claim)
    for cell in ["39.1 M, inside", "39.1 million, inside", "39 100 000, inside", "39 100 k"]:
      let claims = transcriptOne(PREDICTION_TABLES, "builder",
        whole.replace("39.1M, inside", cell)).claimsRead
      check claims[5].number.get.outcome == some(39_100_000.0)  # case as found
    for (k, cell, outcome) in [(0, "170 k, inside", some(170_000.0)),
        (0, "0.17 Million", some(170_000.0)), (0, "170 000", some(170_000.0)),
        (0, "170 K", none(float)), (2, "1.5 h, inside", some(90.0)), (2, "15 min", some(15.0)),
        (2, "15 m", none(float))]:
      check outcomeLogged(k, cell) == outcome


  test "scale of bare cost or time, two marks of group, and other space log no outcome (#1028)":
    # Case as found (finding 2 of critic of follow-up round).
    #   `39 100,000, inside` logged 39,100.
    #   `39.1 M` with no-break space logged 39.1.
    #   Domain: each against estimate of its unit.
    for (k, cell, outcome) in [(2, "15 M, inside", none(float)), (2, "15k", none(float)),
        (1, "1.1 k", none(float)), (1, "$1.1 k", some(1100.0)),
        (0, "39 100,000, inside", none(float)), (0, "39.1\u00A0M", none(float)),
        (0, "170\u202F000", none(float)), (0, "170 k", some(170_000.0)),
        (2, "1,5 h", none(float))]:
      check outcomeLogged(k, cell) == outcome
    var whole = REFLECTION_TABLES_POSTED
    for (part, claim) in QUOTES_PART: whole = whole.replace(part, claim)
    for cell in ["39 100,000, inside", "39,1M", "39.1\u00A0M, inside", "39\u2009100\u2009000"]:
      let claims = transcriptOne(PREDICTION_TABLES, "builder",
        whole.replace("39.1M, inside", cell)).claimsRead
      check claims[5].number.get.outcome.isNone


  test "each state writes its row, and estimate that waits or is annulled takes no outcome":
    var whole = REFLECTION_TABLES_POSTED
    for (part, claim) in QUOTES_PART: whole = whole.replace(part, claim)
    const row = "| 8 | ✅ | The builder takes 20 to 120 min. | 47 min, inside |"
    for (marker, state) in [("✅", State.Hit), ("🚫", State.Miss), ("➖", State.Annulled),
        ("⬜", State.Waiting)]:
      for (cell, outcome) in [("47 min, inside", some(47.0)), ("waits on the merge", none(float))]:
        let
          changed = whole.replace(row, row.replace("✅", marker).replace("47 min, inside", cell))
          claims = transcriptOne(PREDICTION_TABLES, "builder", changed).claimsRead
        check claims.len == 8
        check claims[7].state == state
        check claims[7].key.endsWith("/8/" & ["STATE_UNSPECIFIED", "STATE_HIT", "STATE_MISS",
          "STATE_ANNULLED", "STATE_WAITING"][ord(state)])
        check claims[7].number.get.outcome == outcome
    let unmarked = whole.replace(row, row.replace("| ✅ |", "| yes |"))
    check transcriptOne(PREDICTION_TABLES, "builder", unmarked).claimsRead.len == 7


  test "sample reflection of GUIDE.md writes one row for each claim of sample prediction":
    # Delegate copies form from samples, so their rows reach log whole.
    const guide = staticRead("../../../../GUIDE.md")
    func sample(heading: string): string =
      ## Read text of sample in fence that opens with heading.
      let at = guide.find("```md\n" & heading & "\n")
      guide[at + "```md\n".len ..< guide.find("\n```", at)] & "\n"
    let
      prediction = sample(HEADING_PREDICTION)
      claims = transcriptOne(prediction, "reviewer", sample(HEADING_REFLECTION)).claimsRead
    check prediction.forecasts.len > 0
    check claims.len == prediction.forecasts.len
    check claims.mapIt(it.key.split('/')[2]) == prediction.forecasts.mapIt($it.position)
    check claims.filterIt(it.number.isSome).allIt(it.number.get.unit != UnitNumber.Unspecified and
      it.number.get.outcome.isSome)
    check claims.anyIt(it.state == State.Miss)
    check claims.allIt((it.state == State.Miss) == (it.cause.len > 0))  # each miss gives its cause


  test "row keeps cause of its reflection, and writer, reader and protoc read it back (#1216)":
    # Row of no cause ends before cell under `Cause`, which reads as empty, so its row writes none.
    var whole = REFLECTION_TABLES_POSTED
    for (part, claim) in QUOTES_PART: whole = whole.replace(part, claim)
    const cause = "I doubted that the critic checks each claim against its evidence."
    let claims = transcriptOne(PREDICTION_TABLES, "builder", whole).claimsRead
    check claims.mapIt(it.cause) == @["", "", "", "", cause, "It read the whole record.",
      "It read the whole record.", "It ran the suites twice."]
    check transcriptOne(PREDICTION_TABLES, "builder", whole.replace(cause, "None."))
      .claimsRead[4].cause.len == 0  # placeholder gives none (`isPlaceholderCause`)
    check not claims[0].lineClaim.contains(" cause: ")
    let line = claims[4].lineClaim
    check line.endsWith(" result: \"It fails two claims.\" cause: \"" & cause & "\" entry: \"" &
      $claims[4].entry & "\" row: 5 position: 5 form: FORM_SOME }")
    check line.claimLine == claims[4]
    let (encoded, code) = protoc("--encode", HEADER_LOG & line & "\n")
    check code == 0
    check protoc("--decode", encoded).output.splitLines.anyIt(it.strip ==
      "cause: \"" & cause & "\"")


  test "line writes each field in order of schema, escaped, and leaves out each default":
    let claim = transcript().claimsRead[0]
    check claim.lineClaim == "claims { date: \"2026-11-20\" delegate: \"" & $idDelegate() &
      "\" project: \"contributor/bangu/rictadni\" kind: \"reviewer\" " &
      "call: \"toolu_reviewer\" effort: \"medium\" text: \"the race leads the findings\" " &
      "confidence: 0.7 state: STATE_HIT marker: MARKER_DELEGATE tokens: 170000 cost: 1.1 " &
      "result: \"it leads, as \\\"high\\\" | first\" entry: \"" & $idEntry(UUID_ENTRY) &
      "\" row: 1 position: 1 form: FORM_SOME }"  # reader derives key and address (#1442)
    check Claim(text: "a\\b\n\t\x01").lineClaim ==
        "claims { text: \"a\\\\b\\n\\t\\x01\" marker: MARKER_DELEGATE }"
    check Claim(text: "a", marker: Marker.Resolver).lineClaim ==
        "claims { text: \"a\" marker: MARKER_RESOLVER }"
    # `stop` writes no model (`D1 b` of #1025), and schema keeps field, so writer still writes it.
    check Claim(kind: "reviewer", model: "model-a", text: "a").lineClaim ==
        "claims { kind: \"reviewer\" model: \"model-a\" text: \"a\" marker: MARKER_DELEGATE }"


  test "protoc and reader read each line back, field by field, and protoc refuses misspelt field":
    # `D1 a` of #964 (comment 7189788889): suite holds reader to `protoc` on same rows.
    var claims = transcript().claimsRead
    claims.add transcriptOne(PREDICTION_TABLE, "reviewer", REFLECTION_TABLE).claimsRead
    claims.add Claim(text: "quote \" slash \\ tab \t mark ✅ 2.4°", state: State.Annulled,
      marker: Marker.Delegate)
    claims.add Claim(text: "a\\b\n\t\x01", state: State.Hit, marker: Marker.Delegate)
    claims.add Claim(text: "b", state: State.Miss, marker: Marker.Resolver)
    claims.add Claim(model: "model-a", text: "m", state: State.Hit, marker: Marker.Delegate)
    claims.add Claim(text: "n", state: State.Hit, form: FormClaim.Other,
      confidence_mapped: some(0.875), marker: Marker.Delegate)
    let
      lines = claims.mapIt(it.lineClaim)
      (encoded, code) = protoc("--encode", HEADER_LOG & lines.mapIt(it & "\n").join)
    check code == 0
    let (decoded, back) = protoc("--decode", encoded)
    check back == 0
    check decoded.count("claims {") == claims.len
    for field in [  # as `protoc` prints each field it read, by name, from first row and others
      "date: \"2026-11-20\"", "delegate: \"" & $idDelegate() & "\"",
      "project: \"contributor/bangu/rictadni\"",
      "kind: \"reviewer\"", "call: \"toolu_reviewer\"",
      "effort: \"medium\"", "text: \"the race leads the findings\"", "confidence: 0.7",
      "state: STATE_HIT", "marker: MARKER_DELEGATE", "tokens: 170000", "cost: 1.1",
      "entry: \"" & $idEntry(UUID_ENTRY) & "\"", "row: 1", "position: 1",
      "result: \"it leads, as \\\"high\\\" | first\"", "low: 100000", "median: 160000",
      "high: 300000", "outcome: 320000", "state: STATE_WAITING", "state: STATE_ANNULLED",
      "text: \"quote \\\" slash \\\\ tab \\t mark \\342\\234\\205 2.4\\302\\260\"",
      "text: \"a\\\\b\\n\\t\\001\"", "marker: MARKER_RESOLVER", "model: \"model-a\"",
      "unit: UNIT_TOKENS", "unit: UNIT_COST", "unit: UNIT_TIME", "unit: UNIT_COUNT", "low: 0.4",
      "form: FORM_NONE", "form: FORM_OTHER", "confidence_mapped: 0.875",
    ]:
      check decoded.splitLines.anyIt(it.strip == field)
    check lines.mapIt(it.claimLine) == claims  # each field `protoc` printed, as claim holds it
    check protoc("--encode", "claims { dat: \"2026-11-20\" }\n").code != 0  # misspelt field


  test "row of earlier form reads as same claim, and writer writes TypeID form alone (#1454)":
    # Domain: bare delegate, stored key and address, as branch forked before TypeID form writes.
    let
      claim = transcript().claimsRead[0]
      earlier = claim.lineEarlier
    check earlier.claimLine == claim
    check earlier.claimLine.lineClaim == claim.lineClaim
    check earlier.keysIn == [claim.key].toHashSet
    # Trap: `protoc` 3.21 reads reserved `key` and `address` with no error, and drops each.
    #   So reader of koch alone reads entry, row and position of such row.
    let (encoded, code) = protoc("--encode", HEADER_LOG & earlier & "\n")
    check code == 0
    check protoc("--decode", encoded).output.splitLines.allIt(not it.strip.startsWith("key:"))


  test "earlier row of resolver and of pick derives key and address that log stores (#1442)":
    # Domain: real rows of log of root curator, whose prior names each row by hash of its key.
    let
      key_resolver = "06f787d6-e4d8-50f2-be13-7dd6e7b6391d/toolu_014bQ8hLgEzMRVRQNR2Rq2Rr/1/" &
        "STATE_MISS/MARKER_RESOLVER"
      address_resolver = "06f787d6-e4d8-50f2-be13-7dd6e7b6391d/" &
        "906821c0-a25d-442d-8634-67602e784d8b/1"
      key_pick = "c2bb26f2-af4e-5e00-b115-12c09d4a0508/#1441D3/1/STATE_HIT"
      address_pick = "c2bb26f2-af4e-5e00-b115-12c09d4a0508/" &
        "17dc9ad8-53c4-4d6d-86de-bd744cffd0c2/1"
      resolver = "claims { date: \"2026-11-20\" delegate: " &
        "\"06f787d6-e4d8-50f2-be13-7dd6e7b6391d\" project: \"curator\" kind: \"measurer\" " &
        "call: \"toolu_014bQ8hLgEzMRVRQNR2Rq2Rr\" effort: \"low\" text: \"the report gives 52 " &
        "of 60\" confidence: 0.8 state: STATE_MISS marker: MARKER_RESOLVER tokens: 127577 " &
        "cost: 0.3542 address: \"" & address_resolver & "\" key: \"" & key_resolver &
        "\" result: \"⬜\" }"
      pick = "claims { date: \"2026-12-14\" delegate: " &
        "\"c2bb26f2-af4e-5e00-b115-12c09d4a0508\" project: \"curator\" kind: \"pick\" " &
        "call: \"#1441D3\" text: \"Store each option of a choice as one pair of chance and " &
        "label?\" confidence: 0.55 state: STATE_HIT marker: MARKER_DELEGATE address: \"" &
        address_pick & "\" key: \"" & key_pick & "\" result: \"a. Pairs\" choice { options: " &
        "[{chance: 0.55 label: \"Pairs\"}, {chance: 0.45 label: \"Two lists\"}] chosen: \"a\" } }"
    for (line, key, address) in [
      (resolver, key_resolver, address_resolver),
      (pick, key_pick, address_pick),
    ]:
      checkpoint key
      let claim = line.claimLine  # Reader refuses row whose stored key differs from its fields.
      check claim.key == key
      check claim.address == address
      check line.keysIn == [key].toHashSet


  test "reader refuses UUID of other type or none, bare delegate of no key, and key that differs":
    let
      claim = transcript().claimsRead[0]
      line = claim.lineClaim
      earlier = claim.lineEarlier
    for (old, wrong) in [
      ($claim.delegate, $TypeId[EntryTranscript](uuid: claim.delegate.uuid)),  # other prefix
      ($claim.entry, $TypeId[Delegate](uuid: claim.entry.uuid)),
      ($claim.delegate, "s1"),  # no TypeID and no UUID
      ($claim.delegate, UUID_DELEGATE),  # bare UUID stands only beside stored key
    ]:
      checkpoint wrong
      expect ValueError: discard line.replace(old, wrong).claimLine
    for (old, wrong) in [
      ("/STATE_HIT\"", "/STATE_MISS\""),  # key names other state than field
      ("/1\" key", "\" key"),  # address of two parts names no row
      ("address: \"" & UUID_DELEGATE, "address: \"" & UUID_ENTRY),  # address names other delegate
    ]:
      checkpoint wrong
      check earlier.replace(old, wrong) != earlier
      expect ValueError: discard earlier.replace(old, wrong).claimLine

    # Tell field, form it takes and rule of TypeID that text breaks, as `D6` of #1454 asks.
    var message = ""
    let other = $TypeId[EntryTranscript](uuid: claim.delegate.uuid)
    try: discard line.replace($claim.delegate, other).claimLine
    except ValueError as error: message = error.msg
    check "Field `delegate`" in message
    check "`delegate_` then 26 characters of base32" in message
    check "rule `PrefixOther`" in message


  test "reflection whose delegate or entry is no UUID gives no row (IV.2)":
    let whole = transcript()
    check whole.claimsRead.len == 3
    check whole.replace(UUID_DELEGATE, "s1").claimsRead.len == 0
    check whole.replace(UUID_ENTRY, "u9").claimsRead.len == 0


  test "reader reads each row of writer back into same claim, and each row of log in order":
    var claims = transcript().claimsRead
    claims.add transcriptOne(PREDICTION_TABLE, "reviewer", REFLECTION_TABLE).claimsRead
    check claims.anyIt(it.number.isSome and it.number.get.unit == UnitNumber.Count)
    claims.add Claim(text: "quote \" slash \\ tab \t mark ✅ 2.4°", state: State.Annulled,
      marker: Marker.Delegate)
    claims.add Claim(text: "a\\b\n\t\x01", state: State.Hit, marker: Marker.Resolver)
    claims.add Claim(text: "carriage \r return", state: State.Hit, marker: Marker.Delegate)
    claims.add Claim(text: "n", state: State.Miss, marker: Marker.Delegate,
      number: some(Number(low: 0.15, median: 0.45, high: 1.2)))
    check claims.anyIt(it.number.isSome and it.number.get.outcome.isSome)
    for claim in claims:
      check claim.lineClaim.claimLine == claim
    check claimsLog(HEADER_LOG & claims.mapIt(it.lineClaim & "\n").join & "\n") == claims


  test "prior writes one line, and protoc and reader read each field of it back (#1049)":
    let
      prior = Prior(date_first: "2026-11-20", date_last: "2026-11-21",
        keys: @[3'u64, 14695981039346656037'u64],
        tallies: @[
          Tally(model: "model-a", effort: "high", project: "curator", kind: "reviewer",
            marker: Marker.Resolver, band: 71, rows: 5, count: 4, hits: 3, hits_band: 2,
            confidence: [2.9e-17, 3.05].toSumExact,
            score: [-2.5e-15, 120.5].toSumExact, count_number: 1,
            score_number: [77.69379682749334].toSumExact),
          Tally(kind: "quote \" kind", marker: Marker.Delegate, rows: 1),
        ])
      line = prior.linePrior
      (encoded, code) = protoc("--encode", HEADER_LOG & line & "\n" &
        transcript().claimsRead.mapIt(it.lineClaim & "\n").join)
    check '\n' notin line
    check code == 0
    let (decoded, back) = protoc("--decode", encoded)
    check back == 0
    for field in [  # as `protoc` prints each field of prior it read, by name
      "date_first: \"2026-11-20\"", "date_last: \"2026-11-21\"", "keys: 3",
      "keys: 14695981039346656037",
      "model: \"model-a\"", "effort: \"high\"", "project: \"curator\"", "kind: \"reviewer\"",
      "marker: MARKER_RESOLVER", "band: 71", "rows: 5", "count: 4", "hits: 3", "hits_band: 2",
      "confidence: 2.9e-17", "confidence: 3.05", "score: -2.5e-15", "score: 120.5",
      "count_number: 1", "kind: \"quote \\\" kind\"",
      "score_number: 77.693796827493344",  # `protoc` prints 17 digits where 15 read no way back
      "marker: MARKER_DELEGATE", "rows: 1",
    ]:
      check decoded.splitLines.anyIt(it.strip == field)
    check line.priorLine == prior  # each partial to last bit
    for field in ["keys", "tallies", "confidence", "score", "score_number"]:  # one list each
      check line.count(" " & field & ": ") == 1 and line.count(" " & field & ": [") == 1
    check Prior().linePrior.priorLine == Prior()
    check protoc("--encode", "prior { tallies { hit: 1 } }\n").code != 0  # misspelt field


  test "row of pick writes each option as block of chance and label, and option chosen as letter":
    let
      pick = Claim(date: "2026-12-14", delegate: idDelegate(), project: "curator",
        kind: KIND_PICK, call: "#1435D2", text: "Log the count of matches too?", confidence: 0.55,
        state: State.Miss, marker: Marker.Delegate, entry: idEntry(uuidEntry(1)), row: 1,
        position: 1, result: "b. Count",
        choice: some(Choice(options: @[OptionChoice(chance: 0.55, label: "Score both"),
          OptionChoice(chance: 0.45, label: "Count \"all\"")], chosen: 1)))
      first = Claim(text: "a", state: State.Hit, marker: Marker.Delegate, choice: some(Choice(
        options: @[OptionChoice(chance: 0.7), OptionChoice(label: "Home"), OptionChoice()])))
      lines = [pick.lineClaim, first.lineClaim]
    check lines[0].endsWith(" choice { options: [{chance: 0.55 label: \"Score both\"}, " &
      "{chance: 0.45 label: \"Count \\\"all\\\"\"}] chosen: \"b\" } entry: \"" & $pick.entry &
      "\" row: 1 position: 1 }")  # 7700438449
    check lines[1].endsWith(" choice { options: [{chance: 0.7}, {label: \"Home\"}, {}] " &
      "chosen: \"a\" } }")  # defaults stay out, and `a` stands
    check lines.mapIt(it.claimLine) == @[pick, first]
    let (encoded, code) = protoc("--encode", HEADER_LOG & lines.mapIt(it & "\n").join)
    check code == 0
    let (decoded, back) = protoc("--decode", encoded)
    check back == 0
    let blocks = decoded.splitLines.mapIt(it.strip).join("\n")  # Each line of `protoc` bare.
    for option in ["chance: 0.55\nlabel: \"Score both\"",
        "chance: 0.45\nlabel: \"Count \\\"all\\\"\"", "chance: 0.7", "label: \"Home\""]:
      check "options {\n" & option & "\n}" in blocks  # `protoc` reads chance and label as pair
    check "options {\n}" in blocks
    for field in ["chosen: \"b\"", "chosen: \"a\"", "entry: \"" & $pick.entry & "\"",
        "kind: \"pick\""]:
      check decoded.splitLines.anyIt(it.strip == field)

    # Read each form of list of blocks that `protoc` reads, and empty list as none.
    let choice_expected =
      some(Choice(options: @[OptionChoice(chance: 0.55), OptionChoice(chance: 0.45)], chosen: 1))
    for options in ["options: [ {chance: 0.55} , {chance: 0.45} ]",
        "options [{chance: 0.55}, {chance: 0.45}]",
        "options { chance: 0.55 } options { chance: 0.45 }",
        "options: {chance: 0.55} options: [{chance: 0.45}]",
        "options: [{chance: 0.55}] options: [] options {chance: 0.45}"]:
      let row = "claims { choice: { " & options & " chosen: \"b\" } }"
      check row.claimLine.choice == choice_expected
      check protoc("--encode", row & "\n").code == 0

    # Read back option of each letter as written, and hold no option without letter.
    for chosen in 0 .. ord('z') - ord('a'):
      let row = Claim(choice: some(Choice(chosen: chosen))).lineClaim
      check row.claimLine.choice.get.chosen == chosen
    check low(Choice.chosen) == 0
    check high(Choice.chosen) == ord('z') - ord('a')


  test "ruling of current model turn is row of pick with its choice, and earlier turn none":
    let picks = [
      Pick(name: "#1435D1", question: "Order the decisions by home?",
        options: @[OptionChoice(chance: 0.7, label: "Keep"),
          OptionChoice(chance: 0.2, label: "Home"), OptionChoice(chance: 0.1, label: "Chance")],
        chosen: 0, turn: 1, position: 1, uuid: uuidEntry(1), timestamp: STAMP,
        delegate: UUID_DELEGATE),
      Pick(name: "#1435D2", question: "Log the count of matches too?",
        options: @[OptionChoice(chance: 0.55, label: "Score"),
          OptionChoice(chance: 0.45, label: "Count")], chosen: 1, turn: 2, position: 2,
        uuid: uuidEntry(2), timestamp: "2026-12-14T02:11:48.752Z", delegate: UUID_DELEGATE),
    ]
    check claimsPicks(picks, 3, "curator") == @[Claim(date: "2026-12-14",
      delegate: idDelegate(), project: "curator", kind: KIND_PICK, call: "#1435D2",
      text: "Log the count of matches too?", confidence: 0.55, state: State.Miss,
      marker: Marker.Delegate, entry: idEntry(uuidEntry(2)), row: 2, position: 1,
      result: "b. Count",
      choice: some(Choice(options: @[OptionChoice(chance: 0.55, label: "Score"),
        OptionChoice(chance: 0.45, label: "Count")], chosen: 1)))]
    check claimsPicks(picks, 2, "curator").mapIt((it.call, it.state, it.result)) ==
      @[("#1435D1", State.Hit, "a. Keep")]
    check claimsPicks(picks, 3, "curator", is_reply = true).mapIt(it.call) ==
      @["#1435D1", "#1435D2"]  # reply reads refused turn too
    check claimsPicks(picks, 4, "curator").len == 0

    # Write no row for pick that holds no chance of option it names, since none scores it (#1441).
    for (count, chosen) in [(0, 0), (2, 2), (2, -1), (30, 27)]:  # option past `z` takes no letter
      var faulty = picks[1]
      (faulty.options, faulty.chosen) =
        (newSeqWith(count, OptionChoice(chance: 1 / count, label: "Score")), chosen)
      check claimsPicks([faulty], 3, "curator").len == 0

    # Write no row for pick whose delegate or entry is no UUID, as IV.2 types each.
    for (delegate, uuid) in [("s1", uuidEntry(2)), (UUID_DELEGATE, "u2")]:
      var unnamed = picks[1]
      (unnamed.delegate, unnamed.uuid) = (delegate, uuid)
      check claimsPicks([unnamed], 3, "curator").len == 0


  test "stop logs ruling of Architect on decision of sign-off once, as row of pick (#1435)":
    let
      root = rootTemplates()
      waiting = root / "outside" / FILE_WAITING
      ruled = lineSaid(SIGNOFF_DECISION, uuidEntry(1)) &
        $(%*{"type": "user", "uuid": uuidEntry(2), "timestamp": STAMP, "sessionId": UUID_DELEGATE,
          "origin": {"kind": "human"}, "message": {"content": "5D1 b"}}) & "\n" &
        lineSaid("Done.", uuidEntry(3))
      turn = ruled.parseTurn
    check logStop(root, BRANCH, waiting, turn.subagents, picks = turn.picks) == some(1)
    check logStop(root, BRANCH, waiting, turn.subagents, picks = turn.picks) == some(0)  # same key
    check logStop(root, BRANCH, waiting, turn.subagents, "Refused.", picks = turn.picks) == some(0)
    let row = readFile(root / pathLog(BRANCH)).claimsLog[0]
    check (row.kind, row.call, row.state, row.result) ==
      (KIND_PICK, "#1435D1", State.Miss, "b. Home")
    check row.choice == some(Choice(options: @[OptionChoice(chance: 0.7, label: "Keep"),
      OptionChoice(chance: 0.2, label: "Home"), OptionChoice(chance: 0.1, label: "Chance")],
      chosen: 1))
    check (row.project, row.address) == (PROJECT, UUID_DELEGATE & "/" & uuidEntry(2) & "/1")
    removeDir(root)


  test "log reads prior wherever merge puts it, and refuses two priors where none holds other":
    # Merge by `union` puts rows before prior, or joins two rolls, as their order of merge falls.
    let
      rows = transcript().claimsRead.mapIt(it.lineClaim & "\n").join
      prior = Prior(date_first: "2026-11-20", keys: @[1'u64],
        tallies: @[Tally(kind: "reviewer", rows: 2)]).linePrior & "\n"
      wider = Prior(keys: @[1'u64, 2],
        tallies: @[Tally(kind: "reviewer", rows: 3)]).linePrior & "\n"
      other = Prior(keys: @[2'u64], tallies: @[Tally(kind: "reviewer", rows: 2)]).linePrior & "\n"
      tallied = Prior(keys: @[1'u64], tallies: @[Tally(kind: "critic", rows: 2)]).linePrior & "\n"
    check (HEADER_LOG & rows).logText == Log(claims: transcript().claimsRead)
    check (HEADER_LOG & prior & rows).logText.prior.get.date_first == "2026-11-20"
    check (HEADER_LOG & prior & rows).claimsLog == transcript().claimsRead
    check (HEADER_LOG & prior & rows).rowsLog == transcript().claimsRead.len
    check (HEADER_LOG & rows & prior).logText.prior.get.keys == @[1'u64]  # after row
    check (HEADER_LOG & prior & prior).logText.prior.get.keys == @[1'u64]  # same line twice
    check (HEADER_LOG & prior & rows & wider).logText.prior.get.keys == @[1'u64, 2]
    check (HEADER_LOG & wider & rows & prior).logText.prior.get.keys == @[1'u64, 2]
    expect ValueError: discard (HEADER_LOG & prior & other).logText  # neither holds other
    expect ValueError: discard (HEADER_LOG & prior & tallied).logText  # same rows, other tallies
    expect ValueError: discard priorLine("prior { tallies { tallies { rows: 1 } } }")
    expect ValueError: discard priorLine("prior { claims { rows: 1 } }")  # block of no tally
    expect ValueError: discard priorLine("prior { tallies { hit: 1 } }")
    expect ValueError: discard priorLine("prior { rows: 1 }")  # field of tally outside it
    expect ValueError: discard priorLine("prior { tallies { marker: MARKER_GOOD } }")
    expect ValueError: discard priorLine("prior { tallies { band: \"a\" } }")
    expect ValueError: discard priorLine("prior { date_first: \"a\" } x }")


  test "each key counts once: in prior that names it, else in its first row; row of no key always":
    let
      a = Claim(delegate: idDelegate(), call: "c", text: "a", state: State.Hit,
        marker: Marker.Delegate, position: 1)
      b = Claim(delegate: idDelegate(), call: "c", text: "b", state: State.Hit,
        marker: Marker.Delegate, position: 2)
      keyless = Claim(text: "none", marker: Marker.Delegate)
      log = Log(claims: @[a, b, keyless, a, keyless, b],
        prior: some(Prior(keys: @[b.key.hashKey], tallies: @[Tally(rows: 1)])))
    check log.claimsCounted == @[a, keyless, keyless]
    check Log(claims: @[a, a, b]).claimsCounted == @[a, b]


  test "claim that names no marker reads back as marked by delegate, as its line writes it":
    check Claim(text: "a").lineClaim.claimLine == Claim(text: "a", marker: Marker.Delegate)


  test "reader knows each field of schema, and no field that schema lacks":
    let schema = readFile(currentSourcePath().parentDir / "../../src/knower/claims.proto")
    check schema.fieldsMessage("Claim") == @FIELDS_CLAIM
    check "reserved " & FIELDS_CLAIM_EARLIER.mapIt("\"" & it & "\"").join(", ") & ";" in schema
    check schema.fieldsMessage("Number") == @FIELDS_NUMBER
    check schema.fieldsMessage("Choice") == @FIELDS_CHOICE
    check schema.fieldsMessage("OptionChoice") == @FIELDS_OPTION_CHOICE
    check schema.fieldsMessage("Log") == @["claims", "prior"]
    check schema.fieldsMessage("Prior") == @FIELDS_PRIOR
    check schema.fieldsMessage("Tally") == @FIELDS_TALLY
    check schema.fieldsMessage("Choice", label = "repeated") == @FIELDS_REPEATED_CHOICE
    check schema.fieldsMessage("Prior", label = "repeated") == @FIELDS_REPEATED_PRIOR
    check schema.fieldsMessage("Tally", label = "repeated") == @FIELDS_REPEATED_TALLY
    for message in ["Claim", "Number", "OptionChoice"]:
      check schema.fieldsMessage(message, label = "repeated").len == 0


  test "reader refuses row that writer writes no way, and unknown field, value or block":
    expect ValueError: discard claimLine("rows { text: \"a\" }")
    expect ValueError: discard claimLine("claims { dat: \"2026-11-20\" }")
    expect ValueError: discard claimLine("claims { state: STATE_GOOD }")
    expect ValueError: discard claimLine("claims { text: \"open }")
    expect ValueError: discard claimLine("claims { result { low: 1 } }")
    expect ValueError: discard claimLine("claims { number { mean: 1 } }")
    expect ValueError: discard claimLine("claims { number { unit: UNIT_GOOD } }")
    expect ValueError: discard claimLine("claims { choice { chosen: \"a\" mean: 1 } }")
    for chosen in ["1", "\"B\"", "\"ab\"", "\"\""]:  # index, or no lowercase letter alone
      expect ValueError: discard claimLine("claims { choice { chosen: " & chosen & " } }")
    expect ValueError:  # no option chosen
      discard claimLine("claims { choice { options: [{chance: 0.5}] } }")
    for list in ["[{chance: 0.5} {}]", "[{chance: 0.5},", "[{chance: 0.5}"]:  # no comma, item, end
      let row = "claims { choice { chosen: \"a\" options: " & list & " } }"
      expect ValueError: discard row.claimLine
    for list in ["[1 2]", "[1,", "[1, 2"]:
      expect ValueError: discard priorLine("prior { keys: " & list & " }")
    expect ValueError: discard claimLine("claims { } text: \"a\" }")  # text after closing brace
    expect ValueError: discard claimLine("claims { number { number { low: 1 } } }")  # in block
    expect ValueError: discard claimLine("claims { text \"a\" }")  # no colon after name
    # Rows whose one fault is block in block, and name with no colon, so no other check refuses
    #     them.
    #   Each reads as claim where its check is gone.
    expect ValueError: discard claimLine("claims { number { number { low: 1 } }")
    expect ValueError: discard claimLine("claims { confidence 0.7 }")
    expect ValueError: discard claimLine("claims { text: \"\\x\" }")  # escape cut short
    expect ValueError: discard claimLine("claims { text: \"\\x0\" }")

    # Refuse each row of one fault that `protoc` refuses too (#1441).
    for row in [
      "claims { text: [\"a\", \"b\"] }",  # list for field of one value
      "claims { choice { chosen: [\"a\"] } }",
      "claims { choice { chosen: \"a\" options: [{chance: 0.5}, ] } }",  # empty item of list
      "claims { choice { chosen: \"a\" options: [, {chance: 0.5}] } }",
      "claims { text: \"a\" text: \"b\" }",  # field of one value twice
      "claims { choice { chosen: \"a\" chosen: \"b\" } }",
      "claims { number { low: 1 } number { low: 2 } }",
      "claims { text: a }",  # text with no quotes, and number or enum in quotes
      "claims { choice { chosen: b } }",
      "claims { confidence: \"0.5\" }",
      "claims { state: \"STATE_HIT\" }",
      "claims { choice { options: [{chance: 0.5}] chosen: \"b\" : \"c\" } }",  # field of no name
      "claims { number { low: 1 : 2 } }",
      "claims { choice { options: [{chance: 0.5}, 0.4] chosen: \"a\" } }",  # value for block
      "claims { choice { options: 0.4 chosen: \"a\" } }",
      "claims { choice: [{chosen: \"a\"}] }",  # list of blocks for block of one value
      "claims { choice { options: [{chance: 0.5 chance: 0.4}] chosen: \"a\" } }",  # in option
      "claims { choice { options: [{chance: [0.5]}] chosen: \"a\" } }",
      "claims { choice { options: [{label: x}] chosen: \"a\" } }",
      "claims { choice { options: [{chance: 0.5 {}}] chosen: \"a\" } }",
      "claims { options: [{chance: 0.5}] }",  # option outside choice
      "claims { text: \"a\\qb\" }",  # escape that writer never writes
      "claims { text: \"\\xx1\" }",  # escape of hex with no hex digit
      "claims { text: \"\\x_1\" }",
      "claims { tokens: +5 }",  # `+` that opens number, `_` in it, or 0 that opens double
      "claims { tokens: 1_000 }",
      "claims { confidence: +0.5 }",
      "claims { confidence: 1_0.5 }",
      "claims { confidence: 010 }",
      "claims { confidence: 05.5 }",
    ]:
      expect ValueError: discard row.claimLine
      check protoc("--encode", row & "\n").code != 0
    for row in [
      "prior { date_first: 2026-11-20 }",  # text with no quotes
      "prior { keys: [+5] }",
      "prior { keys: [1_0] }",
      "prior { tallies: [{band: 2147483648}] }",  # past range of `int32`, at either end
      "prior { tallies: [{band: -2147483649}] }",
    ]:
      expect ValueError: discard row.priorLine
      check protoc("--encode", row & "\n").code != 0
    for band in [-2147483648, 2147483647]:  # each end of range of `int32` reads
      check priorLine("prior { tallies: [{band: " & $band & "}] }").tallies[0].band == band

    # Refuse each value that writer never writes and `protoc` reads otherwise, as octal `010`.
    for (row, field) in [
      ("claims { text: \"a\\101b\" }", "text: \"aAb\""),
      ("claims { text: \"a\\ab\" }", "text: \"a\\007b\""),
      ("claims { text: \"a\\u0041b\" }", "text: \"aAb\""),
      ("claims { tokens: 010 }", "tokens: 8"),
      ("claims { tokens: -010 }", "tokens: -8"),
    ]:
      expect ValueError: discard row.claimLine
      let encoded = protoc("--encode", row & "\n")
      check encoded.code == 0
      check protoc("--decode", encoded.output).output.splitLines.anyIt(it.strip == field)


  test "tree joins rows of each log it holds, by order of path, and reads no other file":
    let
      root = createTempDir("claims_", "_tree")
      claims = transcript().claimsRead
      project = root / PROJECT / FILE_LOG
      curator = root / DIRECTORY_CURATOR / FILE_LOG
    check execCmdEx("git init -q", workingDir = root).exitCode == 0
    check root.claimsTree.len == 0  # no log yet
    createDir(project.parentDir)
    createDir(curator.parentDir)
    writeFile(curator, HEADER_LOG & claims[0].lineClaim & "\n")
    writeFile(project, HEADER_LOG & claims[1 .. ^1].mapIt(it.lineClaim & "\n").join)
    writeFile(root / "curator/other.txtpb", "rows { text: \"none\" }\n")
    check root.claimsTree == claims[1 .. ^1] & claims[0..0]  # `contributor/` sorts first
    let prior = Prior(date_first: "2026-11-20",
      tallies: @[Tally(kind: "reviewer", marker: Marker.Delegate, rows: 2)])
    writeFile(project, HEADER_LOG & prior.linePrior & "\n")
    check root.logsTree == @[Log(prior: some(prior)), Log(claims: claims[0..0])]

    # Join file of each branch into log of its project, so prior there names row of each file.
    #   Folder `claims` holds text of other form too, which no reader of log takes.
    let named = Prior(date_first: "2026-11-20", keys: @[claims[1].key.hashKey],
      tallies: @[Tally(kind: "reviewer", marker: Marker.Delegate, rows: 1)])
    writeFile(project, HEADER_LOG & named.linePrior & "\n")
    root.writeInto(PROJECT / "claims/b.txtpb", HEADER_LOG & claims[1].lineClaim & "\n")
    root.writeInto(PROJECT / "claims/a.txtpb", HEADER_LOG & claims[2].lineClaim)  # no last newline
    root.writeInto(PROJECT / "claims/a.md", "claims { text: \"open }\n")
    check root.logsTree == @[
      Log(claims: @[claims[2], claims[1]], prior: some(named)), Log(claims: claims[0..0])]
    check root.claimsTree == @[claims[2], claims[0]]  # prior names row of `b` already
    writeFile(curator, HEADER_LOG & "claims { text: \"open }\n")
    expect ValueError: discard root.claimsTree
    removeDir(root)


  test "build script of knower declares `protoc` that suite reads log with":
    let (output, code) = execCmdEx(  # own folder, since checkouts share default one of `build`
      "nim r --hints:off --nimcache:nimcache/tools tools/build.nim system",
      workingDir = currentSourcePath().parentDir / "../..",
    )
    check code == 0
    check output.splitLines.anyIt(it.strip == "protobuf-compiler")


  test "key of each row derives from its fields, so text that quotes key names none (#1442)":
    let line = Claim(delegate: idDelegate(), call: "c", text: "key: \"x\"", state: State.Hit,
      position: 1).lineClaim
    check line.keysIn == [UUID_DELEGATE & "/c/1/STATE_HIT"].toHashSet
    check "claims { text: \"none\" }".keysIn.len == 0  # row of no delegate names no key
    check "claims { delegate: \"s1\" }".keysIn.len == 0  # line reader refuses names none
    let resolved = Claim(delegate: idDelegate(), call: "c", state: State.Miss, position: 2,
      marker: Marker.Resolver)
    check resolved.key == UUID_DELEGATE & "/c/2/STATE_MISS/MARKER_RESOLVER"  # beside delegate's


  test "branch names log and project in scope it writes, and checkout outside grammar names none":
    check pathLog(BRANCH) == PROJECT & "/claims/" & BRANCH.rsplit('/', 1)[1] & ".txtpb"
    check pathLog("curator/knoller/rule-names") == "curator/knoller/claims/rule-names.txtpb"
    check pathLog("curator/claims-log") == "curator/overseer/claims/claims-log.txtpb"
    for branch in ["HEAD", "main", "claude/fix-x", "contributor/nowhere/x/y"]:
      check pathLog(branch) == ""
    check projectBranch(BRANCH) == PROJECT
    check projectBranch("curator/overseer/rule-names") == "curator/overseer"
    check projectBranch("curator/claims-log") == "curator"
    check projectBranch("HEAD") == "curator"  # root curator alone keeps checkout detached


  test "rest branch gives rows project of its role, and checkout of no role gives curator":
    # Architect ruled `D4 a` of #1491: rows of resting delegate keep project of its role.
    #   Domain: rest branch of each role; detached checkout, `main`, tool branch, unknown domain.
    const named = [
      ("contributor/bangu/rictadni", PROJECT),
      ("curator/knoller", "curator/knoller"),
      ("curator", "curator"),
      ("HEAD", "curator"),
      ("main", "curator"),
      ("claude/fix-x", "curator"),
      ("contributor/nowhere/x", "curator"),
    ]
    for (branch, project) in named:
      let
        root = rootTemplates()
        waiting = root / "outside" / FILE_WAITING
      checkpoint branch
      check logStop(root, branch, waiting, transcript().parseTurn.subagents) == some(3)
      let rows = readFile(waiting)
      check rows.rowsLog == 3
      check rows.count("project: \"" & project & "\"") == 3
      check not dirExists(root / "contributor")  # rest branch writes nothing in tree
      removeDir(root)


  test "rows reach log of branch once each, and wait outside tree for checkout of none":
    let
      root = createTempDir("claims_", "_root")
      waiting = root / "outside" / FILE_WAITING
      claims = transcript().claimsRead
      path = root / pathLog(BRANCH)
    check appendClaims(root, BRANCH, waiting, claims) == claims.len
    let first = readFile(path)
    check first == HEADER_LOG & claims.mapIt(it.lineClaim & "\n").join
    check appendClaims(root, BRANCH, waiting, claims) == 0  # each key written once
    check readFile(path) == first
    check not fileExists(waiting)
    check appendClaims(root, "HEAD", waiting, claims[0 .. 1]) == 2  # no branch, so rows wait
    check appendClaims(root, "HEAD", waiting, claims) == 1  # two of them wait already
    check readFile(waiting).startsWith(HEADER_LOG)
    check readFile(waiting).keysIn == claims.mapIt(it.key).toHashSet
    let other = createTempDir("claims_", "_other")
    check appendClaims(other, BRANCH, waiting, claims) == 0  # each waits, so log takes none
    check not fileExists(other / pathLog(BRANCH))
    removeDir(root)
    removeDir(other)


  test "log that full disk refuses keeps each row whole, and takes new rows once it has room":
    # Case held (#2138): ten rows added to eight, on disk of 64 KB with two free blocks.
    #   `appendClaims` counted ten, log kept 14 of 18 with last one cut, and reader refused it.
    # Domain: end of log at each place of its last block, so cut takes rows that stood too.
    #   File of branch, and file that waits outside tree.
    let
      root = createTempDir("claims_", "_refused")
      waiting = root / "outside" / FILE_WAITING
    defer: removeDir(root)
    var count_taken = 0  # Cases where cut would reach rows that stood.
    for (branch, path) in [(BRANCH, root / BRANCH.pathLog), ("HEAD", waiting)]:
      for count in 6..20:
        checkpoint branch & " " & $count
        let rows = rowsNumbered("row", count + 1)
        removeFile(path)
        check appendClaims(root, branch, waiting, rows[0 ..< count]) == count
        let
          before = readFile(path)
          limit = limitSilent(before.len + rows[count].lineClaim.len + 1)
        inc count_taken, ord(limit < before.len)
        limit.limited:
          expect IOError: discard appendClaims(root, branch, waiting, rows)
        check readFile(path) == before
        check toSeq(walkDir(path.parentDir)).len == 1  # no part of new text stays beside it
        check appendClaims(root, branch, waiting, rows) == 1
        check readFile(path) == before & rows[count].lineClaim & "\n"
    check count_taken >= 20  # Floor of cases that lose old row, out of 30.


  test "rows that move to file of branch leave other file whole where full disk refuses it":
    # Domain: `claims.txtpb` that `HEAD` holds, whose rows of hand no commit holds (`gatherRows`).
    #   Rest of that file is longer than limit, and file of branch is shorter.
    let
      root = repoBranch(BRANCH)
      path = PROJECT / FILE_LOG
      base = rowsNumbered("main", 30)
      text = HEADER_LOG & base.mapIt(it.lineClaim & "\n").join
      added = rowsNumbered("hand", 2)
      grown = text & added.mapIt(it.lineClaim & "\n").join
    defer: removeDir(root)
    root.writeInto(path, text)
    discard root.git("add -A")
    discard root.git("commit -q -m 'chore(rictadni): log it'")
    writeFile(root / path, grown)
    check text.len.limitSilent >= BLOCK
    text.len.limitSilent.limited: check not commitClaims(root, BRANCH)
    check readFile(root / path) == grown
    check readFile(root / BRANCH.pathLog).rowsLog == added.len  # copy goes first, so none is lost
    check root.subject == "chore(rictadni): log it"
    check commitClaims(root, BRANCH)
    check readFile(root / path) == text
    check readFile(root / BRANCH.pathLog) == HEADER_LOG & added.mapIt(it.lineClaim & "\n").join


  test "claims says which file full disk refuses, and no row that waits is lost":
    # Domain: log that rows move to, then file that they leave once `HEAD` holds each.
    #   Rows of other project stay in that file, so its rest is longer than limit.
    const branch = "curator/knoller/rule-docs"
    let
      root = repoBranch(branch)
      waiting = createTempDir("claims_", "_outside") / FILE_WAITING
      path = branch.pathLog
      own = rowsNumbered("own", 20, project = "curator/knoller")
      other = rowsNumbered("other", 40)
      moved = HEADER_LOG & own.mapIt(it.lineClaim & "\n").join
      stays = HEADER_LOG & other.mapIt(it.lineClaim & "\n").join
    defer:
      removeDir(waiting.parentDir)
      removeDir(root)
    check appendClaims(root, "HEAD", waiting, own & other) == own.len + other.len
    let text = readFile(waiting)
    for (limit, refused, is_held) in [
      (moved.len.limitSilent, root / path, false), (stays.len.limitSilent, waiting, true),
    ]:
      checkpoint refused
      check limit >= BLOCK
      var answer: tuple[code: int, line: string]
      limit.limited: answer = commitWaiting(root, branch, waiting)
      check answer.code == 1
      check "`" & refused & "`" in answer.line
      check readFile(waiting) == text
      check (root.subject == "chore(knoller): log the claims of the reviewer") == is_held
    check readFile(root / path) == moved
    check commitWaiting(root, branch, waiting) == (0, $own.len & " row(s) that waited in `" &
      waiting & "` stand in `" & path & "` at `HEAD`.")
    check readFile(waiting) == stays


  test "path names log where it is file of rolled rows or of one branch, and gives its project":
    # Branch can take name `claims`, so its file takes name of file of rolled rows.
    for (path, folder) in [
      ("curator/overseer/claims.txtpb", "curator/overseer"),
      ("curator/overseer/claims/log-files.txtpb", "curator/overseer"),
      ("curator/overseer/claims/claims.txtpb", "curator/overseer"),
      (PROJECT & "/claims/page.txtpb", PROJECT),
    ]:
      checkpoint path
      check path.isLog
      check path.folderLog == folder
    for branch in [BRANCH, "curator/claims", "curator/knower/claims"]: check branch.pathLog.isLog
    for path in ["curator/overseer/claims/a.md", "curator/overseer/notclaims.txtpb",
        "curator/overseer/scores/a.txtpb", "curator/overseer/claims/deep/a.txtpb"]:
      check not path.isLog


  test "rows of two branches merge as GitHub merges, with no driver, whatever log holds (#1676)":
    # Case as found: log of knoller held 25 rows, and two pull requests each added rows at its end.
    #   GitHub reads no `union`, so second one conflicted once first one merged.
    #   Domain: each pair of three branches of one project, in each order, for each kind of role.
    #     Project of no log, and log of no row, of one, and of more, up to more than 128.
    #     Second branch takes rows that waited outside tree, as `koch claims` moves them.
    let bare = "--attr-source=" & execCmdEx("git hash-object -t tree /dev/null").output.strip
    for prefix in [PROJECT, "curator/knoller", CURATOR]:
      for count in [-1, 0, 1, 9, 39, 127, 200]:
        let
          root = repoBranch(prefix & "/base")  # with identity, which commit of hook takes
          folder = (if prefix == CURATOR: DIRECTORY_CURATOR else: prefix)
          waiting = root / ".git" / FILE_WAITING  # outside tree
          base = rowsNumbered("main", max(0, count), prefix)
        root.writeInto(".gitattributes", "claims.txtpb merge=union\n")
        if count >= 0:
          root.writeInto(folder / FILE_LOG, HEADER_LOG & base.mapIt(it.lineClaim & "\n").join)
        discard root.git("add -A")
        discard root.git("commit -q -m 'chore(curator): base'")
        discard root.git("branch -f main")

        # Commit rows of each branch as hook does, each from same base.
        var branches: seq[string]
        for i, name in ["first", "second", "third"]:
          let
            branch = prefix & "/" & name
            rows = rowsNumbered(name, 3, prefix)
          branches.add branch
          discard root.git("checkout -q -b " & branch & " main")
          if i mod 2 == 0: check appendClaims(root, branch, waiting, rows) == 3
          else:
            check appendClaims(root, "HEAD", waiting, rows) == 3
            check moveClaims(root, branch, waiting) == (3, branch.pathLog)
            removeFile(waiting)
          check commitClaims(root, branch)

        # Merge each pair with merge of git that reads no attribute, then third into result.
        for (a, b, c) in [(0, 1, 2), (1, 0, 2), (0, 2, 1), (2, 0, 1), (1, 2, 0), (2, 1, 0)]:
          checkpoint prefix & " over " & $count & " rows: " & $(a, b, c)
          var at = branches[a]
          for other in [branches[b], branches[c]]:
            let (output, code) = execCmdEx("git -C " & root.quoteShell & " " & bare &
              " merge-tree --write-tree " & at & " " & other)
            check code == 0
            if code != 0: break
            at = root.git("commit-tree -p " & at & " -p " & other & " -m merged " &
              output.strip).strip
          discard root.git("checkout -q --detach " & at)
          let claims = root.claimsTree
          check claims.len == base.len + 9
          check claims.mapIt(it.key).toHashSet.len == base.len + 9
        removeDir(root)


  test "rows of branch go to end of its file, below its header, and no other file moves":
    # Domain: project of no log, and log of rolled rows of one row and of many.
    #   Row that any file of project holds already is written nowhere.
    for count in [0, 1, 128, 300]:
      checkpoint $count
      let
        root = createTempDir("claims_", "_together")
        path = root / pathLog(BRANCH)
        waiting = root / "outside" / FILE_WAITING
        base = rowsNumbered("main", count)
        other = rowsNumbered("other", 2)
        added = rowsNumbered(BRANCH, 7)
        rolled = HEADER_LOG & base.mapIt(it.lineClaim & "\n").join
        beside = HEADER_LOG & other.mapIt(it.lineClaim & "\n").join
      root.writeInto(PROJECT / FILE_LOG, rolled)
      root.writeInto(PROJECT / "claims/other.txtpb", beside)
      check appendClaims(root, BRANCH, waiting, base & other) == 0  # project holds each
      check not fileExists(path)
      check appendClaims(root, BRANCH, waiting, added[0 .. 2]) == 3
      writeFile(path, readFile(path)[0..^2])  # writer closes last row first
      check appendClaims(root, BRANCH, waiting, added[0 .. 4]) == 2  # later turn adds others
      check appendClaims(root, "HEAD", waiting, other & added) == 9  # as detached checkout writes
      check readFile(waiting) == HEADER_LOG & (other & added).mapIt(it.lineClaim & "\n").join
      check moveClaims(root, BRANCH, waiting) == (2, pathLog(BRANCH))  # last two are new to log
      check readFile(path) == HEADER_LOG & added.mapIt(it.lineClaim & "\n").join
      check readFile(root / PROJECT / FILE_LOG) == rolled
      check readFile(root / PROJECT / "claims/other.txtpb") == beside
      check textProject(root, PROJECT).rowsLog == count + 9
      removeDir(root)


  test "stop logs reflection written again once, and later mark of claim that waits once more":
    let
      root = rootTemplates()
      waiting = root / "outside" / FILE_WAITING
      first = transcript()
      again = first & lineSaid(REFLECTION.replace("| 3 | 🚫 | 60% | a claim of no block | none |\n",
        ""), uuidEntry(10))
      later = again & lineSaid("## Reflection\n\n**Subagent:** critic of the report.\n\n" &
        "| # | State | % | Judgement | Result |\n| --- | --- | --- | --- | --- |\n" &
        "| 1 | ✅ | 65% | it fails one claim of the report | the resolver marks it |\n",
        uuidEntry(11))
    check logStop(root, BRANCH, waiting, first.parseTurn.subagents) == some(3)
    check logStop(root, BRANCH, waiting, first.parseTurn.subagents) == some(0)  # read again
    check logStop(root, BRANCH, waiting, again.parseTurn.subagents) == some(0)  # same keys
    check logStop(root, BRANCH, waiting, later.parseTurn.subagents) == some(1)
    let keys = readFile(root / pathLog(BRANCH)).keysIn
    check UUID_DELEGATE & "/toolu_critic/1/STATE_WAITING" in keys
    check UUID_DELEGATE & "/toolu_critic/1/STATE_HIT" in keys
    check keys.len == 4
    removeDir(root)


  test "reply to refusal reads refused turn, and latest row of each claim stands (#1380)":
    # Case as found: `stop` logged rows of reflection it refused, as hit at 58% with no cause.
    #   Reflection written again in reply then logged row beside it, of each state it changed.
    #   Domain: reply that writes reflection again with one state changed, and reply that writes
    #       none.
    let
      refused = transcript()
      again = refused & lineFeedback("Write the cause.") &
        lineSaid(REFLECTION.replace(ROW_RACE, ROW_RACE_MISSED), uuidEntry(10))
      bare = refused & lineFeedback("Write the cause.") & lineSaid("Done.", uuidEntry(10))
      claims = again.claimsRead(is_reply = true)
    check REFLECTION.count(ROW_RACE) == 1  # row written again replaces race alone
    check claims.mapIt(it.text) == refused.claimsRead.mapIt(it.text)  # one claim of each row
    check claims[0].state == State.Miss
    check claims[0].result == "it leads second"
    check claims[0].address == UUID_DELEGATE & "/" & uuidEntry(10) & "/1"
    check bare.claimsRead(is_reply = true).mapIt(it.key) == refused.claimsRead.mapIt(it.key)
    check bare.claimsRead.len == 0  # stop that passes with no reply reads own turn alone


  test "stop that refuses logs no row, and its reply logs latest row of each claim (#1380)":
    let
      root = rootTemplates()
      waiting = root / "outside" / FILE_WAITING
      refused = transcript()
      again = refused & lineFeedback("Write the cause.") &
        lineSaid(REFLECTION.replace(ROW_RACE, ROW_RACE_MISSED), uuidEntry(10))
    check logStop(root, BRANCH, waiting, refused.parseTurn.subagents, "Write the cause.") == some(0)
    check not fileExists(root / pathLog(BRANCH))
    check not fileExists(waiting)
    check logStop(root, BRANCH, waiting, again.parseTurn.subagents, is_reply = true) == some(3)
    let keys = readFile(root / pathLog(BRANCH)).keysIn
    check UUID_DELEGATE & "/toolu_reviewer/1/STATE_MISS" in keys
    check UUID_DELEGATE & "/toolu_reviewer/1/STATE_HIT" notin keys
    check keys.len == 3
    removeDir(root)


  test "reply that gives refused hit its cause, in same state, logs that cause (#1380)":
    # Case as found: `stop` refused hit at 58% with no cause, and logged its row.
    #   Reply wrote same hit with cause, so key matched, and log kept row with no cause.
    let
      root = rootTemplates()
      waiting = root / "outside" / FILE_WAITING
      refused = transcript()
      caused = "## Reflection\n\n**Subagent:** reviewer of the diff, 170,000 tokens and $1.10 " &
        "at list price, 57 calls, 15 min.\n\n" &
        "| # | State | % | Judgement | Result | Cause |\n| --- | --- | --- | --- | --- | --- |\n" &
        ROW_RACE & " the lock raced |\n"
      again = refused & lineFeedback("Write the cause.") & lineSaid(caused, uuidEntry(10))
    check logStop(root, BRANCH, waiting, refused.parseTurn.subagents, "Write the cause.") == some(0)
    check logStop(root, BRANCH, waiting, again.parseTurn.subagents, is_reply = true) == some(3)
    let race = readFile(root / pathLog(BRANCH)).splitLines.filterIt(
      it.startsWith("claims") and
        (it.claimLine.call, it.claimLine.position) == ("toolu_reviewer", 1)
    )
    check race.len == 1
    check race[0].claimLine.cause == "the lock raced"
    check race[0].claimLine.address == UUID_DELEGATE & "/" & uuidEntry(10) & "/1"
    removeDir(root)


  test "stop whose log cannot be written counts none and raises nothing":
    # Domain: folder that cannot be made, and full disk, which refuses message of stop too.
    let root = rootTemplates()
    createDir(root / "contributor/bangu")
    writeFile(root / PROJECT, "")  # project folder is file, so log cannot go under it
    check logStop(root, BRANCH, root / FILE_WAITING, transcript().parseTurn.subagents).isNone
    check not fileExists(root / FILE_WAITING)
    removeFile(root / PROJECT)
    0.limited:
      check logStop(root, BRANCH, root / FILE_WAITING, transcript().parseTurn.subagents).isNone
    check not fileExists(root / BRANCH.pathLog)
    check logStop(root, BRANCH, root / FILE_WAITING, transcript().parseTurn.subagents) == some(3)
    removeDir(root)


  test "stop commits new rows of log alone, by its path, and nothing where a guard holds":
    # Ruling `D1 a` of #1059: hook commits log, so next push carries rows with no turn spent.
    #   Domain:
    #     Branch of contributor, of curator project and of root curator.
    #     Change staged for other path.
    #     Rows of one, two and three kinds.
    #     Log new and tracked.
    #     No new row.
    #     Row lost.
    #     Detached checkout, branch outside grammar, and merge, cherry-pick, revert and rebase.
    var count = 0  # Rows rendered, so each row is new.

    proc row(kind: string): string =
      ## Render new row of claim of transcript under kind.
      inc count
      kind.rowKind(count)

    # Branch of contributor: log new to git, then tracked, with change staged for other path.
    let
      root = repoBranch(BRANCH)
      path = pathLog(BRANCH)
    root.writeInto(path, HEADER_LOG & row("reviewer"))
    root.writeInto("other.txt", "staged\n")
    discard root.git("add other.txt")
    check commitClaims(root, BRANCH)  # log new to git
    check root.subject == "chore(rictadni): log the claims of the reviewer"
    let body = root.git("log -1 --format=%b").strip
    check body == "The `stop` hook or `koch claims` commits the rows of each reflection, by the " &
      "path of the log alone."  # either commits log, so body names both
    check checkCommits(BRANCH, [root.subject]).len == 0  # as commit hook reads subject
    check checkBody(root.subject, body).len == 0
    check checkCommitRecord(root.subject, [path]).len == 0
    check root.git("show --name-only --format= HEAD").strip == path
    check root.git("diff --cached --name-only").strip == "other.txt"  # other path stays staged
    check root.git("status --porcelain -- " & path).len == 0
    check not commitClaims(root, BRANCH)  # no new row
    root.writeInto(path, readFile(root / path) & row("builder") & row("critic") & row("builder"))
    check commitClaims(root, BRANCH)
    check root.subject == "chore(rictadni): log the claims of the builder and the critic"
    root.writeInto(path, readFile(root / path) & row("builder") & row("critic") & row("resolver"))
    check commitClaims(root, BRANCH)
    check root.subject ==
        "chore(rictadni): log the claims of the builder, the critic and the resolver"
    root.writeInto(path, HEADER_LOG & row("surveyor"))  # each earlier row lost
    check not commitClaims(root, BRANCH)
    check root.subject ==
        "chore(rictadni): log the claims of the builder, the critic and the resolver"
    removeDir(root)

    # Branch of curator project, and root branch of curator, whose log record of checker holds.
    for (branch, scope) in [
      ("curator/knoller/rule-docs", "knoller"), ("curator/claims", "overseer"),
    ]:
      let other = repoBranch(branch)
      other.writeInto(pathLog(branch), HEADER_LOG & row("reviewer"))
      checkpoint branch
      check commitClaims(other, branch)
      check other.subject == &"chore({scope}): log the claims of the reviewer"
      removeDir(other)

    # Branch outside grammar and detached checkout name no log.
    let outside = repoBranch("claude/setup")
    outside.writeInto(DIRECTORY_CURATOR / FILE_LOG, HEADER_LOG & row("reviewer"))
    check not commitClaims(outside, "claude/setup")  # branch outside grammar logs no path
    discard outside.git("checkout -q --detach")
    check not commitClaims(outside, "HEAD")  # detached checkout of root curator
    removeDir(outside)

    # Merge, cherry-pick, revert or rebase in progress commits nothing.
    for name in ["MERGE_HEAD", "CHERRY_PICK_HEAD", "REVERT_HEAD", "rebase-merge", "rebase-apply"]:
      let busy = repoBranch(BRANCH)
      busy.writeInto(pathLog(BRANCH), HEADER_LOG & row("reviewer"))
      let at = busy / busy.git("rev-parse --git-path " & name).strip
      if name.startsWith("rebase"): createDir(at) else: writeFile(at, "")
      checkpoint name
      check not commitClaims(busy, BRANCH)
      check busy.subject == "chore(curator): init"
      check busy.git("diff --cached --name-only").strip.len == 0  # guard stages nothing either
      removeDir(busy)


  test "stop commits no log right after test commit, so fix can follow it, and commits after fix":
    # Case held: review of #1059's build, whose `ladder.sh` committed `test(rictadni)`.
    #   Then hook committed row, so commit hook refused `fix(rictadni)` after it.
    #   Domain: `test` of scope of branch and of other scope, then `fix`, `docs` and `chore`.
    let
      root = repoBranch(BRANCH)
      path = pathLog(BRANCH)
    for (n, scope) in [(1, "rictadni"), (2, "overseer")]:
      root.writeInto(&"probe{n}.txt", "probe\n")
      discard root.git(&"add probe{n}.txt")
      discard root.git(&"commit -q -m 'test({scope}): hold the probe'")
      root.writeInto(path, (if n == 1: HEADER_LOG else: readFile(root / path)) &
          rowKind("reviewer", n))
      checkpoint scope
      check not commitClaims(root, BRANCH)
      check root.subject == &"test({scope}): hold the probe"
      root.writeInto(&"probe{n}.txt", "fixed\n")
      discard root.git(&"add probe{n}.txt")
      discard root.git(&"commit -q -m 'fix({scope}): correct the probe'")
      check commitClaims(root, BRANCH)
      check root.subject == "chore(rictadni): log the claims of the reviewer"
    for kind in ["docs", "chore"]:
      root.writeInto(path, readFile(root / path) & rowKind("critic", 10 + kind.len))
      discard root.git(&"commit -q --allow-empty -m '{kind}(rictadni): mark the probe'")
      checkpoint kind
      check commitClaims(root, BRANCH)
    removeDir(root)


  test "stop commits log that index holds and HEAD lacks, as any new log":
    # Case held: E1 of `cases.sh` of review of #1059's build: new log staged.
    #   So `ls-files` read it as tracked, `show HEAD:` failed, and each later stop failed again.
    #   Domain: new log staged, and log of HEAD with new rows staged.
    let
      root = repoBranch(BRANCH)
      path = pathLog(BRANCH)
    root.writeInto(path, HEADER_LOG & rowKind("reviewer", 1))
    discard root.git("add -- " & path)
    check commitClaims(root, BRANCH)
    check root.git("status --porcelain -- " & path).len == 0
    root.writeInto(path, readFile(root / path) & rowKind("critic", 2))
    discard root.git("add -- " & path)
    check commitClaims(root, BRANCH)
    check root.subject == "chore(rictadni): log the claims of the critic"
    removeDir(root)


  test "rows that one branch leaves with no commit reach commit of next branch (#1676)":
    # Case as found by reviewer of #1682: file of `first` waited, as its last commit was `test`.
    #   Switch carried it to `second`, which committed its own file alone.
    #   So rows reached no commit, and `koch claims` held them back with cause that was false.
    #   Domain: file that waits new, staged and with rows of `HEAD`, and `claims.txtpb` of earlier
    #       form; rows that waited outside tree; roll that waits for its commit.
    const (first, second) = (PROJECT & "/first", PROJECT & "/second")
    let
      base = rowsNumbered("main", 2)
      added = rowsNumbered("first", 3)
    for name in ["new", "staged", "held", "earlier", "waiting"]:
      checkpoint name
      let
        root = repoBranch(first)
        waiting = root / ".git" / FILE_WAITING
        path = (if name == "earlier": PROJECT / FILE_LOG else: first.pathLog)
        has_base = name in ["held", "earlier"]
        text = HEADER_LOG & base.mapIt(it.lineClaim & "\n").join
      if has_base:
        root.writeInto(path, text)
        discard root.git("add -A")
      discard root.git("commit -q --allow-empty -m 'test(rictadni): hold it'")
      case name
      of "waiting":
        check appendClaims(root, "HEAD", waiting, added) == 3
        check commitWaiting(root, first, waiting).code == 1  # last commit is `test`
      of "earlier": writeFile(root / path, text & added.mapIt(it.lineClaim & "\n").join)
      else:
        check appendClaims(root, first, waiting, added) == 3
        check not commitClaims(root, first)
      discard root.git("checkout -q -b " & second)
      discard root.git("commit -q --allow-empty -m 'fix(rictadni): hold it'")
      if name == "staged": discard root.git("add -A")
      if name == "waiting":
        check commitWaiting(root, second, waiting).code == 0
        check not fileExists(waiting)
      else: check commitClaims(root, second)
      check root.git("status --porcelain").len == 0
      check root.git("show --format= --name-only HEAD").strip == second.pathLog
      check readFile(root / second.pathLog) == HEADER_LOG & added.mapIt(it.lineClaim & "\n").join
      check fileExists(root / path) == has_base
      if has_base: check readFile(root / path) == text
      check rowsCommitted(root, "HEAD", PROJECT).len == 3 + (if has_base: 2 else: 0)
      removeDir(root)

    # Leave rows that `HEAD` holds in other file, as roll with no row to drop writes them.
    let root = repoBranch(first)
    root.writeInto(PROJECT / "claims/other.txtpb", HEADER_LOG & base[0].lineClaim & "\n")
    discard root.git("add -A")
    discard root.git("commit -q -m 'chore(rictadni): log it'")
    let rolled = HEADER_LOG & base[0].lineClaim & "\n"
    root.writeInto(PROJECT / FILE_LOG, rolled)
    removeFile(root / PROJECT / "claims/other.txtpb")
    check not commitClaims(root, first)
    check readFile(root / PROJECT / FILE_LOG) == rolled
    check not fileExists(root / first.pathLog)
    removeDir(root)


  test "rows of commit read whole where file lacks its last newline":
    # Case as found by reviewer of #1682: two files read as one text, so one row hid in other.
    let
      root = repoBranch(BRANCH)
      rows = rowsNumbered("main", 3)
    check rowsCommitted(root, "HEAD", PROJECT).len == 0  # no log yet
    root.writeInto(PROJECT / FILE_LOG, HEADER_LOG & rows[0].lineClaim)
    root.writeInto(PROJECT / "claims/a.txtpb", rows[1].lineClaim)
    root.writeInto(PROJECT / "claims/b.txtpb", rows[2].lineClaim & "\n")
    root.writeInto(PROJECT / "claims/b.md", rows[2].lineClaim & "\n")  # no file of log
    root.writeInto("contributor/bangu/rickuhi/claims/a.txtpb", rows[2].lineClaim & "\n")
    discard root.git("add -A")
    discard root.git("commit -q -m 'chore(rictadni): log it'")
    for commit in ["HEAD", root.git("rev-parse HEAD^{tree}").strip]:
      check rowsCommitted(root, commit, PROJECT) == rows.mapIt(it.lineClaim)
    expect IOError: discard rowsCommitted(root, "0".repeat(40), PROJECT)
    removeDir(root)


  test "commit of log that git refuses leaves index as it was, and refuses no turn":
    # Case held: E4 of `cases.sh` of review of #1059's build: `commit-msg` refused.
    #   Log stayed staged, so next `docs` commit of hand took it, and `koch.record-commit` refused
    #       that one.
    #   Domain: new log, tracked log with new rows, and log hand staged before stop.
    let
      root = repoBranch(BRANCH)
      path = pathLog(BRANCH)
      hook = root / ".git/hooks/commit-msg"
    root.writeInto(path, HEADER_LOG & rowKind("reviewer", 1))
    check commitClaims(root, BRANCH)
    root.writeInto(".git/hooks/commit-msg", "#!/bin/sh\nexit 1\n")
    setFilePermissions(hook, {fpUserRead, fpUserWrite, fpUserExec})
    for (n, is_staged) in [(2, false), (3, true)]:
      root.writeInto(path, readFile(root / path) & rowKind("critic", n))
      if is_staged: discard root.git("add -- " & path)
      checkpoint $is_staged
      check not commitClaims(root, BRANCH)
      check root.subject == "chore(rictadni): log the claims of the reviewer"
      check root.git("diff --cached --name-only").strip == (if is_staged: path else: "")
    removeDir(root)
    let fresh = repoBranch(BRANCH)
    fresh.writeInto(".git/hooks/commit-msg", "#!/bin/sh\nexit 1\n")
    setFilePermissions(fresh / ".git/hooks/commit-msg", {fpUserRead, fpUserWrite, fpUserExec})
    fresh.writeInto(path, HEADER_LOG & rowKind("reviewer", 4))
    check not commitClaims(fresh, BRANCH)  # new log
    check fresh.git("status --porcelain -- " & path).strip == "?? " & path
    removeDir(fresh)


  test "subject of commit of log names its kinds where they fit, else names subagents":
    # Case held: `wide.sh` of review of #1059's build.
    #   Five kinds in log of `pga_visualiser` gave subject of 109 runes, so commit hook refused it
    #       at each stop.
    #   Domain: kinds that fit and kinds that do not, in project of long name and of short one.
    let kinds = ["builder", "critic", "driver", "investigator", "measurer"]
    for (branch, wanted) in [
      ("contributor/ronri/pga_visualiser/probe", "chore(pga_visualiser): log the claims of the " &
          "builder, the critic and the driver"),
      ("contributor/ronri/pga_visualiser/wide", "chore(pga_visualiser): log the claims of the " &
          "subagents"),
    ]:
      let
        root = repoBranch(branch)
        count = (if branch.endsWith("wide"): kinds.len else: 3)
      var text = HEADER_LOG
      for n in 0 ..< count: text.add rowKind(kinds[n], n)
      root.writeInto(pathLog(branch), text)
      checkpoint branch
      check commitClaims(root, branch)
      check root.subject == wanted
      check root.subject.runeLen <= SUBJECT_MAX
      removeDir(root)


  test "rows wait in folder that variable names, else under home, as where it is empty":
    # Name of variable stands here as text, since it is what person sets.
    const key = "KOCH_CLAIMS_DIR"
    let
      saved = (if existsEnv(key): some(getEnv(key)) else: none(string))
      default = getHomeDir() / ".cache/koch/claims" / FILE_WAITING
    defer:
      if saved.isSome: putEnv(key, saved.get) else: delEnv(key)
    delEnv(key)
    check pathWaiting() == default
    putEnv(key, "")
    check pathWaiting() == default
    putEnv(key, "/elsewhere/rows")
    check pathWaiting() == "/elsewhere/rows" / FILE_WAITING


  test "work branch moves waiting rows of its project once, and leaves rows of each other":
    # Architect ruled `D4 a` of #1491: each work branch takes waiting rows of its own project.
    #   Branch of curator project takes rows of `curator` too, which root curator writes (#1494).
    #   Domain: branch of each role, of other contributor, and checkout outside grammar.
    #     Waiting rows of three projects; row its log holds moves once, and `waiting` stays.
    const
      projects = ["curator", "curator/knoller", PROJECT]
      branches = [
        ("curator/claims-log", @["curator"]),
        ("curator/knoller/rule-docs", @["curator/knoller", "curator"]),
        (BRANCH, @[PROJECT]),
        ("contributor/ronri/pga_benchmark/wave-columns", newSeq[string]()),
      ]
    let waiting_kept = createTempDir("claims_", "_kept") / FILE_WAITING
    for project in projects:
      check appendClaims(waiting_kept.parentDir, "HEAD", waiting_kept, project.claimsProject) == 3
    const outside = ["claude/fix-x", "HEAD", "main", "curator", "curator/knoller", PROJECT]
    for branch in outside:
      checkpoint branch
      check moveClaims(waiting_kept.parentDir, branch, waiting_kept) == (0, "")  # rows stay
    check not dirExists(waiting_kept.parentDir / "contributor")
    removeDir(waiting_kept.parentDir)
    for (branch, taken) in branches:
      let
        root = createTempDir("claims_", "_move")
        waiting = root / "outside" / FILE_WAITING
        path = pathLog(branch)
      for project in projects:
        check appendClaims(root, "HEAD", waiting, project.claimsProject) == 3
      let before = readFile(waiting)
      if taken.len > 0:
        discard appendClaims(root, branch, root / "none.txtpb", taken[0].claimsProject[0 .. 0])
      checkpoint branch
      check moveClaims(root, branch, waiting) == (max(3 * taken.len - 1, 0), path)
      check readFile(waiting) == before  # `commitWaiting` frees rows once `HEAD` holds them
      if taken.len == 0:
        check not fileExists(root / path)
        removeDir(root)
        continue
      var keys: HashSet[string]
      for project in taken:
        for claim in project.claimsProject: keys.incl claim.key
      let text = readFile(root / path)
      check text.startsWith(HEADER_LOG)
      check text.keysIn == keys
      check text.splitLines.filterIt(it.startsWith("claims")).countIt(
        it.claimLine.key == taken[0].claimsProject[0].key) == 1
      for project in projects:
        let rows = (if project in taken: 3 else: 0)
        check text.count("project: \"" & project & "\"") == rows  # row keeps its project
      check moveClaims(root, branch, waiting) == (0, path)  # second move writes nothing
      removeDir(root)


  test "claims outside work branch counts rows of its own project, and refuses where some wait":
    # Case held: #1117, where subcommand gave code 1 for no row.
    #   Rest branch commits nothing, so its rows wait for work branch of their project.
    #   Each checkout counts rows of its project alone (`projectBranch`), which it can move.
    #     So rows of other role, as on machine that delegates share, refuse nothing here.
    func lineNone(project, waiting: string): (int, string) =
      ## Render result where no row of project waits in file `waiting`.
      (0, "No row of project `" & project & "` waits in `" & waiting & "`.")
    func lineRows(project, waiting, branch: string): (int, string) =
      ## Render result where 3 rows of project wait in file `waiting`, for checkout of branch.
      (1, "3 row(s) of project `" & project & "` wait in `" & waiting & "`; run `nim r koch " &
        "claims` on work branch of that project to move them; got `" & branch & "`.")

    let
      root = createTempDir("claims_", "_said")
      waiting = root / "outside" / FILE_WAITING
      claims = transcript().claimsRead & "curator".claimsProject
    # Domain: each checkout outside grammar, and rest branch; by no file, header alone, and rows.
    const outside = [
      ("claude/fix-x", "curator"),
      ("HEAD", "curator"),
      ("curator", "curator"),
      ("curator/knoller", "curator/knoller"),
      (PROJECT, PROJECT),
    ]
    for (branch, project) in outside:
      check commitWaiting(root, branch, waiting) == lineNone(project, waiting)
    createDir(waiting.parentDir)
    writeFile(waiting, HEADER_LOG)
    for (branch, project) in outside:
      check commitWaiting(root, branch, waiting) == lineNone(project, waiting)
    check appendClaims(root, "HEAD", waiting, claims) == claims.len
    for (branch, project) in outside:
      checkpoint branch
      if project == "curator/knoller":
        check commitWaiting(root, branch, waiting) == lineNone(project, waiting)  # others wait
      else:
        check commitWaiting(root, branch, waiting) == lineRows(project, waiting, branch)
    check readFile(waiting).rowsLog == claims.len  # rows stay for work branch of their project
    removeDir(root)


  test "claims moves rows of its project into log of pull request, and commits log alone":
    # Case held: delegate commits its rows into its current pull request, as #1491 asks.
    #   Rows of each other project stay waiting for branch of theirs (`D4 a` of #1491).
    #   Domain: branch of each role; rows, none, and rows log lacked alone.
    const branches = [
      ("curator/claims-log", "overseer", "curator"),
      ("curator/knoller/rule-docs", "knoller", "curator/knoller"),
      (BRANCH, "rictadni", PROJECT),
    ]
    let other = "contributor/ronri/pga_benchmark".claimsProject
    for (branch, scope, project) in branches:
      let
        root = repoBranch(branch)
        waiting = createTempDir("claims_", "_outside") / FILE_WAITING
        path = pathLog(branch)
        claims = project.claimsProject
        stand = (0, $claims.len & " row(s) that waited in `" & waiting & "` stand in `" & path &
          "` at `HEAD`.")
        line_none = (0, "No row of this branch waits in `" & waiting & "`.")
      checkpoint branch
      check commitWaiting(root, branch, waiting) == line_none
      check appendClaims(root, "HEAD", waiting, claims & other) == claims.len + other.len
      check commitWaiting(root, branch, waiting) == stand
      check readFile(waiting).keysIn == other.mapIt(it.key).toHashSet  # other rows stay
      check readFile(waiting).startsWith(HEADER_LOG)  # file stays log that takes rows
      check readFile(waiting).endsWith("\n")
      let extra = "contributor/sincopa/dance_ontology".claimsProject
      check appendClaims(waiting.parentDir, "HEAD", waiting, extra) == extra.len
      check readFile(waiting).rowsLog == other.len + extra.len
      check readFile(root / path).count("project: \"" & project & "\"") == claims.len
      check root.subject == &"chore({scope}): log the claims of the reviewer and the critic"
      check root.git("log -1 --format=%b").strip ==
        "The `stop` hook or `koch claims` commits the rows of each reflection, by the path of " &
          "the log alone."
      check root.git("show --name-only --format= HEAD").strip == path
      check root.git("status --porcelain").strip.len == 0
      check commitWaiting(root, branch, waiting) == line_none

      # Rows log holds that `HEAD` lacks commit with no row of branch waiting, and line says so.
      root.writeInto(path, readFile(root / path) & rowKind("builder", 1))
      check commitWaiting(root, branch, waiting) == (0, "No row of this branch waits in `" &
        waiting & "`; rows of `" & path & "` that `HEAD` lacked are committed.")
      check root.git("status --porcelain").strip.len == 0

      # File goes once no row of any project waits in it.
      removeFile(waiting)
      discard appendClaims(waiting.parentDir, "HEAD", waiting, claims)  # `HEAD` holds each
      check commitWaiting(root, branch, waiting) == stand
      check not fileExists(waiting)
      removeDir(waiting.parentDir)
      removeDir(root)


  test "claims keeps waiting rows while their commit waits, and line names each cause (#1491)":
    # Rows leave file outside tree only once `HEAD` holds each, so no removed worktree loses them.
    #   Domain: `test` as last commit, then its `fix`; merge in progress.
    const
      branch = "curator/knoller/rule-docs"
      held = "; run `nim r koch claims` again once none holds: merge in progress, `test` as " &
        "last commit, row lost from log, or error of git or of disk."
    let claims = "curator".claimsProject  # rows of root curator, which branch of curator takes

    # Commit right after `test` waits for its `fix`, and rows stay in file outside tree.
    let
      root = repoBranch(branch)
      waiting = createTempDir("claims_", "_outside") / FILE_WAITING
      path = pathLog(branch)
    root.writeInto("a.txt", "a\n")
    discard root.git("add a.txt")
    discard root.git("commit -q -m 'test(knoller): hold a'")
    check appendClaims(root, "HEAD", waiting, claims) == claims.len
    check commitWaiting(root, branch, waiting) ==
      (1, $claims.len & " row(s) moved to `" & path & "` wait for its commit" & held)
    check root.subject == "test(knoller): hold a"
    check root.git("status --porcelain --untracked-files=all").strip == "?? " & path
    check fileExists(waiting)
    root.writeInto("a.txt", "b\n")
    discard root.git("commit -q -a -m 'fix(knoller): correct a'")
    check commitWaiting(root, branch, waiting) == (0, $claims.len & " row(s) that waited in `" &
      waiting & "` stand in `" & path & "` at `HEAD`.")
    check not fileExists(waiting)
    removeDir(waiting.parentDir)
    removeDir(root)

    # Merge in progress holds commit back too.
    let
      busy = repoBranch(branch)
      waiting_busy = createTempDir("claims_", "_outside") / FILE_WAITING
    writeFile(busy / busy.git("rev-parse --git-path MERGE_HEAD").strip, "")
    check appendClaims(busy, "HEAD", waiting_busy, claims) == claims.len
    check commitWaiting(busy, branch, waiting_busy) ==
      (1, $claims.len & " row(s) moved to `" & path & "` wait for its commit" & held)
    check busy.subject == "chore(curator): init"
    check fileExists(waiting_busy)
    removeDir(waiting_busy.parentDir)
    removeDir(busy)


  test "push of work branch waits while rows of its project wait outside tree (#1491)":
    # Push hook asks for `koch claims`, so rows ride in next push of current pull request.
    #   Domain: no file; branch of each role, of other contributor, and checkout outside grammar.
    #     Rows of three projects, so count of each branch reads which it takes.
    let
      waiting = "x/.cache/koch/claims/waiting.txtpb"
      text = HEADER_LOG & ["curator", "curator/knoller", PROJECT].mapIt(it.rowsProject).join
    check checkWaiting("", waiting, "curator/claims-log").len == 0
    const others = [
      "HEAD", "curator", "claude/fix-x", "curator/knoller", PROJECT,
      "contributor/ronri/pga_benchmark/wave-columns",
    ]
    for other in others:
      checkpoint other
      check checkWaiting(text, waiting, other).len == 0  # no row of branch, or none can move
    const counts = [("curator/claims-log", 3), ("curator/knoller/rule-docs", 6), (BRANCH, 3)]
    for (branch, rows) in counts:
      let found = checkWaiting(text, waiting, branch)
      checkpoint branch
      check found.len == 1
      check found[0].rule == "koch.claims-waiting"
      check found[0].message == &"{rows} row(s) of log of claims wait in `" & waiting & "`; " &
        "run `nim r koch claims` on this branch, which moves and commits them, then push; got `" &
        branch & "`."


  test "push hook reads each branch that git pushes, and skips delete and tag (#1491)":
    # Branch of push is ref git gives on each line, never branch of checkout that pushes.
    #   Domain: branch of curator, of contributor, tag, delete, branch of zeros, and short line.
    const
      object_new = "1111111111111111111111111111111111111111"
      object_none = "0000000000000000000000000000000000000000"
    let
      waiting = "x/.cache/koch/claims/waiting.txtpb"
      input = [
        &"refs/heads/curator/claims-log {object_new} refs/heads/curator/claims-log {object_none}",
        &"refs/heads/{BRANCH} {object_new} refs/heads/{BRANCH} {object_none}",
        &"refs/tags/v1 {object_new} refs/tags/v1 {object_none}",
        &"(delete) {object_none} refs/heads/curator/old {object_new}",
        &"refs/heads/curator/gone {object_none} refs/heads/curator/gone {object_new}",
        "refs/heads/curator/short",
      ].join("\n")
      text = HEADER_LOG & "curator".rowsProject
      found = checkWaitingPush(text, waiting, input)
    check found.len == 1  # rows of root curator, so contributor waits for none
    check found[0].message.endsWith("got `curator/claims-log`.")
    check checkWaitingPush("", waiting, input).len == 0  # no row waits


  test "effort of each template reads by its kind, and template naming none adds none":
    let root = createTempDir("claims_", "_templates")
    createDir(root / DIRECTORY_AGENTS)
    writeFile(root / DIRECTORY_AGENTS / "critic.md", "---\nname: critic\neffort: xhigh\n---\n")
    writeFile(root / DIRECTORY_AGENTS / "driver.md", "---\nname: driver\n---\n")
    check readEfforts(root) == {"critic": "xhigh"}.toTable
    check readKinds(root) == @["critic", "driver"]
    removeDir(root)


  test "judgement takes figure of map of its form, fitted on earlier rows alone (D3 a of #1515)":
    # Domain: form with map, form of no map, number, pick, and earlier rows with and without form.
    #   Earlier rows of `none` held 2 of each 3 at 80%, so map gives judgement of `none` less.
    var earlier: seq[Claim]
    for n in 1..45:
      earlier.add Claim(date: "2026-12-1" & $(n mod 9), delegate: idDelegate(),
        kind: "reviewer", call: "toolu_" & $n, position: 1, text: "The report finds no fault.",
        confidence: 0.8, state: (if n mod 3 == 0: State.Miss else: State.Hit),
        marker: Marker.Delegate, form: FormClaim.None)
    var claims = @[
      Claim(kind: "reviewer", text: "a", confidence: 0.8, form: FormClaim.None),
      Claim(kind: "reviewer", text: "b", confidence: 0.8, form: FormClaim.Some),
      Claim(kind: "reviewer", text: "c", confidence: 0.9,
        number: some(Number(low: 1, median: 2, high: 3))),
      Claim(kind: KIND_PICK, text: "d", confidence: 0.6),
      Claim(kind: "reviewer", text: "The report finds no fault.", confidence: 0.8),
    ]
    claims.mapClaims(earlier)
    check claims[0].confidence_mapped ==
      earlier.judgementsScored.windowForms.fitMap.mapped(FormClaim.None, 0.8)
    check claims[0].confidence_mapped.get < 0.8
    check claims[1..3].allIt(it.confidence_mapped.isNone)  # no map, number, and pick
    check claims[4].confidence_mapped == claims[0].confidence_mapped  # row maps by its words
    check claims[4].form == FormClaim.Unspecified  # field keeps form of column alone

    # Earlier row written before column of form takes form from its words, so map is same.
    var words = earlier
    for claim in words.mitems: claim.form = FormClaim.Unspecified
    var again = claims[0 .. 0]
    again[0].confidence_mapped = none(float)
    again.mapClaims(words)
    check again[0].confidence_mapped == claims[0].confidence_mapped

    # First mark of claim counts once; mark of resolver, number and pick count none.
    var marked = earlier[0 .. 0]
    marked.add earlier[0]
    marked[1].state = State.Miss
    marked.add Claim(delegate: idDelegate(), call: "toolu_r", position: 1, confidence: 0.8,
      state: State.Hit, marker: Marker.Resolver, form: FormClaim.None)
    marked.add claims[2 .. 3]
    check marked.judgementsScored.len == 1
    check marked.judgementsScored[0].is_hit


  test "window of forms keeps later position of one call past position 9, as integer":
    # Case as found by review of 2026-12-24: `judgementsScored` joined position as text.
    #   So `10` sorted before `9`, and window of one kept claim 9.
    # Domain: positions 1 to 12 of one call, in each rotation of rows, at each limit.
    #   Figure of each claim is 50% and its position, so kept figures name kept positions.
    const positions = 12
    for turned in 0..<positions:
      let claims = toSeq(0..<positions).mapIt((it + turned) mod positions + 1).mapIt(Claim(
        date: "2026-12-24", delegate: idDelegate(), kind: "reviewer", call: "toolu_a",
        position: it, confidence: 0.5 + it / 100, state: State.Hit, form: FormClaim.None))
      for limit in 1..positions:
        let kept = claims.judgementsScored.windowForms(limit)
          .mapIt(int(round((it.confidence - 0.5) * 100)))
        check kept.sorted == toSeq(positions - limit + 1 .. positions)


  test "map reads last 150 judgements of each form alone (D4 a of #1515)":
    # Domain: 200 older misses, then 150 newer hits, of one form at 80%.
    #   Window reads hits alone, so map gives more than 80%; all 350 rows would give less.
    var earlier: seq[Claim]
    for n in 1..350:
      earlier.add Claim(date: (if n <= 200: "2026-12-01" else: "2026-12-10"),
        delegate: idDelegate(), kind: "reviewer", call: "toolu_" & $n, position: 1,
        text: "The report finds no fault.", confidence: 0.8,
        state: (if n <= 200: State.Miss else: State.Hit), marker: Marker.Delegate,
        form: FormClaim.None)
    var claims = @[Claim(kind: "reviewer", text: "a", confidence: 0.8, form: FormClaim.None)]
    claims.mapClaims(earlier)
    check claims[0].confidence_mapped.get > 0.8


  test "stop writes figure of map beside confidence, read from log of tree (D3 a of #1515)":
    let
      root = repoBranch(BRANCH)
      waiting = root / "outside" / FILE_WAITING
    var earlier = HEADER_LOG
    for n in 1..45:
      earlier.add Claim(date: "2026-12-10", delegate: idDelegate(), kind: "reviewer",
        call: "toolu_earlier" & $n, position: 1, text: "The diff weakens no test.",
        confidence: 0.85, state: (if n mod 4 == 0: State.Miss else: State.Hit),
        marker: Marker.Delegate, form: FormClaim.None).lineClaim & "\n"
    root.writeInto(pathLog(BRANCH), earlier)
    root.writeInto(DIRECTORY_AGENTS / "reviewer.md", "---\nname: reviewer\n---\n")
    let turn = transcriptOne(PREDICTION_TABLE, "reviewer", REFLECTION_TABLE).parseTurn
    check logStop(root, BRANCH, waiting, turn.subagents) == some(5)
    let rows = readFile(root / pathLog(BRANCH)).splitLines.filterIt(it.startsWith(OPENING_ROW))
      .mapIt(it.claimLine)
    check rows.len == 45 + 5
    check rows[45].form == FormClaim.None
    check rows[45].confidence_mapped.isSome  # judgement of `none`, which 45 rows map
    check rows[46 .. ^1].allIt(it.confidence_mapped.isNone)  # numbers take none
    check readFile(root / pathLog(BRANCH)).contains(" confidence_mapped: ")
    removeDir(root)
