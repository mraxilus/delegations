## Hold number of each act of coordinator to rule of #1525D30, over messages it gave before.
##   New act takes lowest free number above each number given that day, and open act keeps its own.

{.experimental: "strictFuncs".}

import std/[json, random, sequtils, strutils, unittest]
import ../../src/[acts, findings, hooks]


const
  THREAD = "https://claude.ai/code/session_01A"  ## Hold address of thread of delegate.
  COUNT_DAYS = 200  ## Count days of random run, each with several messages.
  SEED = 1_525  ## Fix order of random run.


func acts(pairs: varargs[(int, string)]): seq[Act] =
  ## Read each pair of number and name as act.
  pairs.mapIt(Act(number: it[0], name: it[1]))


func given(day: string; acts: seq[Act]; is_whole = false): Given =
  ## Compose table of acts given on day.
  Given(day: day, is_whole: is_whole, acts: acts)


suite "Internal: Acts":
  test "example of ruling: numbers of day rise past open act, and start low on next day":
    # Table of #1525D30: C1 and C14 are open from day before.
    var open: ActsOpen
    check open.take(given("2026-12-23", acts((1, "#1"), (14, "#14")), true)).len == 0
    check open.numbersNext("2026-12-23", 1) == @[15]
    check open.numbersNext("2026-12-24", 13) == (2..13).toSeq & @[15]
    check open.take(given("2026-12-24", acts((2, "#2"), (3, "#3")))).len == 0

    # C1 finishes, so it stays used that day and is free on next one.
    check open.take(given("2026-12-24", acts((2, "#2"), (3, "#3"), (14, "#14")), true)).len == 0
    check open.numbersNext("2026-12-24", 1) == @[4]
    check open.numbersNext("2026-12-25", 3) == @[1, 4, 5]


  test "each number that rule gives otherwise is finding, and names what rule gives":
    # Domain: new act too low, too high and on open number; act that moves; number of two acts.
    func opened(): ActsOpen =
      ## Read state with C54 and C61 open, and C69 highest of day.
      discard result.take(given("2026-12-24", acts((54, "#1692"), (61, "#1525D30"), (69, "#9"))))
      discard result.take(given("2026-12-24", acts((54, "#1692"), (61, "#1525D30")), true))

    for (pair, said) in [
      ((70, "#7"), ""),
      ((71, "#7"), "lowest free number above each number given that day (COORDINATOR.md, Give " &
        "what waits); got `C71` against `C70` for `#7`"),
      ((55, "#7"), "got `C55` against `C70` for `#7`"),
      ((69, "#7"), "got `C69` against `C70` for `#7`"),  # finished today, so not free today
      ((61, "#7"), "One number names one act (COORDINATOR.md, Give what waits); got `C61` for " &
        "`#1525D30` and `#7`"),
      ((70, "#1692"), "Open act keeps its number (COORDINATOR.md, Give what waits); got `C70` " &
        "against `C54` for `#1692`"),
      ((54, "#1692"), ""),
      ((54, ""), ""),  # cell with no name is told by its number
      ((70, ""), ""),
      ((0, "#1692"), ""),  # item put off, whose cell gives no number
    ]:
      checkpoint $pair
      var open = opened()
      let found = open.take(given("2026-12-24", acts(pair)))
      check found.len == ord(said.len > 0)
      check said.len == 0 or (said in found[0].message and found[0].rule == "koch.act-number")

    # New acts read in order of numbers, and number that one table gives twice is finding.
    var open = opened()
    check open.take(given("2026-12-24", acts((71, "#8"), (70, "#7"), (54, "#1692")))).len == 0
    check open.take(given("2026-12-24", acts((72, "#10"), (72, "#11")))).len == 1
    let twice = open.take(given("2026-12-24", acts((73, ""), (73, ""))))
    check twice.len == 1
    check twice[0].message.endsWith("got `C73` for act with no name and act with no name.")


  test "table of sign-off closes each act that it leaves out, but for item put off":
    var open: ActsOpen
    discard open.take(given("2026-12-24", acts((1, "#1"), (2, "#2"), (3, "#3"))))
    check open.take(given("2026-12-24", acts((2, "#2"), (0, "#3")), true)).len == 0
    check open.numbersNext("2026-12-25", 3) == @[1, 4, 5]
    check open.take(given("2026-12-25", acts((3, "#3")))).len == 0  # put off keeps its number
    check open.take(given("2026-12-25", newSeq[Act](), true)).len == 0
    check open.numbersNext("2026-12-25", 1) == @[1]

    # Number of item put off can come from message that transcript lacks, so it is no new one.
    let off = Act(number: 4, is_put_off: true)
    check open.take(given("2026-12-25", @[off], true)).len == 0
    check open.numbersNext("2026-12-25", 4) == @[1, 2, 3, 5]
    check open.take(given("2026-12-25", @[off, Act(number: 1, name: "#8")], true)).len == 0


  test "line of numbers names next ones, highest one and each open act":
    var open: ActsOpen
    check open.lineActs("2026-12-24") == ""  # no table yet
    check open.take(given("2026-12-23", acts((0, "#9")), true)).len == 0
    check open.lineActs("2026-12-24") == ""  # and no number yet
    check open.take(given("2026-12-24", acts((2, "#1692"), (4, ""), (5, "#1525D30")))).len == 0
      # First number stands as it is, since numbers of earlier conversation are unread.
    check open.lineActs("2026-12-24") == "Next new acts of 2026-12-24 (UTC) take `C6`, `C7`, " &
      "`C8`, `C9`, `C10`; highest given that day: `C5`; open acts: `C2` #1692, `C4`, `C5` " &
      "#1525D30 (COORDINATOR.md, Give what waits)."
    check "take `C1`, `C3`, `C6`, `C7`, `C8`; highest given that day: none" in
      open.lineActs("2026-12-25")
    discard open.take(given("2026-12-25", newSeq[Act](), true))
    check "open acts: none" in open.lineActs("2026-12-25")


  test "coordinator that copies each number draws no finding, over random days":
    # Law: numbers of day rise, no two open acts share one, and rule accepts what it gives.
    var
      open: ActsOpen
      generator = initRand(SEED)
      waiting: seq[Act]
      count_named = 0
      count_given = 0
    for d in 1..COUNT_DAYS:
      let day = "day-" & align($d, 5, '0')
      var highest = 0
      for _ in 1..generator.rand(1..4):
        waiting.keepItIf(generator.rand(1.0) < 0.6)  # Some acts finished since last sign-off.
        check open.take(given(day, waiting, true)).len == 0
        let count = generator.rand(1..6)
        if d == 1 and count_given == 0: discard  # First table judges no number.
        for number in open.numbersNext(day, count):
          check number > highest and waiting.allIt(it.number != number)
          highest = number
          inc count_named
          waiting.add Act(number: number, name: "#" & $count_named)
        var shown = waiting
        generator.shuffle(shown)
        check open.take(given(day, shown)).len == 0
        count_given += count
    check count_given > COUNT_DAYS * 5  # floor of new acts


  test "tables of transcript give numbers of prompt, and stop logs number that they refuse":
    # Domain: table of what waits, sign-off, table that tool read, and entry of person.
    proc entry(kind, day, text: string): string =
      ## Compose line of transcript of kind that holds text.
      $(%*{"type": kind, "timestamp": day & "T12:00:00.000Z", "origin": {"kind": "human"},
        "message": {"content": [{"type": "text", "text": text}]}}) & "\n"
    func table(rows: varargs[(string, string)]): string =
      ## Compose message of what waits, with row for each number and act.
      "## 1 of 1 · Ronri\n\n| # | Delegate | Act | What follows |\n| --- | --- | --- | --- |\n" &
        rows.mapIt("| " & it[0] & " | [ronri](" & THREAD & ") | " & it[1] & " | It ships. |")
          .join("\n") & "\n"
    func signoff(rows: varargs[(string, string)]): string =
      ## Compose sign-off whose table lists each act that waits.
      result = "## Sign-off\n"
      if rows.len == 0: return
      result.add "\n**Waits on you**\n\n| # | Delegate | You do | Since (UTC) |\n" &
        "| --- | --- | --- | --- |\n" &
        rows.mapIt("| " & it[0] & " | [ronri](" & THREAD & ") | " & it[1] & " | 11:06 |")
          .join("\n") & "\n"

    let
      merge = "Merge [the letter (#1692)](https://github.com/o/r/pull/1692)"
      decide = "Decide [#1525D30](https://github.com/o/r/issues/1525#issuecomment-1)"
      before = entry("assistant", "2026-12-23", table(("58", merge), ("C61", decide))) &
        entry("user", "2026-12-23", table(("C99", "Merge #5"))) &
        entry("assistant", "2026-12-23", signoff(("C58", merge), ("Put off", decide)))
      put_off = entry("assistant", "2026-12-24",
        signoff(("C58", merge), ("Put off", "C14: [it](x)")))
    check before.contextActs("2026-12-24")
      .startsWith("Next new acts of 2026-12-24 (UTC) take `C1`, ")
    check "open acts: `C58` #1692, `C61` #1525D30 (" in before.contextActs("2026-12-24")
    check "take `C62`, " in before.contextActs("2026-12-23")
    check "open acts: none" in
      (before & entry("assistant", "2026-12-24", signoff())).contextActs("2026-12-24")
    check "open acts: `C14`, `C58` #1692 (" in (before & put_off).contextActs("2026-12-24")
    check "take `C59`, " in entry("assistant", "2026-12-24", table(("58", merge)))
      .contextActs("2026-12-24")  # number of message before row 47 has no letter
    check "".contextActs("2026-12-24") == ""
    check entry("assistant", "2026-12-24", "I read.").contextActs("2026-12-24") == ""

    # Stop judges tables of this turn alone, against each table before it.
    for (text, count) in [
      (table(("C1", "Merge #7"), ("C58", merge)), 0),
      (table(("C2", "Merge #7")), 1),
      (table(("C58", "Merge #7")), 1),
      (table(("C62", merge)), 1),
      (table(("C1", "Merge #7"), ("C14", "Name the package (put off)")), 0),
      (table(("C1", "Merge #7"), ("C14", "Name the package")), 1),
      (table(("C1", "Merge #7")) & "\n" & signoff(("C1", "Merge #7"), ("C58", merge)), 0),
    ]:
      checkpoint text
      let turn = (before & entry("assistant", "2026-12-23", table(("C80", "Merge #6"))) &
        entry("user", "2026-12-24", "Go on.") & entry("assistant", "2026-12-24", text))
        .parseTurn(is_coordinator = true)
      check turn.checkActsNumbered.len == count
    check before.parseTurn.givens.len == 0  # other role numbers no act
