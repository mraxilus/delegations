## Replicate gated-language rule of `justification.nim` header and CONTRIBUTOR.md Language.

{.experimental: "strictFuncs".}

import std/unittest
import ../../src/[comments, justification, kinds]


const  #  Hold gated file that argues for itself, and same file that argues nothing.
  REASON = "// Wire WebGL; " & MARKER & " browser host runs JavaScript only.\nexport {};\n"
    ## Hold gated file arguing for itself on its first line.
  SILENT = "// Wire WebGL and pointer events.\nexport {};\n"
    ## Hold same file saying nothing about why it is not Nim.


func ts(): RuleKind =
  ## Read rule of gated kind tests drive.
  Kind.TypeScript.rule



suite "Justification":
  test "gated kind without marker in header is finding at line one":
    let found = checkJustification("p/src/glue.ts", SILENT, ts())
    check found.len == 1
    check found[0].path == "p/src/glue.ts"
    check found[0].line == 1  # header is where reader looks
    check checkJustification("p/src/glue.ts", REASON, ts()).len == 0  # argued


  test "every gated kind is held to same rule, and ungated kinds to none":
    let shim = "// Flatten overload set; " & MARKER & " importcpp cannot bind defaults.\n"
    check checkJustification("p/src/shim.cpp", shim, Kind.Cpp.rule).len == 0
    check checkJustification("p/src/shim.cpp", "// Flatten overloads.\n", Kind.Cpp.rule).len == 1
    check checkJustification("p/src/shim.cpp", "// Flatten overloads.\n", Kind.Cpp.rule)[0].rule ==
      "koch.language-justification"
    # Ungated kind carrying no marker passes, since nothing gates it.
    check checkJustification("p/src/main.nim", "## Run program.\n", Kind.Nim.rule).len == 0


  test "header is opening comment run, so guard above it and blank line inside it survive":
    let guarded = "#pragma once\n// Bind panels; " & MARKER & " no import expresses them.\n"
    check checkJustification("p/src/panels.hpp", guarded, Kind.Cpp.rule).len == 0
    let spaced = "/*\n * Bind panels.\n *\n * Kept small; " & MARKER & " C++ owns layout.\n */\n"
    check checkJustification("p/src/panels.hpp", spaced, Kind.Cpp.rule).len == 0


  test "marker below header does not satisfy gate":
    # Argument buried in body is argument reader never meets, so run ends before it.
    let buried = "// Wire WebGL.\nexport {};\n\n\n// Kept here; " & MARKER & " host is node.\n"
    check checkJustification("p/src/glue.ts", buried, ts()).len == 1
    check header(comments(buried, Syntax.TypeScript)) == "Wire WebGL."  # run stops at code


  test "file without comments at all is finding, never crash":
    check checkJustification("p/src/glue.ts", "export {};\n", ts()).len == 1
    check header(newSeq[Comment]()).len == 0  # empty file names empty header
