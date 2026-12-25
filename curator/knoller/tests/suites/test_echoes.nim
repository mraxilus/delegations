## Hold that each value of message stands in backticks, before `got` and with none (Article IV.4).
##   Hold too that value opening its claim stays for hand.
##   Architect ruled both claims on rule 6 of #443: message need not take form `; got`.
##   Fix adds backticks, and nothing else, and nothing second time.

{.experimental: "strictFuncs".}

import std/[sequtils, strutils, unittest]
import ../../src/knoller/[messages, reports]
import ./readings


const  #  Quote lines whose messages echo value.
  FLAGS =
    "  doAssert lut_basis_by_flags[b].isSome, &\"Found invalid basis flags: {int(b):b}\"\n"
    ## Quote line 243 of `pga/algebra.nim` of PGA library at `3d9696e`.
  DIGIT =
    "      assert ord(d) - ord('0') in digits_valid, &\"Found invalid digit `{d}` in " &
    "{digits=}.\"\n"
    ## Quote line 252 of `pga/algebra.nim` at `3d9696e`.
  INVALID =
    "    assert digits_invalid == 0, &\"Found invalid flags `{digits_invalid:b}` in " &
    "{flags=:b}\"\n"
    ## Quote line 262 of `pga/algebra.nim` at `3d9696e`.
  NORM =
    "  assert norm[Basis.scalar] == 0 or norm[Basis.scalarAnti] == 0,\n" &
    "    &\"`{norm=}` must be a bulk xor weight norm, not geometric norm.\"\n"
    ## Quote lines 104 and 105 of `tests/suites.nim` at `3d9696e`.
  CLL =
    "      except XmlError as error:\n" &
    "        quit \"Page is no XML; got `\" & error.msg & \"` for `\" & name & \"`.\", 1\n"
    ## Quote lines 336 and 337 of `tools/cll.nim` of `ricysoho` at `441fc785`.
    ##   Binding `error` of exception read as pragma of message.
    ##     So fix doubled backticks message held.
  KEPT =
    "  doAssert DIMENSIONS in 2..6,\n" &
    "    &\"Dimensionality should be in the range 2..6; got `{DIMENSIONS}`.\"\n" &
    "  doAssert IS_RIGID or DIMENSIONS >= 3,\n" &
    "    &\"Conformal Geometric Algebras must have dimensionality of 3 or more \" &\n" &
    "    &\"(2 Conformal + 1 Euclidean); got `{DIMENSIONS}`.\"\n" &
    "  assert product.len == 1, &\"Attempt to extract singular product term from " &
    "`{product}`.\"\n" &
    "    assert countSetBits(f.toFlags) == 1,\n" &
    "      &\"Attempt to filter with non-grade 1 basis factor: `{f=}`.\"\n" &
    "    assert terms.len <= 1,\n" &
    "      &\"Attempt to convert 2D cayley to 1D with non-singleton product values;\" &\n" &
    "      &\" got `{terms}` for `{chirality}` `{operand}`.\"\n" &
    "func `==`*(m, n: Multivector): bool {.error:\n" &
    "  \"Use approximate comparison, `=~`, or compare elements directly.\"\n" &
    ".}\n" &
    "  func normCenter*(m: Multivector): MultivectorScalars {.inline, error: \"TODO:  |⊙m\".}\n"
    ## Quote lines at `3d9696e`, from files below.
    ##   Lines are 97 to 101 of `pga/algebra.nim`, and 670, 813, 814, 877 and 878 of
    ##       `pga/cayleys.nim`.
    ##   Lines are 184 to 186 of `pga/multivectors.nim`, and 206 of `pga.nim`.
    ##   Lines hold each value in backticks, split `; got` among them, and message of no value.


func found(source: string): seq[(int, string)] =
  ## Read line and message of each report of message echo in source.
  checkEchoes("a.nim", source).mapIt((it.line, it.brief))


func fixed(source: string): string =
  ## Fix messages of source, as `koch fix` does.
  fixEchoes("a.nim", source).source


func isSettled(source: string): bool =
  ## Decide whether source reports no message echo and fixes to itself again.
  source.isSettledBy(checkEchoes("a.nim", source), fixEchoes("a.nim", source))



