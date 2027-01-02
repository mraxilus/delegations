## Do once what delegate waits on koch for, so `koch check-costs` can count it.
##   Each probe stands apart, and does same work in each run.
##     So it reads no path, time or random number.
##   Texts are fixtures, so file of repository moves no count, and edit of fixture does.

{.experimental: "strictFuncs".}

import ../../../contributor/common/tallier/src/tallier/probes
import ../src/[downloads, hooks, kinds, prose]
import ./suites/fixtures


const  #  Fix texts that probes read.
  BRANCH = "contributor/ronri/pga_benchmark/gap-list"  ## Name branch of `SIGNOFF`.
  COMMAND = "cd contributor/ronri && nim r koch test pga_benchmark 2>&1 | tail -5; git status -sb"
    ## Spell command of kind that delegates run most: work of its own, then read of git.
  MODULE = """
## Count things of one kind.

type Thing* = object  ## Define thing.
  count*: int


func sum*(things: openArray[Thing]): int =
  ## Add counts of all things.
  ##   Empty list gives zero.

  # Walk list once, since each thing counts once.
  for thing in things: result += thing.count
"""
    ## Hold small module that passes check of prose.


var FOUND = 0  ## Count what probes found, so compiler drops none; mutable since they write it.


proc answerCommand() {.apart.} =
  ## Judge command that passes, as `bash` hook does before each one.
  FOUND += int(checkBash(BRANCH, COMMAND, is_head_pushed = false).len == 0)


proc answerInstaller() {.apart.} = FOUND += int(checkInstallers(COMMAND).len == 0)
  ## Look for installer in command, as `bash` hook does before each one.


proc answerSignoff() {.apart.} = FOUND += int(checkSignoff(SIGNOFF, BRANCH).len == 0)
  ## Judge whole sign-off that passes, as `stop` hook does at end of turn.


proc answerMessage() {.apart.} = FOUND += contextPrompt(SIGNOFF).len
  ## Read message for each skill whose moment it holds, as `prompt` hook does.


proc auditModule() {.apart.} =
  ## Judge comments of one module that passes, as static pass does for each file.
  FOUND += int(checkProse("koch/sum.nim", MODULE, Syntax.Nim).len == 0)


proc main() =
  ## Run each probe once, and leave by failure where answer of one is not that of its fixture.
  for probe in [answerCommand, answerInstaller, answerSignoff, answerMessage, auditModule]:
    let before = FOUND
    probe()
    if FOUND == before: quit "Each probe must answer its text as fixture asks."


main()
