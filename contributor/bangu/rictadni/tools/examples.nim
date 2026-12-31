## Write worked examples of `suggester` as exchange files it replays with no credential:
##   `nim r tools/build.nim examples` writes them under `build/examples/`, which git ignores,
##   and prints command replaying each.
##
##   |---------|-----------------------------------------------------------------------|
##   | Example | What `suggester` reads                                                |
##   |---------|-----------------------------------------------------------------------|
##   | alice   | opening of Alice's Adventures in Wonderland, Lewis Carroll, 1865,     |
##   |         | public domain, given as text                                          |
##   | lojban  | `mi ciska lo xatra`, sample written for project, given as text        |
##   | page    | sample page at reserved domain `example.org`, behind one redirect     |
##   |---------|-----------------------------------------------------------------------|
##
##   Every reply of service here is documented shape with illustrative values.
##     It is never reply captured from service.
##     Label of each exchange says so, and replay report prints label.
##     Reply captured live replaces it once credential exists (open question in PROVENANCE).
##   Page sample holds what reader must handle.
##   That is redirect, `<meta>` charset of windows-1252, and bytes `93` and `94`.
##   It is also title, script, style, comment and character references.
##   Exchanges hold requests this build sends under default settings of each service, endpoint
##       included.
##   So they replay only while endpoint, prompt, schema and passage reading stay.
##   Suite holds that.
##   Data person writes is typed Nim, as committed lists are.
##   Exchange files are written at run time and never committed.
##     First hop of `page` is committed as `app/exchanges_example.txtpb`.
##     It is in text format that `protoc --decode` makes from file this subcommand writes (README).
##     `test_exchanges.nim` holds writer to bytes `protoc --encode` makes of it.
##     Name, argument and tags take `{.requiresInit.}`, so example lacking one fails compile:
##       suites find example by name, `suggester` reads argument, and answer of no tags fails
##       whole. Hops stay unmarked, empty by right for text given.
##       Cost: `mapIt` over examples fails compile, as `entries.nim` says of entries.
##   Command printed names service, and model and effort that service takes first.
##   It sets every other variable of settings `suggester` reads empty, workspace included.
##   So no setting that shell exports, or that file of person holds, changes replay.
##     Cost: file that cannot be read still stops command, as it stops each run.
##   Directory of examples takes mode `0755` whatever umask.
##   It does so since `suggester` refuses directory every user may write.
##   Suite holds both, running each command printed under umask `000`.
##     Cost: mode set on that directory by hand is set again on each run.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[json, options, os]

import ../app/exchanges
import ../src/rictadni/suggestions


type  #  Define one worked example.
  Example* = object  ## Define one worked example: what `suggester` reads, pages, answer.
    name* {.requiresInit.}: string  ## Hold short name of example.
    argument* {.requiresInit.}: string  ## Hold text or URL `suggester` reads.
    hops*: seq[(string, Reply)]  ## Hold each page URL with its reply, in order; empty for text.
    tags* {.requiresInit.}: seq[tuple[gismu, gloss: string, confidence: int]]
      ## Hold tags answer names, most likely search first, each gismu with gloss and confidence.
      ##   Documented shape, values illustrative; `suggester` prints each gismu, one to line.

