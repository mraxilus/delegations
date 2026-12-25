## Write transcript lines as harness writes them, for each suite that reads transcript.
##   Suites of hooks and transcripts of overseer, and of blocks of knower, read same lines.
##     So each writer stands once, in place of copy in each suite (Article II.9).
##   Writer that one suite alone calls stays in that suite (Article IX.11).

{.experimental: "strictFuncs".}

import std/json


func lineUser*(text: string, kind = ""): string =
  ## Write transcript line of user entry holding text, from origin of kind where one is given.
  let entry =
    if kind.len == 0: %*{"type": "user", "message": {"content": text}}
    else: %*{"type": "user", "origin": {"kind": kind}, "message": {"content": text}}
  $entry & "\n"


func lineAssistant*(text: string): string =
  ## Write transcript line of assistant entry holding text.
  $(%*{"type": "assistant", "message": {"content": [{"type": "text", "text": text}]}}) & "\n"


func linesCall*(command: string): string =
  ## Write transcript lines of Bash call and its result, which arrives as user entry.
  let
    call = %*{"type": "assistant", "message": {"content": [
      {"type": "tool_use", "name": "Bash", "input": {"command": command}},
    ]}}
    answer = %*{"type": "user", "message": {"content": [{"type": "tool_result", "content": "ok"}]}}
  $call & "\n" & $answer & "\n"


func lineSaid*(text: string, reason = "end_turn"): string =
  ## Write transcript line of assistant entry holding text, whose message stops for reason.
  $(%*{"type": "assistant", "message": {
    "content": [{"type": "text", "text": text}], "stop_reason": reason,
  }}) & "\n"


func lineThought*(kind = "thinking"; summary = ""): string =
  ## Write transcript line of assistant entry holding thinking of kind, before tool call of its
  ##     message.
  ##   Harness keeps text of thinking empty, but for summary of text that stood before call.
  $(%*{"type": "assistant", "message": {
    "content": [{"type": kind, "thinking": summary, "signature": "s"}], "stop_reason": "tool_use",
  }}) & "\n"


func lineAgent*(kind, description, id: string): string =
  ## Write transcript line of `Agent` call of kind under id, as harness writes it before result.
  $(%*{"type": "assistant", "message": {"content": [{
    "type": "tool_use", "id": id, "name": "Agent",
    "input": {"subagent_type": kind, "description": description, "prompt": "Do it."},
  }], "stop_reason": "tool_use"}}) & "\n"


func linesAgent*(kind: string; description = "Do the work"; id = ""): string =
  ## Write transcript lines of `Agent` call of kind and its launch notice.
  ##   Notice arrives as user entry, as harness writes call it runs in background.
  ##   Call takes id `toolu_<kind>` where none is given.
  let
    id_call = if id.len > 0: id else: "toolu_" & kind
    answer = %*{"type": "user", "message": {"content": [{
      "type": "tool_result", "tool_use_id": id_call, "content": "Async agent launched.",
    }]}, "toolUseResult": {"status": "async_launched", "agentId": "a" & kind}}
  lineAgent(kind, description, id_call) & $answer & "\n"


func lineQueued*(name: string, agent = "a1"): string =
  ## Write transcript line of hand-back that arrives inside model turn, queued as attachment.
  $(%*{"type": "attachment", "attachment": {"type": "queued_command", "prompt": "Report.",
    "origin": {"kind": "peer", "from": agent, "name": name, "handback": true},
  }}) & "\n"
