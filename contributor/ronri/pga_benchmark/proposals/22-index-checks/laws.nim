## Hold that no operator checks index as it runs, and that none can miss (`index-checks`).
##   Evaluation compiles this against changed library at each algebra its claims name.
##     It compiles for C, and for Node.
##   Exit code is verdict: every law below holds, or program stops on assertion.
##   Laws on both backends:
##     - index of caller that misses still raises `IndexDefect`, since `push` ends with its file.
##       It holds Nim, and no edit of operators breaks it; build with `--boundChecks:off` does.
##   Laws on Node, over every operator of `pga/operators.nim`:
##     - no operator calls `chckIndx`, which `nim js` puts before each index. Partner calls it in
##       `grade` alone, which stands in `pga/multivectors.nim`;
##     - no index misses its array. Trap on each array of floats counts index past its end, and
##       read that misses constant table gives result NaN.
##   C backend compiles same source, so these two hold its indexes too. No law reads them in C,
##     where index that misses takes other memory in silence.
##   At pin, law on checks fails at each operator.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/strformat

import pga


var  # Count what operator under test does; mutable, since calls from JS add to them.
  CHECKS {.exportc: "checksCounted".}: int  ## Count `chckIndx` calls.
  MISSES {.exportc: "missesCounted".}: int  ## Count indexes past end of their array.
  HELD = 0  ## Count operators held.

when defined(js):
  # Count each check, and trap each index of each array of floats made from here on.
  {.emit: """
  var chckIndxCounted = chckIndx;
  chckIndx = function(i, a, b) { checksCounted += 1; return chckIndxCounted(i, a, b); };
  var countMiss = function(array, key) {
    if (typeof key === "string" && /^-?\d+$/.test(key) && !(key in array)) missesCounted += 1;
  };
  var trapIndexes = function(Kind) {
    return new Proxy(Kind, {construct: function(target, given) {
      return new Proxy(new target(...given), {
        get: function(array, key) {
          countMiss(array, key);
          var value = Reflect.get(array, key, array);
          return typeof value === "function" ? value.bind(array) : value;
        },
        set: function(array, key, value) {
          countMiss(array, key);
          return Reflect.set(array, key, value, array);
        }
      });
    }});
  };
  Float64Array = trapIndexes(Float64Array);
  Float32Array = trapIndexes(Float32Array);
  """.}


func initOperand(step: int): Multivector =
  ## Give each basis coefficient of its own, none zero; array is made here, so trap sees it.
  for b in Basis: result[b] = Coefficient(if ord(b) mod step == 0: ord(b) + 3 else: -2*ord(b))


func isNumber(x: SomeFloat): bool =
  ## Tell whether value is number, which index that misses table never gives.
  let value = float(x)
  value == value


func isNumber[B: static Bases](m: MultivectorOf[B]): bool =
  ## Tell whether each coefficient is number.
  for b in Basis:
    if b in B and float(m[b]) != float(m[b]): return false
  true


template hold(name: static string, operation: untyped, checks_grade = 0) =
  ## Hold one operator to laws on Node; `checks_grade` counts checks of `grade` that it calls.
  block:
    (CHECKS, MISSES) = (0, 0)
    let
      value = operation
      (checks, misses) = (CHECKS, MISSES)
    doAssert checks == checks_grade,
      "`" & name & "` checks no index of its own; got `" & $checks & "` checks, and `" &
      $checks_grade & "` of them in `grade`."
    doAssert misses == 0, "`" & name & "` misses no array; got `" & $misses & "` misses."
    doAssert value.isNumber, "`" & name & "` gives number at each place; got `NaN`."
    HELD += 1


proc holdCaller() =
  ## Hold that caller keeps its own checks.
  var values = @[initOperand(2), initOperand(3)]
  let missed = values.len
  var is_raised = false
  try: values[missed] = initOperand(2)
  except IndexDefect: is_raised = true
  doAssert is_raised, "Index past end of `seq` of caller raises `IndexDefect`; nothing did."


proc holdOperators() =
  ## Hold each operator to laws on Node.
  # Prove that both counters count, so zero below means zero.
  let (m, n) = (initOperand(2), initOperand(3))
  var past = initOperand(2)
  (CHECKS, MISSES) = (0, 0)
  {.emit: [past, ".elements[", int(Basis.high) + 1, "] = 1;"].}
  past[Basis.high] = m[Basis.high]
  doAssert CHECKS > 0 and MISSES == 1,
    &"Counters count one check at least and one miss; got `{CHECKS}` and `{MISSES}`."

  # Hold operators that macros write.
  let s = Coefficient(3)
  hold("∙ m", ∙m)
  hold("∘ m", ∘m)
  hold("/ m", /m)
  hold("\\ m", \m)
  hold("~ m", ~m)
  hold("~∘ m", ~∘m)
  hold("★ m", ★m)
  hold("☆ m", ☆m)
  hold("⊖ m", ⊖m)
  hold("m ∧ n", m ∧ n)
  hold("m ∨ n", m ∨ n)
  hold("m ∙ n", m ∙ n)
  hold("m ∘ n", m ∘ n)
  hold("m ⟑ n", m ⟑ n)
  hold("m ⟇ n", m ⟇ n)
  hold("m ∧★ n", m ∧★ n)
  hold("m ∧☆ n", m ∧☆ n)
  hold("m ∨★ n", m ∨★ n)
  hold("m ∨☆ n", m ∨☆ n)
  hold("|∙² m", `|∙²`m)
  hold("|∘² m", `|∘²`m)

  # Hold operators that routines of module write.
  hold("s ∧ m", s ∧ m)
  hold("m ∧ s", m ∧ s)
  hold("s * m", s * m)
  hold("m * s", m * s)
  hold("|∙ m", |∙m)
  hold("|∘ m", |∘m)
  hold("| m", |m)
  hold("^∙ m", ^∙m)
  hold("^∘ m", ^∘m)
  hold("^ m", ^m)
  when IS_RIGID:
    hold("∩ m", ∩m)
    hold("∪ m", ∪m)
  when IS_CONFORMAL:
    hold("■ m", ■m)
    hold("□ m", □m)
    hold("⊟ m", ⊟m)
    hold("|■² m", `|■²`m)
    hold("|□² m", `|□²`m)
    hold("|⊘² m", `|⊘²`m)
    hold("|■ m", |■m)
    hold("|□ m", |□m)
    hold("|⊘ m", |⊘m)
    hold("⊞ m", ⊞m)
    hold("⊙ m", ⊙m)
    hold("⊡ m", ⊡m)
    var e: Multivector
    e[Basis.E1] = 1
    CHECKS = 0
    discard e.grade
    hold("⊛ e", ⊛e, checks_grade = CHECKS)


proc main() =
  ## Hold each law, and print what was held.
  holdCaller()
  when defined(js):
    holdOperators()
    echo &"{DIMENSIONS}D, conformal {IS_CONFORMAL}: {HELD} operators check no index, and miss none."
  else:
    echo &"{DIMENSIONS}D, conformal {IS_CONFORMAL}: caller keeps its checks."


main()