suite "Echoes":
  test "bare value of library message takes backticks, with no `got`":
    check FLAGS.found == @[
      (1, "message echoes each value in backticks, so empty value stays visible; got " &
        "`{int(b):b}`; expect `{int(b):b}`; help: put the value in backticks"),
    ]  # line 243 of `pga/algebra.nim`
    check FLAGS.fixed == FLAGS.replace(": {int(b):b}\"", ": `{int(b):b}`\"")
    check DIGIT.found.mapIt(it[1]).allIt(
      it.endsWith("got `{digits=}`; expect `{digits=}`; help: put the value in backticks")
    )
    check DIGIT.fixed == DIGIT.replace(" in {digits=}.", " in `{digits=}`.")
    check INVALID.fixed == INVALID.replace(" in {flags=:b}", " in `{flags=:b}`")
    for source in [FLAGS, DIGIT, INVALID]:
      check source.fixed.isSettled


  test "value that opens its claim stays for hand, backticks and all":
    check NORM.found == @[
      (2, "message states its claim before its value, so hand rewords it; got `{norm=}` " &
        "before `must be a bulk xor weight norm, not geometric norm.`; help: reword the " &
        "message, so that its claim comes before its value"),
    ]  # line 105 of `tests/suites.nim`
    check NORM.fixed == NORM
    let bare = "doAssert x, &\"{name} is empty.\"\n"
    check bare.found.len == 2  # bare value, and value that opens its claim
    check bare.fixed == "doAssert x, &\"`{name}` is empty.\"\n"
    check bare.fixed.found.len == 1  # claim stays for hand


  test "message of library that echoes each value in backticks takes no report":
    check KEPT.isSettled


  test "message is argument of each call that takes one, or value of pragma":
    for (source, wanted) in [
      ("raise newException(ValueError, &\"Bad {x}.\")\n",
        "raise newException(ValueError, &\"Bad `{x}`.\")\n"),
      ("raiseAssert &\"Bad {x}.\"\n", "raiseAssert &\"Bad `{x}`.\"\n"),
      ("quit &\"Bad {x}.\"\n", "quit &\"Bad `{x}`.\"\n"),
      ("error(&\"Bad {x}.\", node)\n", "error(&\"Bad `{x}`.\", node)\n"),
      ("warning(fmt\"Bad {x}.\")\n", "warning(fmt\"Bad `{x}`.\")\n"),
      ("doAssert(x > 0, &\"Bad {x}.\")\n", "doAssert(x > 0, &\"Bad `{x}`.\")\n"),
      ("{.error: &\"Bad {X}.\".}\n", "{.error: &\"Bad `{X}`.\".}\n"),
      ("{.fatal: \"Bad \" & X & \".\".}\n", "{.fatal: \"Bad `\" & X & \"`.\".}\n"),
      ("{.warning: &\"Bad {X}.\".}\n", "{.warning: &\"Bad `{X}`.\".}\n"),
      ("macro m(): untyped =\n  ## Make.\n  result = quote do:\n    doAssert x, &\"Bad {y}.\"\n",
        "macro m(): untyped =\n  ## Make.\n  result = quote do:\n" &
          "    doAssert x, &\"Bad `{y}`.\"\n"),
        # message that macro writes into code
    ]:
      check source.found.len == 1
      check source.fixed == wanted
    for kept in [
      "let m = &\"Count {n}.\"\n",  # no message site
      "let error = &\"Count {n}.\"\n",  # binding named as call
      "quit(1)\n",  # code, no message
      "doAssert x, message\n",  # message held by name, so no literal
      "let r = Outcome(error: \"bad \" & $x)\n",  # field named as pragma, outside pragma
      "foo(warning: \"bad \" & name)\n",  # argument named so
      CLL,  # lines 336 and 337 of `tools/cll.nim` of `ricysoho` at `441fc785`
      "try:\n  discard\nexcept OSError as error:\n  stderr.write error.msg & \"\\n\"\n",
        # binding named so
    ]:
      check kept.isSettled


  test "constant whose text is prose is part of message, and constant of one word is value":
    # Case as found (K12 of #1549): fix put whole text of `HELP` in backticks, which hold span.
    const head =
        "const CALL = \"`x`\"\nconst HELP* = \"Run `x`.\"\n" &
        "const\n  NOTE: string =\n    \"Read it.\"\n  FILE = \"a.txt\"\n  MAX = 3\n"
    for kept in [
      "quit \"Usage: x path; \" & HELP\n",
      "quit &\"Usage: x path; {HELP} {NO_TE}\"\n",
      "quit HELP & \" Read more.\"\n",
      "quit \"Run it as \" & CALL\n",  # backtick of its own
      "quit &\"{HELP} Read more.\"\n",
    ]:
      check (head & kept).isSettled
    for (source, wanted) in [
      ("quit \"No \" & FILE\n", "quit \"No `\" & FILE & \"`\"\n"),
      ("quit &\"More than {MAX}.\"\n", "quit &\"More than `{MAX}`.\"\n"),
      ("quit \"No \" & HELP.len\n", "quit \"No `\" & HELP.len & \"`\"\n"),  # value of constant
    ]:
      check (head & source).fixed == head & wanted
    check "let HELP = \"Run it.\"\nquit \"Use: \" & HELP\n".found.len == 1  # build fixes no `let`
    # Case as found by review of repairs of form: local hid constant, and its value passed.
    check (head & "proc f(HELP: string) = quit \"Use: \" & HELP\n").found.len == 1
    check "proc f() =\n  const HELP = \"Run it.\"\nquit \"Use: \" & HELP\n".found.len == 1  # local


  test "operand takes backtick at end of literal before it, and start of one after":
    check "doAssert x, \"Bad \" & name & \" here.\"\n".fixed ==
      "doAssert x, \"Bad `\" & name & \"` here.\"\n"
    check "doAssert x, \"Bad name: \" & name\n".fixed ==
      "doAssert x, \"Bad name: `\" & name & \"`\"\n"  # operand ending message ends it on value
    check "doAssert x, \"Bad `\" & name & \"` here.\"\n".isSettled
    check "doAssert x, &\"Bad {{x}} here.\"\n".isSettled  # `{{` is no value


  test "operand glued to backtick that closes span is text of message":
    check "doAssert x, \"Bad `\" & name & \"`\" & HELP\n".isSettled  # helper adds help


  test "value after `got` is rule of message value, so echo reports it not again":
    let tail = "doAssert x, &\"Bad {a}; got {b}.\"\n"
    check tail.found == @[
      (1, "message echoes each value in backticks, so empty value stays visible; got `{a}`; " &
        "expect `{a}`; help: put the value in backticks"),
    ]  # `{b}` is `checkMessages`'s
    check checkMessages("a.nim", tail).len == 1


  test "backtick that would widen held line stays, with its report":
    let wide = "doAssert x, &\"" & "w".repeat(76) & " {name}.\"\n"  # 99 runes
    check wide.found.len == 1
    check wide.fixed == wide
