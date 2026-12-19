## Hold fixtures of blocks of subagents: block of builder, kinds of templates, findings at stop.
##   Suites of blocks of knower and of hooks of audit read same block and same findings.
##     So each stands once, in place of copy in each suite (Article II.9).
##   Findings read at stop come from transcript as `parseTurn` of `hooks.nim` reads it.
##     It reads subagents through `toSubagents` alone, so this fixture calls that, and no hook.

{.experimental: "strictFuncs".}

import std/strutils
import ../../../audit/src/transcripts
import ../../../audit/tests/suites/[fixtures, fixtures_transcripts]
import ../../src/knower/blocks


const  #  Name kinds of templates, and block that predicts builder.
  KINDS* = ["builder", "critic", "resolver", "reviewer"]
    ## List kinds of subagent templates name, as `readKinds` reads them.
  PREDICTION* = """
## Prediction

**Subagent:** builder of the block check, fresh context.
**Basis:** what this delegate knows, with no new read.

- Judgement: the race to save one shared key leads the findings (70%).
- Work: four to eight findings, each with `file:line` (60%).

**Working:** a timer of 5 s wakes this delegate, and the next turn starts the builder.
"""
    ## Hold block that predicts subagent, as last message of turn of its own (6980006567).


proc blocksHeld*(transcript: string, kinds: openArray[string] = KINDS): seq[string] =
  ## Read messages of findings `checkBlocks` gives transcript at stop, for kinds.
  transcript.toEntries.toSubagents.checkBlocks(kinds).messages


func predicting*(kind: string): string =
  ## Write `PREDICTION` for subagent of kind, which first word of its `**Subagent:**` line names.
  PREDICTION.replace("**Subagent:** builder of", "**Subagent:** " & kind & " of")


func refusalCall*(kind, description: string, hint = ""): string =
  ## Write finding of call of kind that took no block, with hint after its description.
  "call of subagent of kind takes `## Prediction` block of model turn before its own, and " &
    "after each earlier turn that starts subagent (GUIDE.md, Prediction, critic and " &
    "reflection); got none for `" & kind & "` call `" & description & "`" & hint


proc heldBlock*(prediction: string): seq[string] =
  ## Read findings `checkBlocks` gives turn whose last message is block prediction.
  blocksHeld(lineUser("Build it.", "human") & lineSaid(prediction))
