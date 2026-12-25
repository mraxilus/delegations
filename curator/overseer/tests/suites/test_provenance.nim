## Replicate Article VIII.6 and provenance guide: header table and rules stamp.

{.experimental: "strictFuncs".}

import std/[sequtils, sets, strutils, tables, unittest]
import ../../src/[findings, provenance]
import ./fixtures



suite "Article VIII":
  test "VIII.6 stamp is deterministic, sensitive and CR-blind":
    check stamp(["a", "b"]) == stamp(["a", "b"])  # same input, same stamp
    check stamp(["a", "b"]).len == 16 and stamp(["a", "b"]).allCharsInSet(HexDigits)  # 16 hex
    check stamp(["a", "b"]) != stamp(["a", "c"])  # one byte changes stamp
    check stamp(["a", "b"]) != stamp(["b", "a"])  # order matters
    check stamp(["ab", ""]) != stamp(["a", "b"])  # boundary matters
    check stamp(["x\r\ny"]) == stamp(["x\ny"])  # CRLF checkout stamps same
    check stamp(["x\r\ny"]).allCharsInSet({'0' .. '9', 'a' .. 'f'})  # lowercase


  test "VIII.6 header fields parse from first table":
    let fields = textProvenance("deadbeefdeadbeef").fieldsHeader
    check fields.len == 6 and fields["Rules"] == "deadbeefdeadbeef"  # six rows read
    check "# x\n\n| Other | Table |\n|---|---|\n| a | b |\n".fieldsHeader.len == 0  # header row


  test "VIII.6 missing field, bad date, stale stamp":
    let good = textProvenance("deadbeefdeadbeef")
    check checkProvenance("p", good, "deadbeefdeadbeef").len == 0  # complete header passes
    check checkProvenance("p", "# x\n\nprose\n", "s").mapIt(it.brief) ==
      @["header table `| Field | Value |` missing or empty"]  # no table
    check checkProvenance("p", "# x\n\nprose\n", "s").anyIt(it.rule == "koch.provenance-header")
    let unreviewed = good.replace("| Review | **Unreviewed.** |\n", "")
    check checkProvenance("p", unreviewed, "deadbeefdeadbeef").mapIt(it.brief) ==
      @["header lacks field; got `Review`"]  # review row required
    check checkProvenance("p", good.replace("2026-01-01", "1 Jan 2026"), "deadbeefdeadbeef")
      .mapIt(it.brief) == @["date must be `YYYY-MM-DD`; got `1 Jan 2026`"]  # ISO date
    let stale = checkProvenance("p", good, "0000000000000000")
    check stale.len == 1 and stale[0].brief.endsWith(
      "got `deadbeefdeadbeef`; expect `0000000000000000`; help: re-audit project, then set row " &
        "to stamp expected",
    )  # stale
    check "`0000000000000000`" in stale[0].brief  # expected stamp named
    check stale[0].is_propagation  # curator's in any project, never held
    check stale[0].rule == "koch.stale-stamp"
    check not checkProvenance("p", unreviewed, "deadbeefdeadbeef")[0].is_propagation  # project's


  test "VIII.6 Rules row is rewritten in place, padding and neighbours kept":
    let
      old = textProvenance("deadbeefdeadbeef")
      written = old.rewriteRowRules("0123456789abcdef")
    check written.fieldsHeader["Rules"] == "0123456789abcdef"  # row carries new stamp
    check written.replace("0123456789abcdef", "deadbeefdeadbeef") == old  # nothing else moved
    check written.rewriteRowRules("0123456789abcdef") == written  # idempotent
    let padded = "| Field  | Value |\n|--------|-------|\n| Rules  | deadbeefdeadbeef |\n"
    check padded.rewriteRowRules("0123456789abcdef") ==
      "| Field  | Value |\n|--------|-------|\n| Rules  | 0123456789abcdef |\n"  # padding kept
    check "# x\n\nprose\n".rewriteRowRules("0123456789abcdef") == "# x\n\nprose\n"  # no row
    check "| Rules | a |\n| Rules | b |\n".rewriteRowRules("c") ==
      "| Rules | c |\n| Rules | b |\n"  # first row only, as fieldsHeader reads first


  test "VIII.6 ISO date grammar":
    check "2026-09-05".isDateIso and not "2026-9-5".isDateIso  # zero-padded
    check not "2026/09/05".isDateIso and not "".isDateIso  # separators


  test "VIII.6 claim citing test is checked to cite real one":
    let present = ["p/tests/tfoo.nim", "p/tests/tbar.nim"].toHashSet
    check citations("Verified by `tfoo.nim`: two rows pass.\n") == @[(1, "tfoo.nim")]
    check citations("Verified by `atlas changed` exiting zero.").len == 0  # command, not file
    check citations("Nothing cited here.").len == 0

    check checkCitations("p/PROVENANCE.md", "Verified by `tfoo.nim`.", "p/tests/", present).len == 0
    let found = checkCitations("p/PROVENANCE.md", "Verified by `tgone.nim`.", "p/tests/", present)
    check found.len == 1
    check found[0].path == "p/PROVENANCE.md"
    check found[0].brief.endsWith(
      "got `tgone.nim`; help: write verification that can be repeated, or name tool and date " &
        "instead; test of other project takes its path from root",
    )  # Article IV.4 echoes value
    check found.anyIt(it.rule == "koch.cited-test")

    # Citation naming another project's test does not resolve here.
    check checkCitations(
      "p/PROVENANCE.md",
      "Verified by `tlaws.nim`.",
      "p/tests/",
      ["q/tests/tlaws.nim"].toHashSet,
    ).len == 1


  test "VIII.6 claim cites each test of its list, and each stands in tests, suites or at path":
    # Case as found in `curator/knower/PROVENANCE.md` at `3eb7fcc`: only first test of list read.
    #   So two tests of overseer stood under names that resolve nowhere (#1549, fault 8).
    let
      listed = "- Verified by `suites/test_claims_map.nim`, `suites/test_claims_scores.nim`,\n" &
        "  `suites/test_claims_log.nim`, and `test_findings_log.nim` and `test_hooks.nim` " &
        "of overseer."
      own = ["test_claims_map.nim", "test_claims_scores.nim", "test_claims_log.nim"]
      paths = (own.mapIt("p/tests/suites/" & it) & "q/tests/suites/test_hooks.nim").toHashSet
      found = checkCitations("p/PROVENANCE.md", listed, "p/tests/", paths)
    check citations(listed).mapIt(it.line) == @[1, 1, 2, 2, 2]
    check found.mapIt((it.line, it.message)) == @[
      (2, "Claim cites test that is absent; got `test_findings_log.nim`."),
      (2, "Claim cites test that is absent; got `test_hooks.nim`."),
    ]
    for name in [
      "test_claims_map.nim", "suites/test_claims_map.nim", "q/tests/suites/test_hooks.nim"
    ]:
      check checkCitations(
        "p/PROVENANCE.md", "Verified by `" & name & "`.", "p/tests/", paths
      ).len == 0  # bare name of suite, path in tests, and path from root

    # Domain: each join of two tests, each end of list, and each break of line after opening.
    for join in [
      ", ", " and ", ", and by ", " and by the suites ", " here, and by\n  ", " too, and by ", "\n"
    ]:
      check citations("Verified by `a.nim`" & join & "`b.nim`.").mapIt(it.name) ==
        @["a.nim", "b.nim"]
    for stop in [". ", " of overseer, ", " (`x`), ", ": ", " over ", "; ", "\n\n"]:
      check citations("Verified by `a.nim`" & stop & "`b.nim`.").mapIt(it.name) == @["a.nim"]
    for gap in [". ", "\n\n- ", " of overseer, "]:  # each claim of record, and never first alone
      check citations("Verified by `a.nim`" & gap & "Verified by `b.nim`.").mapIt(it.name) ==
        @["a.nim", "b.nim"]
    for opening in [
      "Verified by\n", "verified by the suite ", "Verified by both ", "Verified\n  by "
    ]:
      check citations(opening & "`a.nim`").mapIt(it.name) == @["a.nim"]
    for text in [
      "Verified by", "Verified by `a.nim", "Verified by hand", "Verified by `", "Verified",
      "The verified `a.nim` stands.", "Verified byte `a.nim`.",
    ]:
      check citations(text).len == 0  # open span, end of text, and word that opens no claim


  test "VIII.6 path from root passes for test alone, so citation moved to source file reports one":
    # Domain: source file, script of tests, and file named as test outside `tests/`, all present.
    let
      absent = ["q/src/x.nim", "koch.nim", "q/tests/suites/stubs.nim", "q/src/test_x.nim"]
      present = ["q/tests/test_x.nim", "q/tests/suites/test_x.nim"]
      paths = (absent.toSeq & present.toSeq).toHashSet
    for name in absent:
      check checkCitations(
        "p/PROVENANCE.md", "Verified by `" & name & "`.", "p/tests/", paths
      ).len == 1
    for name in present:
      check checkCitations(
        "p/PROVENANCE.md", "Verified by `" & name & "`.", "p/tests/", paths
      ).len == 0
