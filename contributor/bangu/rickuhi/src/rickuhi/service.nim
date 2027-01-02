## Ask large language model (LLM) of service one question, through its Messages API.
##
##   |-----------|--------------------------------------------|
##   | Code      | Meaning                                    |
##   |-----------|--------------------------------------------|
##   | `ask`     | send one question, and wait for its reply  |
##   | `Key`     | secret that service checks                 |
##   | `Reply`   | answer, beside tokens that service bills   |
##   | `toReply` | read what service sent back                |
##   |-----------|--------------------------------------------|
##
##   Module holds everything that knows service, so model of other kind replaces this file alone.
##   Caller gives name of each model and key, and nothing here holds or defaults either.
##     Name changes with each release of service, so it belongs to setting and not to code.
##     Key reaches `curl` on its input, so no list of processes shows it.
##       `curl` skips options that user keeps in file, since `verbose` there would show key.
##     Cost: caller finds key, as in variable of environment.
##     Cost: option that machine needs, as proxy, comes from its environment and not from that file.
##   Request goes through `curl`, since Nim reaches HTTPS only through library of machine.
##     Cost: `curl` stands on machine, as `curator/overseer` needs it too.
##   Reply that is no whole answer raises `IOError` with cause that service gives.
##     That covers refused key, limit of rate, refusal of model and answer cut short.
##     Cost: nothing asks again, so caller decides that.
##   Service refuses harmless questions on lojban, which its classifier can take for cipher.
##     Its guide asks caller to name other models then, which answer within same request.
##       `https://platform.claude.com/docs/en/build-with-claude/refusals-and-fallback`.
##     Cost: it is beta of service, and other model can answer worse than first one.

{.experimental: "strictFuncs".}

import std/[json, osproc, sequtils, strutils]


type  #  Define what caller gives beside question, and what service gives back.
  Key* = distinct string  ## Define secret that service checks; has no `$`, so no message shows it.

  Reply* = object  ## Define answer of model, beside what it cost.
    text*: string  ## Hold answer, without thoughts of model.
    model*: string  ## Name model that answered, which is first one where it refused nothing.
    count_tokens_read*: int  ## Count tokens of question, which service bills at lower price.
    count_tokens_written*: int  ## Count tokens of answer and of thoughts before it.


const  #  Fix shape of request.
  ADDRESS* = "https://api.anthropic.com/v1/messages"  ## Name where service takes questions.
  VERSION_SERVICE = "2026-10-21"  ## Name version of API that request and reply follow.
  BETA_FALLBACK = "server-side-fallback-2026-07-01"  ## Name beta that lets other model take over.
  EFFORTS* = ["low", "medium", "high", "xhigh"]
    ## List levels whose answers come back whole; service names `max` too, which gives fewer.
    ##   At `max`, 12 of 70 questions spent `TOKENS_MOST` on thoughts and got no answer, and no
    ##       more picks were right.
    ##   To take it, raise that bound and read reply as stream, since wait then passes 10 minutes.
  EFFORT* {.define: "rickuhi.effort".} = "medium"
    ## Bound how long model thinks; `low` saves 4% of price and no time, and `high` gains nothing.
    ##   On 765 sentences, each asked twice, `low` gave 0.9 points fewer right words.
    ##     Chance can explain those (p = 0.14), so gain of `low` decides.
    ##   Stated in each request, since default differs by model.
  TOKENS_MOST = 16_000
    ## Bound thoughts and answer together; longest of 965 answers up to `xhigh` took 11,593.
  SECONDS_MOST = TOKENS_MOST * 3600 div 128_000
    ## Bound wait for reply, by time in which service writes as many tokens as reply can hold.
    ##   Library of service counts hour for 128,000 tokens, i.e. 36 for each second.
    ##     Slowest of 148 answers of 1,000 tokens or more wrote 60.
    ##   Cost: service that hangs holds caller for 450 s.
  SECONDS_CONNECT_MOST = 10
    ## Bound wait for connection, so machine without network says so soon.
    ##   Library of service waits 5 s, and `curl` counts name, proxy and handshake too.

static:
  doAssert EFFORT in EFFORTS,
    "Effort should be one that gives whole answers, of " & EFFORTS.join(", ") & "; got `" & EFFORT &
      "`."


func quoted(value: string): string =
  ## Quote value of one line for file of options that `curl` reads.
  "\"" & value.multiReplace(("\\", "\\\\"), ("\"", "\\\"")) & "\""


proc toOptions(
  question, schema, model: string, key: Key, models_next: openArray[string], address: string
): string =
  ## Write request as options that `curl` reads from its input.
  let body = %*{
    "model": model,
    "max_tokens": TOKENS_MOST,
    "output_config": {
      "effort": EFFORT, "format": {"type": "json_schema", "schema": schema.parseJson},
    },
    "messages": [{"role": "user", "content": question}],
  }
  var headers = @[
    "content-type: application/json", "anthropic-version: " & VERSION_SERVICE,
    "authorization: Bearer " & string(key),
  ]
  if models_next.len > 0:
    body["fallbacks"] = %models_next.mapIt(%*{"model": it})
    headers.add "anthropic-beta: " & BETA_FALLBACK
  result = "url = " & address.quoted & "\ndata-raw = " & quoted($body) & "\n"
  for header in headers: result.add "header = " & header.quoted & "\n"


proc toReply*(body: string): Reply =
  ## Read reply of service.
  ##   Raise `IOError` where body is no whole answer.
  let reply =
    try: body.parseJson
    except ValueError: newJNull()
  for part in reply{"content"}.getElems:
    if part{"type"}.getStr == "text": result.text.add part{"text"}.getStr
  let is_ended = reply{"type"}.getStr == "message" and reply{"stop_reason"}.getStr == "end_turn"
  if not is_ended or result.text.len == 0:
    raise newException(IOError, "Service should give whole answer; got `" & body & "`.")
  result.model = reply{"model"}.getStr
  result.count_tokens_read = reply{"usage", "input_tokens"}.getInt
  result.count_tokens_written = reply{"usage", "output_tokens"}.getInt


proc ask*(
  question, schema, model: string, key: Key, models_next: openArray[string] = [],
  address: string = ADDRESS
): Reply =
  ## Ask model of service one question, and wait for its reply, which is JSON of schema.
  ##   Each of `models_next` takes over in turn where one before it refuses.
  ##   Question leaves machine, so ask only about text that may leave it.
  ##   Raise `IOError` where service cannot be reached or gives no whole answer.
  ##   Raise `ValueError` where schema is no JSON, or where key or address holds control character.

  # Keep each value on its line, as line break in key adds header; message leaves value out.
  for value in [string(key), address]:
    if value.anyIt(it in {'\0'..'\x1F', '\x7F'}):
      raise newException(ValueError, "Key and address should hold no control character.")

  # Send request; `--disable` works as first option alone.
  let (output, code) = execCmdEx(
    "curl --disable --silent --show-error --connect-timeout " & $SECONDS_CONNECT_MOST &
        " --max-time " & $SECONDS_MOST & " --config -",
    input = toOptions(question, schema, model, key, models_next, address)
  )
  if code != 0:
    raise newException(IOError, "Service should be reached; got `" & output.strip & "`.")
  output.toReply
