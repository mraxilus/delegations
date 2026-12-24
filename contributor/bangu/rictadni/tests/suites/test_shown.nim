## Hold what tag page shows against `shown.nim`, native build.
##   Tiles are verdicts reader keeps, never report read back.
##   Status of served run follows exit of child.
##   Expected tiles and statuses are written here by hand.
##   So suite checks reading rather than repeating it.
##   `tests/browser/suite_page.nim` holds same routines in page, in Chromium.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[sequtils, strutils, unittest]
when not defined(js):
  import std/osproc

import ../../app/shown
import ../../src/rictadni/tags



suite "Internal: What tag page shows":
  test "answer wrapped in words gives each gismu kept once, gloss holding backtick whole":
    let shown = toShownAnswer("The garden is big.", "Tags: {\"tags\": [" &
        "{\"gismu\": \"purdi\", \"gloss\": \"garden\"}, {\"gismu\": \"mi\", \"gloss\": \"me\"}, " &
        "{\"gismu\": \"purdi\", \"gloss\": \"again\"}, " &
        "{\"gismu\": \"barda\", \"gloss\": \"big `one`\"}]} Done.", "m")
    check shown.pairs == @[(gismu: "purdi", gloss: "garden"), (gismu: "barda", gloss: "big `one`")]
    check shown.status == "Kept 2 gismu."  # status counts tiles, never lines of report
    check not shown.is_fail
    check toCommand(NAME_DEFAULT, shown.pairs.mapIt(it.gismu)) ==
        "tagger tag notes/text.md purdi barda"  # one word per tile


  test "answer keeping no gismu shows no tile, no command, and failure":
    for answer in ["", "no object", "{\"tags\": [{\"gismu\": \"samtc\", \"gloss\": \"x\"}]}"]:
      let shown = toShownAnswer("text", answer, "")
      check shown.pairs.len == 0  # reader keeps none
      check shown.is_fail
      check toCommand(NAME_DEFAULT, shown.pairs.mapIt(it.gismu)) == ""
      check shown.report.len > 0  # report names why


  test "served run shows each gismu child printed, status by its exit":
    check toShownServed("purdi\nbarda\n", "r", 0).status == "Kept 2 gismu."
    check toShownServed("purdi\nbarda\n", "r", 0).pairs ==
        @[(gismu: "purdi", gloss: ""), (gismu: "barda", gloss: "")]  # child prints no gloss
    check toShownServed("", "r", 1).status == "No gismu of the list was kept; report says why."
    check toShownServed("", "r", 2).status ==
        "Suggester refused to run, with exit 2; report says why."
    for code in [1, 2]: check toShownServed("", "r", code).is_fail
    check toShownServed("", "r", 0).is_fail  # exit 0 with no gismu is still no tile
    check toShownServed("x\n", "report whole", 0).report == "report whole"


  test "command quotes name where shell would read it otherwise, and needs a tag":
    check toCommand("notes/plan.md", ["notci", "datnyvei"]) ==
        "tagger tag notes/plan.md notci datnyvei"  # name bare, then each tag
    check toCommand("my notes.md", ["notci"]) == "tagger tag 'my notes.md' notci"  # space splits
    check toCommand("it's", ["notci"]) == "tagger tag 'it'\\''s' notci"  # quote closed, escaped
    check toCommand("$HOME", ["notci"]) == "tagger tag '$HOME' notci"  # no expansion
    check toCommand("https://example.org/a?b=c", ["notci"]) ==
        "tagger tag 'https://example.org/a?b=c' notci"  # `?` globs
    check toCommand("notes/plan.md", newSeq[string]()) == ""  # no tag, so no command


  test "shell reads command back as words page ran, each tag of index with apostrophe among them":
    for word in ["selci'a", "mampa'u", "ka'argau"]:
      check word.readTag.is_tag  # law covers tags page can hold
      check toCommand("a", [word]) == "tagger tag a '" & word.replace("'", "'\\''") & "'"
    when defined(js): skip()  # Node of testament reaches no shell, so native run holds law whole.
    else:
      for (name, words) in {"notes/plan.md": @["selci'a", "notci"], "it's $HOME": @["ka'argau"]}:
        let
          tagger = "tagger() { printf '%s\\n' \"$@\"; }; "  # prints each word shell gives it
          (output, code) = execCmdEx(tagger & toCommand(name, words))
        check code == 0  # quotes pair, so shell parses line
        check output.splitLines == @["tag", name] & words & @[""]  # each word whole, in order


  test "span of object runs from first `{` to last `}`, else answer whole":
    check spanObject("a {b} c {d} e") == "{b} c {d}"
    check spanObject("none") == "none"
    check spanObject("{ open") == "{"
