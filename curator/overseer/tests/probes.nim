## Do once what delegate waits on koch for, so `koch check-costs` can count it.
##   Each probe stands apart, and does same work in each run.
##     So it reads no path, time or random number.
##   Texts are fixtures, so file of repository moves no count, and edit of fixture does.

{.experimental: "strictFuncs".}

import ../../tallier/src/tallier/probes
import ../src/[hooks, kinds, prose]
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


var FOUND = 0  ## Hold sum of findings, so compiler drops no probe; mutable since probes write it.


proc answerCommand() {.apart.} = FOUND += checkBash(BRANCH, COMMAND, is_head_pushed = false).len
  ## Judge command, as `bash` hook does before each one.


proc answerInstaller() {.apart.} = FOUND += checkInstallers(COMMAND).len
  ## Look for installer in command, as `bash` hook does before each one.


proc answerSignoff() {.apart.} = FOUND += checkSignoff(SIGNOFF, BRANCH).len
  ## Judge whole sign-off, as `stop` hook does at end of turn.


proc answerMessage() {.apart.} = FOUND += contextPrompt(SIGNOFF).len
  ## Read message for each skill whose moment it holds, as `prompt` hook does.


proc auditModule() {.apart.} = FOUND += checkProse("koch/sum.nim", MODULE, Syntax.Nim).len
  ## Judge comments of one module, as static pass does for each file.


answerCommand()
answerInstaller()
answerSignoff()
answerMessage()
auditModule()
if FOUND < 0: quit "Sum of findings must not be negative."
