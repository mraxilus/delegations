## Hold request that service gets, and reading of its reply.
##   Server of test on loopback stands for service, so `curl` runs, and nothing leaves machine.
##   Replies follow Messages API of service, as its reference gives them on 2026-12-22.
##     Not covered: whether service takes request, which `PROVENANCE.md` gives as verified by hand.
##     Not covered: that `curl` ends request at its limits, since test of that would wait them out.
##       So stub in place of `curl` shows that it gets them.
##   Effort is setting of build, so stub beside `test_suites.nim` runs this suite at each end of it.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[json, net, os, strutils, tempfiles, unittest]

import ../../src/rickuhi/service {.all.}


const  #  Fix one question whose letters break quoting, and answer to it.
  QUESTION = "Broken: \"mi\" \\ 'nelci'\n\tle — do $HOME `ls` %s \\n \\\""
  SCHEMA = """{"type": "object", "additionalProperties": false}"""
  KEY_TEST = Key("key-of-test \"\\")
  ANSWER = """{"repair": 2, "word": "mlatu", "chance": 80}"""
  ADDRESS_CLOSED = "http://127.0.0.1:1/"  # Nothing listens there, so nothing answers.
  EFFORT_ASKED {.define: "rickuhi.effort".} = "medium"
    # Read setting beside module, so default of module cannot change unseen.
  TOKENS_LEAST = 11_593  # Longest of 965 answers up to effort `xhigh`, on 2026-12-28.
  SECONDS_LEAST = 162  # Slowest of those answers.


type Exchange = object  ## Define what server of test sends, and what it gets.
  listener: Socket  ## Hold socket that waits on loopback.
  reply: string  ## Hold body that server sends back.
  head, body: string  ## Hold request that server got.


func message(stop_reason: string): JsonNode =
  ## Build reply of service that ends for reason, with answer in two parts.
  %*{
    "type": "message", "model": "model-second", "stop_reason": stop_reason, "stop_details": nil,
    "content": [
      {"type": "fallback"}, {"type": "thinking", "thinking": ""},
      {"type": "text", "text": ANSWER[0..9]}, {"type": "text", "text": ANSWER[10..^1]},
    ],
    "usage": {"input_tokens": 700, "output_tokens": 40},
  }


proc serve(exchange: ptr Exchange) {.thread.} =
  ## Take one request, keep it, and send reply.
  var client: Socket
  exchange.listener.accept(client)
  var length = 0
  while true:
    let line = client.recvLine
    if line in ["", "\r\n"]: break
    exchange.head.add line & "\n"
    if line.toLowerAscii.startsWith("content-length:"): length = line.split(':')[1].strip.parseInt
    if line.toLowerAscii.startsWith("expect:"): client.send("HTTP/1.1 100 Continue\r\n\r\n")
  exchange.body = client.recv(length)
  let head = "HTTP/1.1 200 OK\r\nConnection: close\r\nContent-Length: " & $exchange.reply.len
  client.send(head & "\r\n\r\n" & exchange.reply)
  client.close


proc asked(
  reply: string, models_next: openArray[string] = []
): tuple[reply: Reply, head, body: string] =
  ## Ask server of test, and give its reply beside request that it got.
  var
    exchange = Exchange(listener: newSocket(), reply: reply)
    thread: Thread[ptr Exchange]
  defer: exchange.listener.close
  exchange.listener.bindAddr(Port(0), "127.0.0.1")
  exchange.listener.listen
  let address = "http://127.0.0.1:" & $int(exchange.listener.getLocalAddr[1]) & "/v1/messages"
  createThread(thread, serve, addr exchange)
  result.reply = ask(QUESTION, SCHEMA, "model-first", KEY_TEST, models_next, address)
  joinThread(thread)
  (result.head, result.body) = (exchange.head, exchange.body)



