## Replicate CURATOR.md duty 1 for fences of charter: each fence of Nim takes checks of Nim source.
##   Ruled as `D2 a` and `D1 a` of #1192: fence holding body of routine is marked `body`, and
##     reads inside routine.

{.experimental: "strictFuncs".}

import std/[sequtils, strutils, unittest]
import ../../../knoller/src/knoller
import ../../src/[checks, fences_charter, findings]


const  #  Hold sources of fixture, documents of charter in tree, and floor of fences read there.
  UNDOCUMENTED = "func run*() = discard"  ## Hold routine of module lacking its doc.
  BINDINGS = "  let (a_flags, b_flags) = (1, 2)"  ## Hold binding body holds and module does not.
  BODY_NAMED = "  let a = 1\n  let Bad = 2"  ## Hold body whose second binding breaks case.
  BODY_LISTED = "- Item:\n\n  ```nim body\n    let a = 1\n  let b = 2\n  ```\n"
    ## Hold body fence in item of list whose second line indents to item alone.
  INJECTED = "let Bad = 1"  ## Hold binding whose name breaks case, in module and in body alike.
  CHARTER = [
    ("CONSTITUTION.md", staticRead("../../../../CONSTITUTION.md")),
    ("STYLE.md", staticRead("../../../../STYLE.md")),
    ("CONTRIBUTOR.md", staticRead("../../../../CONTRIBUTOR.md")),
    ("EXAMPLES.md", staticRead("../../../../EXAMPLES.md")),
    ("GUIDE.md", staticRead("../../../../GUIDE.md")),
  ]
    ## Read each document of charter in tree, whose fences check reads.
  FENCES_MIN = 20
    ## Bound count of fences of Nim in charter from below, so scan reading none fails.


func fenced(text: string, mark = ""): seq[Finding] =
  ## Run check over document whose fence of Nim, under mark, opens at line 3 and holds text.
  let opening = if mark.len > 0: "```nim " & mark else: "```nim"
  checkFencesCharter("GUIDE.md", "# Guide\n\n" & opening & "\n" & text & "\n```\n")



suite "Duty 1":
  test "fault in fence of module is finding at its line in document":
    let found = fenced(UNDOCUMENTED)
    check found.mapIt(it.line) == @[4]  # duty 1
    check found[0].rule == Rule.DocMissing.id  # duty 1


  test "rule of whole module holds no fence":
    check fenced(UNDOCUMENTED).allIt(it.rule != Rule.StrictFuncs.id)  # duty 1


  test "fence marked body reads binding of body as local":
    check fenced(BINDINGS, mark = "body").len == 0  # duty 1
    check fenced(BINDINGS.strip).anyIt(it.rule == Rule.DocMissing.id)  # duty 1


  test "finding in body fence lands at its line and column of document":
    let found = fenced(BODY_NAMED, mark = "body").filterIt(it.rule == Rule.CaseName.id)
    check found.mapIt((it.line, it.column)) == @[(5, 7)]  # duty 1


  test "line of body fence indenting less than two spaces is finding at its line":
    let found = fenced(BINDINGS & "\nlet c = 3", mark = "body")
    check found.filterIt(it.rule == Check.FenceCharter.id).mapIt(it.line) == @[5]  # duty 1


  test "mark other than body is finding at fence, and fence goes unread":
    let found = fenced(UNDOCUMENTED, mark = "bdy")
    check found.mapIt(it.line) == @[3]  # duty 1
    check found[0].rule == "koch.charter-fence"  # duty 1
    check "`bdy`" in found[0].message  # duty 1


  test "line of dots alone reads as discard":
    let omitted = fenced("  var a = 1\n  ...\n  inc a", mark = "body")
    check omitted == fenced("  var a = 1\n  discard\n  inc a", mark = "body")  # duty 1
    check omitted.len == 0  # duty 1


  test "fence of other language goes unread":
    let document = "```md\n" & UNDOCUMENTED & "\n```\n\n```nimble\n" & UNDOCUMENTED & "\n```\n"
    check checkFencesCharter("GUIDE.md", document).len == 0  # duty 1


  test "fence inside item of list loses its indent, and finding takes column of document":
    let
      document = "- Item:\n\n  ```nim\n  let lowercase = 1\n  ```\n"
      found = checkFencesCharter("GUIDE.md", document).filterIt(it.rule == Rule.CaseName.id)
    check found.mapIt((it.line, it.column)) == @[(4, 7)]  # duty 1


  test "line of body fence in item of list indents two spaces past its fence":
    let found = checkFencesCharter("GUIDE.md", BODY_LISTED)
    check found.filterIt(it.rule == Check.FenceCharter.id).mapIt(it.line) == @[5]  # duty 1


  test "fence left open reads to end of document":
    let found = checkFencesCharter("GUIDE.md", "# Guide\n\n```nim\n" & UNDOCUMENTED & "\n")
    check found.mapIt(it.line) == @[4]  # duty 1


  test "each fence of Nim in charter is read":
    var count = 0
    for (path, text) in CHARTER:
      var
        lines: seq[string]
        injected: seq[int]
      for line in text.splitLines:
        lines.add line
        if not line.strip.startsWith("```nim"): continue
        let indent = line.len - line.strip(trailing = false).len
        lines.add " ".repeat(if line.strip == "```nim body": indent + 2 else: indent) & INJECTED
        injected.add lines.len
      let found = checkFencesCharter(path, lines.join("\n")).filterIt(
        it.rule == Rule.CaseName.id
      ).mapIt(it.line)
      check injected.allIt(it in found)  # duty 1
      count += injected.len
    check count >= FENCES_MIN  # duty 1
