## Count what subagent used, from its transcript: its tokens, cost at list price, calls and time.
##   `stop` holds figures of reflection to it (`checkUsages` of `blocks.nim`), and prompt hook
##       gives it to delegate, as `D1 a` of #2203 rules.
##     So nobody types price from memory.
##
##   Transcript of subagent is JSON lines, in file of its own beside that of its delegate
##       (`pathUsage`).
##     Harness writes each item of message as entry of its own, each with usage of whole request.
##       So request counts once, by `requestId`, and its last entry that gives tokens stands.
##         Entry with no such id takes id of its message.
##     Request can hold iterations that other model ran, as advisor, which totals of its usage leave
##         out.
##       So each iteration counts at price of its own model.
##
##   Price stands in code, so curator of this project moves it where page of prices moves.
##     Table holds only what page prices flat: dollars for million tokens of input, of cache read
##         and of output.
##     Writes of cache derive from input, by multipliers of that page.
##
##     |----------------------|--------------------------------------------|
##     | Column of page       | Here                                       |
##     |----------------------|--------------------------------------------|
##     | Base input tokens    | `Price.input`                              |
##     | 5m cache writes      | `Price.input` by `MULTIPLIER_WRITE_SHORT`  |
##     | 1h cache writes      | `Price.input` by `MULTIPLIER_WRITE_LONG`   |
##     | Cache hits           | `Price.read`                               |
##     | Output tokens        | `Price.output`                             |
##     |----------------------|--------------------------------------------|
##
##   Usage that page prices by other rule takes no cost, so nothing holds figures of its call.
##     Such are fast mode, batch, and inference held to US.
##     So is model that table lacks, as Haiku 5.5, whose price turns on length of prompt.
##   Cost: fee of web search on side of server stays out, since it is no price of token.
##   Cost: subagent that message of its delegate continues counts wait between its two runs as time.
##   Cost: table holds price of one day, so call from before change of price reads at new one.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[json, options, os, sequtils, strutils, tables, times]
import ../../../overseer/src/transcripts


type  #  Define what subagent used, and price of one model.
  KindToken* {.pure.} = enum  ## Define kind of token that page of prices gives price of its own.
    Input  ## Mark input that no cache holds.
    WriteShort  ## Mark input written to cache of 5 minutes.
    WriteLong  ## Mark input written to cache of 1 hour.
    Read  ## Mark input read from cache.
    Output  ## Mark output, thinking among it.

  Tokens* = array[KindToken, int]  ## Define count of tokens of each kind.

  Price = object  ## Define price of one model, in dollars for million tokens.
    input: float  ## Hold price of input that no cache holds.
    read: float  ## Hold price of input read from cache.
    output: float  ## Hold price of output.

  Usage* = object  ## Define what subagent used, as its transcript gives it.
    kind*: string  ## Name kind of subagent, as `reviewer`; empty where no entry names one.
    tokens*: Tokens  ## Count tokens of each kind, over each request.
    cost*: Option[float]
      ## Hold dollars at list price; none where table lacks price of one request (`lacking`).
    lacking*: string  ## Name first thing that table prices not, as model; empty where none.
    calls*: int  ## Count calls of tools.
    minutes*: Option[float]
      ## Hold time from prompt to last entry; none where no entry gives time.