const  #  Fix labels, texts and worked examples that subcommand writes.
  LABEL_MESSAGES* = "documented shape of Message object, " &
      "`https://platform.claude.com/docs/en/api/messages`; values illustrative, never captured"
    ## Hold origin of each reply of `claude` here.
  LABEL_CHAT* = "documented shape of chat completion, " &
      "`https://openrouter.ai/docs/api/reference/overview`; values illustrative, never captured"
    ## Hold origin of each reply of `openrouter` and `chat` here.
  LABEL_PAGE* = "sample page written for project, at reserved domain `example.org`"
    ## Hold origin of each page hop here.
  DIRECTORY_EXAMPLES = "build" / "examples"  ## Hold directory examples go to; git ignores it.
  MODE_EXAMPLES = {
    fpUserRead, fpUserWrite, fpUserExec, fpGroupRead, fpGroupExec, fpOthersRead, fpOthersExec,
  }
    ## Hold mode of directory of examples, i.e. `0755`, whatever umask.
    ##   `suggester` refuses directory every user may write.
  TEXT_ALICE = "Alice was beginning to get very tired of sitting by her sister on the bank, " &
      "and of having nothing to do: once or twice she had peeped into the book her sister " &
      "was reading, but it had no pictures or conversations in it, " &
      "\xE2\x80\x9Cand what is the use of a book,\xE2\x80\x9D thought Alice " &
      "\xE2\x80\x9Cwithout pictures or conversations?\xE2\x80\x9D"
    ## Hold opening paragraph of chapter 1 of Alice's Adventures in Wonderland, public domain.
  MARKUP_PAGE = "<!DOCTYPE html>\n<html><head><meta charset=\"windows-1252\">" &
      "<title>Alice &amp; her sister</title><style>p { color: gray }</style>" &
      "<script>if (a < b) { note = \"</p>\"; }</script></head>\n<body><!-- sample -->" &
      "<h1>Down the Rabbit-Hole</h1><p>Alice was beginning to get very tired of sitting by " &
      "her sister on the bank, and of having nothing to do: once or twice she had peeped " &
      "into the book her sister was reading, but it had no pictures or conversations in it, " &
      "\x93and what is the use of a book,\x94 thought Alice \x93without pictures or " &
      "conversations?\x94</p><p>So she was considering in her own mind&#8230;</p></body></html>\n"
    ## Sample page in windows-1252; text of chapter 1, public domain.
  EXAMPLES* = [
    Example(
      name: "alice",
      argument: TEXT_ALICE,
      hops: @[],
      tags: @[
        ("cukta", "book", 85), ("nixli", "girl", 80), ("ractu", "rabbit she follows", 80),
        ("kevna", "rabbit hole", 60), ("mensi", "sister", 45), ("mlatu", "grinning cat", 45),
        ("nobli", "queen, as noble", 35), ("traji", "queen, as highest", 30),
        ("turni", "queen, as ruler", 30), ("pixra", "picture", 20), ("tatpi", "tired", 10),
      ],
    ),
    Example(
      name: "lojban",
      argument: "mi ciska lo xatra",
      hops: @[],
      tags: @[("xatra", "letter", 85), ("ciska", "writing", 75)],
    ),
    Example(
      name: "page", argument: "https://example.org/alice",
      hops: @[
        ("https://example.org/alice", Reply(status: 301, location: "/alice.html")),
        ("https://example.org/alice.html", Reply(
          status: 200, content_type: "text/html", body: MARKUP_PAGE,
        )),
      ],
      tags: @[
        ("cukta", "book", 85), ("ractu", "rabbit", 80), ("kevna", "rabbit hole", 70),
        ("nixli", "girl", 60), ("mensi", "sister", 45), ("tatpi", "tired", 10),
      ],
    ),
  ]
    ## Hold worked examples, each replayed under `claude` and `openrouter`.
    ##   Tags of text and page of Alice name what passage holds and what model knows of book.
    ##   They do so as prompt asks, most likely search first.



#[ Exchanges ]#

func answer*(example: Example): string =
  ## Render answer of schema naming tags of example, in order, as model gives it.
  let tags = newJArray()
  for (gismu, gloss, confidence) in example.tags:
    tags.add %*{"gismu": gismu, "gloss": gloss, "confidence": confidence}
  $ %*{"tags": tags}


func toReplyMessages*(answer, model: string): Reply =
  ## Wrap answer in Message object ending `end_turn`, as `LABEL_MESSAGES` documents it.
  Reply(
    status: 200,
    content_type: "application/json",
    body: $ %*{
      "id": "msg_example", "type": "message", "role": "assistant", "model": model,
      "content": [{"type": "text", "text": answer}],
      "stop_reason": "end_turn", "stop_sequence": nil, "stop_details": nil,
      "usage": {"input_tokens": 0, "output_tokens": 0},
    },
  )


