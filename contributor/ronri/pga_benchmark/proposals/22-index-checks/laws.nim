## Hold that no operator checks index as it runs, and that caller keeps its own (`index-checks`).
##   Evaluation compiles this against changed library at each algebra its claims name.
##     It compiles for C, and for Node.
##   Exit code is verdict: every law below holds, or program stops on assertion.
##   Laws:
##     - each basis of whole multivector has place of its own inside it, so no index can miss;
##     - index of caller that misses still raises `IndexDefect`, since `push` ends with its file;
##     - on JS backend, no operator calls `chckIndx`, which `nim js` puts before each index.
##   At pin, last law fails at each operator.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/strformat

import pga


const  # Give each operand coefficient of its own at each basis.
  LEFT = block:
    var m: Multivector
    for b in Basis: m[b] = Coefficient(ord(b) + 1)
    m
  RIGHT = block:
    var m: Multivector
    for b in Basis: m[b] = Coefficient(if ord(b) mod 2 == 0: ord(b) + 3 else: -2*ord(b))
    m

var  # Count what operator under test does; mutable, since that call adds to them.
  CHECKS {.exportc: "checksCounted".}: int  ## Count `chckIndx` calls.
  HELD = 0  ## Count operators held.

when defined(js):
  {.emit: """
  if (typeof chckIndx === "function") {
    var chckIndxCounted = chckIndx;
    chckIndx = function(i, a, b) { checksCounted += 1; return chckIndxCounted(i, a, b); };
  }
  """.}


proc main() =
  ## Hold each law, and print count of operators held.
  # Hold that places of bases are distinct, and inside multivector.
  for b in Basis:
    var m: Multivector
    m[b] = 1
    for other in Basis:
      doAssert m[other] == (if other == b: Coefficient(1) else: Coefficient(0)),
        &"Write at `{b}` reaches `{b}` alone; also reached `{other}`."

  # Hold that caller keeps its own checks.
  var
    values = @[LEFT, RIGHT]
    missed = values.len
    is_raised = false
  try: values[missed] = LEFT
  except IndexDefect: is_raised = true
  doAssert is_raised, "Index past end of `seq` of caller raises `IndexDefect`; nothing did."

  # Hold that no operator checks index as it runs.
  template hold(name: static string, body: untyped) =
    ## Count checks of one operator, less those of its operands.
    block:
      CHECKS = 0
      discard body
      doAssert CHECKS == 0, "`" & name & "` checks no index; got `" & $CHECKS & "` checks."
      HELD += 1
  let (m, n) = (LEFT, RIGHT)
  hold("∧", m ∧ n)
  hold("∨", m ∨ n)
  hold("⟑", m ⟑ n)
  hold("⟇", m ⟇ n)
  hold("∙", m ∙ n)
  hold("∘", m ∘ n)
  hold("/", /m)
  hold("\\", \m)
  hold("★", ★m)
  hold("☆", ☆m)
  hold("~", ~m)
  hold("~∘", ~∘m)
  echo &"{DIMENSIONS}D, conformal {IS_CONFORMAL}: {HELD} operators check no index."

main()