const  #  Hold prices, and names that transcript spells.
  ADDRESS_PRICES* = "https://platform.claude.com/docs/en/about-claude/pricing"
    ## Link page that each price comes from, section Model pricing, as read on 2027-01-01.
  LUT_PRICE_BY_MODEL = {
    "claude-fable-5-2": Price(input: 8.0, read: 0.20, output: 40.0),
    "claude-fable-5-1": Price(input: 10.0, read: 0.25, output: 50.0),
    "claude-fable-5": Price(input: 10.0, read: 1.0, output: 50.0),
    "claude-opus-5-6": Price(input: 4.0, read: 0.20, output: 20.0),
    "claude-opus-5-5": Price(input: 4.0, read: 0.20, output: 20.0),
    "claude-opus-5": Price(input: 5.0, read: 0.50, output: 25.0),
    "claude-opus-4-8": Price(input: 5.0, read: 0.50, output: 25.0),
    "claude-sonnet-5-6": Price(input: 2.0, read: 0.10, output: 10.0),
    "claude-sonnet-5-5": Price(input: 2.0, read: 0.10, output: 10.0),
    "claude-sonnet-5": Price(input: 2.0, read: 0.20, output: 10.0),
  }.toTable
    ## Hold price of Opus 4.8 and each later model whose price is flat, by name API gives it.
    ##   Choice: earlier model stays out, as each template names `opus`, and newest one runs then.
    ##     Mythos stays out too, as access to it is limited.
    ##   Model left out takes no check.
  MULTIPLIER_WRITE_SHORT = 1.25  ## Scale price of input to that of write to cache of 5 minutes.
  MULTIPLIER_WRITE_LONG = 2.0  ## Scale price of input to that of write to cache of 1 hour.
  TOKENS_PRICED = 1e6  ## Count tokens that price of page is for.
  STANDARD = ["", "standard"]  ## List speeds and tiers at list price; empty where usage names none.
  GEOGRAPHY_DEARER = "us"  ## Name geography of inference that page prices by multiplier of its own.
  DIRECTORY_SUBAGENTS = "subagents"  ## Name folder of transcripts of subagents of one delegate.
  OPENING_MESSAGE = "<agent-message from=\""
    ## Open message of agent in prompt, before its id.
      ##   Harness says in each report that it indents each line of it (16 of 16 on 2027-01-01).
    ##     So this opens line only where harness wrote it.
  CHARACTERS_AGENT = Letters + Digits + {'-', '_'}
    ## List characters of id of agent, so no id names file outside its folder.
  FORMAT_STAMP = "uuuu-MM-dd'T'HH:mm:ss'.'fff'Z'"  ## Read time of entry.


func count*(tokens: Tokens): int =
  ## Count tokens of every kind, as reflection gives them.
  for kind in KindToken: result += tokens[kind]


func toDollars(tokens: Tokens; price: Price): float =
  ## Convert tokens of one model to dollars at its list price.
  for kind in KindToken:
    let each =
      case kind
      of KindToken.Input: price.input
      of KindToken.WriteShort: price.input * MULTIPLIER_WRITE_SHORT
      of KindToken.WriteLong: price.input * MULTIPLIER_WRITE_LONG
      of KindToken.Read: price.read
      of KindToken.Output: price.output
    result += float(tokens[kind]) * each / TOKENS_PRICED


func toTokens(usage: JsonNode): Tokens =
  ## Read tokens of usage, of request or of one iteration.
  ##   Usage that parts no write by its time wrote to cache of 5 minutes, which is default of API.
  let
    written = usage{"cache_creation_input_tokens"}.getInt
    long = usage{"cache_creation", "ephemeral_1h_input_tokens"}.getInt
  [usage{"input_tokens"}.getInt, written - long, long, usage{"cache_read_input_tokens"}.getInt,
    usage{"output_tokens"}.getInt]


func spent(message: JsonNode): seq[tuple[model: string, tokens: Tokens]] =
  ## Read tokens of each iteration of request with its model, and of whole request that lists none.
  ##   Entry that harness wrote itself used nothing, so it gives none.
  let
    usage = message{"usage"}
    iterations = usage{"iterations"}.getElems
  for iteration in (if iterations.len > 0: iterations else: @[usage]):
    let tokens = iteration.toTokens
    if tokens.count > 0: result.add (iteration{"model"}.getStr(message{"model"}.getStr), tokens)


func lackingPrice(model: string; usage: JsonNode): string =
  ## Name what keeps request on model from price of table; empty where table prices it.
  let (speed, tier) = (usage{"speed"}.getStr, usage{"service_tier"}.getStr)
  if model notin LUT_PRICE_BY_MODEL: model
  elif speed notin STANDARD: model & " at speed " & speed
  elif tier notin STANDARD: model & " at tier " & tier
  elif usage{"inference_geo"}.getStr == GEOGRAPHY_DEARER: model & " in US alone"
  else: ""


proc minutesBetween(opens, closes: string): Option[float] =
  ## Measure minutes between times of two entries; none where either reads as no time.
  try:
    let span = closes.parse(FORMAT_STAMP, utc()) - opens.parse(FORMAT_STAMP, utc())
    some(float(span.inMilliseconds) / 60_000)
  except TimeParseError: none(float)