func toReplyChat*(answer, model: string): Reply =
  ## Wrap answer in chat completion ending `stop`, as `LABEL_CHAT` documents it.
  Reply(
    status: 200,
    content_type: "application/json",
    body: $ %*{
      "id": "gen-example", "object": "chat.completion", "model": model,
      "choices": [{
        "index": 0, "finish_reason": "stop",
        "message": {"role": "assistant", "content": answer, "refusal": nil},
      }],
      "usage": {"prompt_tokens": 0, "completion_tokens": 0, "total_tokens": 0},
    },
  )


func toSettings*(service: Service): Settings =
  ## Build default settings of service, as `suggester` reads them where environment names none.
  Settings(
    service: service, endpoint: LUT_ENDPOINT_BY_SERVICE[service],
    model: LUT_MODEL_BY_SERVICE[service],
    effort: if service == Service.Chat: none(Effort) else: some(EFFORT_DEFAULT),
  )


func toPassage*(example: Example): Passage =
  ## Build passage `suggester` builds for example: text given, or text of last page hop.
  if example.hops.len == 0: return example.argument.toPassage
  let (url, reply) = example.hops[^1]
  url.readPage(reply).passage


func toExchanges*(example: Example, service: Service): seq[Exchange] =
  ## Build exchanges replaying example under default settings of service.
  ##   They are each page hop, then service exchange answering documented answer.
  for (url, reply) in example.hops:
    result.add Exchange(label: LABEL_PAGE, request: "GET " & url, reply: reply)
  let
    settings = service.toSettings
    reply =
      if service == Service.Claude: toReplyMessages(example.answer, settings.model)
      else: toReplyChat(example.answer, settings.model)
  result.add Exchange(
    label: if service == Service.Claude: LABEL_MESSAGES else: LABEL_CHAT,
    request: settings.requestService(settings.toBody(example.toPassage)),
    reply: reply,
  )



#[ Entry ]#

func toCommand*(example: Example, service: Service): string =
  ## Render shell command replaying example under service from `DIRECTORY_EXAMPLES`.
  ##   Project folder runs command.
  ##   Service, model and effort are named, since file of settings counts where variable is empty.
  ##   Endpoint and workspace are set empty, since no file names them.
  ##   Old name that `suggester` still reads (#946) counts only where new one is empty.
  let settings = service.toSettings
  "RICTADNI_SERVICE=" & $service & " RICTADNI_MODEL=" & settings.model & " RICTADNI_EFFORT=" &
      $settings.effort.get & " RICTADNI_ENDPOINT= RICTADNI_WORKSPACE= LOJBAN_TAGGER_ENDPOINT= " &
      "LOJBAN_TAGGER_WORKSPACE= binaries/suggester --replay:" & DIRECTORY_EXAMPLES & " " &
      example.argument.quoteShell


proc writeExamples*(directory: string) =
  ## Write exchange files of every example under `claude` and `openrouter` into directory.
  ##   Directory is made with each parent where missing, and given `MODE_EXAMPLES` whatever umask.
  createDir(directory)
  setFilePermissions(directory, MODE_EXAMPLES)
  for example in EXAMPLES:
    for service in [Service.Claude, Service.OpenRouter]:
      for exchange in example.toExchanges(service):
        writeFile(directory / (exchange.request.stamp & ".exchange"), exchange.toBytes)


proc main(): int =
  ## Write exchange files of every example under `claude` and `openrouter`; print each command.
  writeExamples(DIRECTORY_EXAMPLES)
  for example in EXAMPLES:
    for service in [Service.Claude, Service.OpenRouter]:
      echo example.toCommand(service)
  0


when isMainModule:
  quit main()