suite "Internal: Request":
  test "Service gets question letter for letter, beside model, schema and key":
    let
      (_, head, body) = asked($message("end_turn"))
      request = body.parseJson
    check request["messages"] == %*[{"role": "user", "content": QUESTION}]
    check request["model"].getStr == "model-first"
    check request["output_config"]["format"] ==
      %*{"type": "json_schema", "schema": SCHEMA.parseJson}
    check request["output_config"]["effort"].getStr == EFFORT_ASKED
    check "fallbacks" notin request
    for line in [
      "authorization: Bearer " & string(KEY_TEST), "anthropic-version: 2026-10-21",
      "content-type: application/json",
    ]:
      check line in head.splitLines
    check "anthropic-beta" notin head
    check string(KEY_TEST) notin body
    check not compiles($KEY_TEST)


  test "Request leaves room and time for longest answer that model gave at each effort":
    check asked($message("end_turn")).body.parseJson["max_tokens"].getInt >= TOKENS_LEAST
    check SECONDS_MOST >= SECONDS_LEAST
    check "max" notin EFFORTS  # Its thoughts alone passed 16,000 tokens in 12 of 70 questions.


  test "Request gives both limits of time to `curl`":
    let
      directory = createTempDir("rickuhi", "")
      path = getEnv("PATH")
    defer:
      putEnv("PATH", path)
      removeDir(directory)
    writeFile(directory / "curl", "#!/bin/sh\necho \"$@\" > '" & directory & "/arguments'\n")
    setFilePermissions(directory / "curl", {fpUserExec, fpUserRead, fpUserWrite})
    putEnv("PATH", directory & ":" & path)
    expect IOError: discard ask(QUESTION, SCHEMA, "model-first", KEY_TEST, address = ADDRESS_CLOSED)
    let arguments = readFile(directory / "arguments")
    check "--max-time " & $SECONDS_MOST & " " in arguments
    check "--connect-timeout " & $SECONDS_CONNECT_MOST & " " in arguments
    check string(KEY_TEST) notin arguments


  test "Each model past first one may take over, and beta header asks for that":
    let (_, head, body) = asked($message("end_turn"), ["model-second", "model-third"])
    check body.parseJson["fallbacks"] == %*[{"model": "model-second"}, {"model": "model-third"}]
    check "anthropic-beta: server-side-fallback-2026-07-01" in head.splitLines


  test "Options that user keeps for `curl` change nothing, so none of them shows key":
    let directory = createTempDir("rickuhi", "")
    defer:
      delEnv("CURL_HOME")
      removeDir(directory)
    writeFile(directory / ".curlrc", "verbose\n")
    putEnv("CURL_HOME", directory)
    check asked($message("end_turn")).reply.text == ANSWER


  test "Key or address with control character raises error, and no request goes out":
    for key in ["key\n", "key\r\nother: 1", "key\0"]:
      checkpoint key.escape
      expect ValueError:
        discard ask(QUESTION, SCHEMA, "model-first", Key(key), address = ADDRESS_CLOSED)
    expect ValueError:
      discard ask(QUESTION, SCHEMA, "model-first", KEY_TEST, address = ADDRESS_CLOSED & "\nverbose")


  test "Schema that is no JSON raises error, and no request goes out":
    expect ValueError: discard ask(QUESTION, "{", "model-first", KEY_TEST, address = ADDRESS_CLOSED)



suite "Internal: Reply":
  test "Reply gives answer without thoughts, beside model that gave it and its tokens":
    let reply = asked($message("end_turn")).reply
    check reply == Reply(
      text: ANSWER, model: "model-second", count_tokens_read: 700, count_tokens_written: 40
    )


  test "Reply that is no whole answer raises error with its cause":
    let refused = message("refusal")
    refused["stop_details"] = %*{"category": "cryptanalysis"}
    for (body, cause) in {
      $refused: "cryptanalysis", $message("max_tokens"): "max_tokens",
      """{"type": "error", "error": {"type": "rate_limit_error"}}""": "rate_limit_error",
      """{"type": "message", "stop_reason": "end_turn"}""": "end_turn", "<html>": "<html>",
      "[]": "[]", "": "``",
    }:
      checkpoint body
      try:
        discard body.toReply
        fail()
      except IOError as error: check cause in error.msg


  test "Service that nothing reaches raises error with cause that `curl` gives":
    expect IOError: discard ask(QUESTION, SCHEMA, "model-first", KEY_TEST, address = ADDRESS_CLOSED)
