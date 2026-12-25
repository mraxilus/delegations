## Run `Front-ends` suite: one module of shared suite, which `../suites.nim` imports in order.

{.experimental: "strictFuncs".}

import std/sequtils

import ./fixtures
import ../../tools/front_ends



suite "Front-ends":
  test "a word that one front-end alone shows is a finding, and one that core shows is none":
    # Fault: curve of frame times stood on page alone, and nothing said so.
    const names_known = ["NameHeadCurve", "NameHeadCurveLog", "NameHeadView"]
    func found(page, window: string, core = ""): seq[string] =
      ## List findings on these names alone, since each reason of real list is stale here.
      findingsFrontEnds(names_known, page, window, core).filterIt(it.startsWith("`NameHead"))
    check found("NameHeadCurve", "NameHeadCurve").len == 0
    check found("", "").len == 0
    check found("", "", "NameHeadCurve").len == 0
    check found("NameHeadCurve", "").len == 1
    check found("NameHeadCurve", "")[0].contains("on the page alone")
    check found("", "x(NameHeadView)")[0].contains("on the window alone")
    # Name that opens longer one is another word.
    check found("NameHeadCurve", "NameHeadCurveLog").len == 2


  test "a reason that no longer holds is a finding":
    # Name of real list, on both sides here, then on its own side alone.
    const name_listed = "NameDiagnosticsHeap"
    func stale(page, window: string): int =
      ## Count findings on this name.
      let found = findingsFrontEnds([name_listed], page, window, "")
      found.countIt(it.contains("lists `" & name_listed & "`"))
    check stale(name_listed, "") == 0
    check stale(name_listed, name_listed) == 1
    check stale("", "") == 1


  test "a comment shows no word":
    check withoutComments("# NameHeadView\nx = 1  # NameHeadView\n", "#") == "\nx = 1\n\n".strip(
      trailing = false
    )
    check "NameHeadView" notin withoutComments("  // NameHeadView\n", "//")
    check "NameHeadView" in withoutComments("words(NameHeadView)  # Heading.", "#")


  test "each routine that composes shown text is read, and no other":
    const source = "func tailReading*(language: Language): string =\n" &
        "func appendFrameNow*(\n  line: var openArray[char], cursor: var int\n) =\n" &
        "func partSlowest*(\n  language: Language\n): cstring =\n  let one = 1\n" &
        "func own(language: Language): string =\n" &
        "func ownMessage(language: Language): string =\n" &
        "func isTerm*(key: Wording): bool =\n"
    check routinesShown(source) == @["tailReading", "appendFrameNow", "partSlowest"]
