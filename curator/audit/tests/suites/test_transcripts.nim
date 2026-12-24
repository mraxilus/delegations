## Replicate read of transcript: model turns, blocks of text, and calls of subagents.

{.experimental: "strictFuncs".}

import std/[json, sequtils, unittest]
import ../../src/transcripts
import ./fixtures_transcripts



suite "Transcripts":
  test "model turn ends where model stops, and user entry of text inside it opens none (#962)":
    # Case as found in transcript of delegate on #962: body of skill arrives as `user` entry.
    #   Entry holds text after `Skill` call whose message stops for `tool_use`, and model goes on.
    #   Summary of compaction and notice of restart arrive so too.
    #   `parseTurn` reads each as message of person.
    let
      skill = $(%*{"type": "user", "isMeta": true, "message": {"content": [
        {"type": "text", "text": "Base directory for this skill: /x"},
      ]}}) & "\n"
      split = lineUser("Rule.", "human") & linesCall("ls") & skill & linesAgent("builder") &
        lineSaid("Started.") & lineUser("Next.", "human") & linesAgent("reviewer") &
        lineSaid("Done.")
      subagents = split.toEntries.toSubagents
    check subagents.turns == 2
    check subagents.calls.mapIt(it.place.turn) == @[0, 1]  # body of skill opens no turn
    check subagents.texts.mapIt(it.turn) == @[0, 1]

    # Each stop reason but `tool_use` ends turn; entry with none ends none.
    for reason in ["end_turn", "max_tokens", "stop_sequence", "refusal", "pause_turn"]:
      check (lineSaid("One.", reason) & lineSaid("Two.")).toEntries.toSubagents.turns == 2
    check (lineSaid("One.", "tool_use") & lineSaid("Two.")).toEntries.toSubagents.turns == 1
    check (lineAssistant("One.") & lineSaid("Two.")).toEntries.toSubagents.turns == 1

    # Reason that is no string, as JSON `null`, ends no turn either.
    for reason in [newJNull(), %1, %true, %*["end_turn"], %*{"type": "end_turn"}]:
      let entry = %*{"type": "assistant", "message": {
        "content": [{"type": "text", "text": "One."}]
      }}
      entry["message"]["stop_reason"] = reason
      check ($entry & "\n" & lineSaid("Two.")).toEntries.toSubagents.turns == 1

    # Entries of one message end one turn, at its last entry, as harness writes each item apart.
    func lineItem(message: string, item: JsonNode): string =
      ## Write transcript line of entry of message holding item, which stops for `end_turn`.
      $(%*{"type": "assistant", "message": {
        "id": message, "content": [item], "stop_reason": "end_turn",
      }}) & "\n"
    let
      thought = %*{"type": "thinking", "thinking": ""}
      said = %*{"type": "text", "text": "Said."}
    check (lineItem("m1", thought) & lineItem("m1", said) & lineSaid("Next.")).toEntries
      .toSubagents.turns == 2
    check (lineItem("m0", thought) & lineItem("m1", said) & lineSaid("Next.")).toEntries
      .toSubagents.turns == 3

    # End of last message closes current turn, and opens none.
    check lineSaid("Only.").toEntries.toSubagents.turns == 1
    check (lineSaid("Only.") & lineUser("Queued.")).toEntries.toSubagents.turns == 1
    check "".toEntries.toSubagents.turns == 1


  test "block is `## Prediction` outside fence, to next heading of level 1 or 2 (#962)":
    proc blocks(texts: varargs[string]): seq[string] =
      ## Read text of each prediction block of one assistant entry, holding texts as its items.
      let entry = %*{"type": "assistant", "message": {
        "content": texts.mapIt(%*{"type": "text", "text": it}), "stop_reason": "end_turn",
      }}
      ($entry & "\n").toEntries.toSubagents.predictions.mapIt(it.text)

    check blocks("Intro.\n\n## Prediction\n\n- a (70%).\n\n## Next\n\nb") == @["\n- a (70%).\n"]
    check blocks("  ## Prediction  \n- a\n# Title\nb") == @["- a"]  # strip; level 1 ends it
    for next in ["##\tNext", "##", "#", "  ## Next"]:
      check blocks("## Prediction\n- a\n" & next & "\nb") == @["- a"]
    check blocks("## Prediction\n- a\n**Working:** a timer wakes me.\n- b") == @["- a"]
    check blocks("## Prediction\n- a\n### Basis\n- b\n#962 holds\n- c") ==
      @["- a\n### Basis\n- b\n#962 holds\n- c"]  # deeper heading and `#962` end nothing
    check blocks("## Prediction\n- a\n## Prediction\n- b") == @["- a", "- b"]
    check blocks("## Prediction\n- a", "- b") == @["- a"]  # item ends its own block
    check blocks("## Prediction\n- a\n```\n## Next\n```\n- b") == @["- a\n\n\n\n- b"]
    check blocks("Sample:\n\n```md\n## Prediction\n- a\n```\n").len == 0  # quoted in fence
    check blocks("Sample:\n\n```md", "## Prediction\n- a\n```").len == 0  # fence crosses items
    for heading in ["### Prediction", "## Predictions", "## Prediction:", "**Prediction**"]:
      check blocks(heading & "\n- a").len == 0
    check blocks("~~~\n## Prediction\n- a\n~~~") == @["- a\n~~~"]  # cost: tilde fence is text
    check blocks("    ## Prediction\n- a") == @["- a"]  # cost: indented code is text