proc usageTranscript*(text: string): Usage =
  ## Count what subagent used, over each request of its transcript.
  ##   Time runs from first entry of `user`, which is its prompt.
  ##     Entry of harness can stand before it, 16 min earlier in one transcript of 2026-12-31.
  # Gather last entry of each request, each call, and times at both ends.
  var
    requests: OrderedTable[string, JsonNode]
    ids_call: seq[string]
    opens, closes: string  # ISO 8601 in UTC, so order of text is order of time.
  for i, entry in text.toEntries:
    let (kind, stamp) = (entry{"type"}.getStr, entry{"timestamp"}.getStr)
    if opens.len == 0 and kind == "user": opens = stamp
    if opens.len > 0 and stamp > closes: closes = stamp
    if kind != "assistant": continue
    if result.kind.len == 0: result.kind = entry{"attributionAgent"}.getStr
    let
      message = entry{"message"}
      ids = [entry{"requestId"}.getStr, message{"id"}.getStr, $i].filterIt(it.len > 0)
    if message.spent.len > 0: requests[ids[0]] = message
    for item in entry{"message", "content"}.getElems:
      if item{"type"}.getStr == "tool_use": ids_call.add item{"id"}.getStr

  # Price each iteration of each request at its own model.
  var cost = 0.0
  for message in requests.values:
    for (model, tokens) in message.spent:
      for kind in KindToken: result.tokens[kind] += tokens[kind]
      let lacking = model.lackingPrice(message{"usage"})
      if lacking.len == 0: cost += tokens.toDollars(LUT_PRICE_BY_MODEL[model])
      elif result.lacking.len == 0: result.lacking = lacking
  if result.lacking.len == 0: result.cost = some(cost)
  result.calls = ids_call.deduplicate.len
  result.minutes = opens.minutesBetween(closes)


func toPhrase*(usage: Usage): string =
  ## Write figures as line `**Subagent:**` of reflection gives them.
  ##   E.g. `1,461,828 tokens and $1.30 at list price, 18 calls, 6.8 min`.
  let tokens = ($usage.tokens.count).insertSep(',') & " tokens"
  result =
    if usage.cost.isSome: tokens & " and $" & usage.cost.get.formatFloat(ffDecimal, 2) &
      " at list price"
    else: tokens & " at no known price"
  result.add ", " & $usage.calls & " calls"
  if usage.minutes.isSome:
    result.add ", " & usage.minutes.get.formatFloat(ffDecimal, 1) & " min"


func pathUsage(transcript, agent: string): string =
  ## Name transcript of agent that delegate of transcript started; empty where id is none.
  if agent.len == 0 or not agent.allCharsInSet(CHARACTERS_AGENT): return ""
  transcript.changeFileExt("") / DIRECTORY_SUBAGENTS / "agent-" & agent & ".jsonl"


proc readUsages*(transcript: string; agents: openArray[string]): Table[string, Usage] =
  ## Count what each agent used, by its id, from its file beside transcript of delegate.
  ##   Agent with no file, or whose file holds no request, is left out.
  ##     So nothing holds its figures.
  for agent in agents:
    let path = transcript.pathUsage(agent)
    if path.len == 0 or agent in result: continue
    let text =
      try: readFile(path)
      except IOError: continue
    let usage = text.usageTranscript
    if usage.tokens.count > 0: result[agent] = usage


func agentsReporting(prompt: string): seq[string] =
  ## Read id of each agent whose message prompt holds, by line that harness opens it with.
  for line in prompt.splitLines:
    if not line.startsWith(OPENING_MESSAGE): continue
    result.add line[OPENING_MESSAGE.len..^1].split('"')[0]


proc noticeUsage*(transcript, prompt: string; kinds: openArray[string]): string =
  ## Give figures of each subagent of kinds whose report prompt holds, one to line; empty for none.
  ##   Prompt hook adds it, so delegate reads figures as report arrives.
  ##   Agent of other type is tool use, whose figures no reflection gives.
  let
    agents = prompt.agentsReporting
    usages = transcript.readUsages(agents)
  var lines: seq[string]
  for agent in agents:
    if agent notin usages or usages[agent].kind notin kinds: continue
    let
      usage = usages[agent]
      step =
        if usage.cost.isSome: "Give these figures in its reflection."
        else: "Table of prices lacks `" & usage.lacking & "`, so take its price from " &
          ADDRESS_PRICES & ", and ask `curator/knower` to add it."
    lines.add "`" & usage.kind & "` `" & agent & "` used " & usage.toPhrase &
      ", by its transcript. " & step
  lines.deduplicate.join("\n")
