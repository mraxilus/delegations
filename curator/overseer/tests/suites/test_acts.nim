## Hold number of each act of coordinator to rule of #1525D30, over messages it gave before.
##   New step takes lowest free number above each number given that day, and open act keeps its own.
##   Act that Architect puts off takes number from C900 up instead (row 63 of #1525).

{.experimental: "strictFuncs".}

import std/[json, random, sequtils, strutils, unittest]
import ../../src/[acts, findings, hooks]


const
  THREAD = "https://claude.ai/code/session_01A"  ## Hold address of thread of delegate.
  COUNT_DAYS = 200  ## Count days of random run, each with several messages.
  SEED = 1_525  ## Fix order of random run.


func act(number: int; name: string; verb = "merge"; links: seq[string] = @[]): Act =
  ## Compose act of number, whose cell gives verb, name where any, and links.
  Act(number: number, verb: verb, links: links, names: (if name.len > 0: @[name] else: @[]),
    text: (verb & " " & name).strip)


func acts(pairs: varargs[(int, string)]): seq[Act] =
  ## Read each pair of number and name as act to merge.
  pairs.mapIt(act(it[0], it[1]))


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

    # Case as review of #1898 ran it: act of day before finishes past highest number of day.
    check open.take(given("2026-12-24", acts((2, "#2"), (3, "#3")), true)).len == 0
    check open.numbersNext("2026-12-24", 11)[^2 .. ^1] == @[13, 15]
    check open.numbersNext("2026-12-25", 13)[^2 .. ^1] == @[14, 15]


  test "each number that rule gives otherwise is finding, and names what rule gives":
    # Domain: new act too low, too high and on open number; act that moves; number of two acts.
    func opened(): ActsOpen =
      ## Read state with C54 and C61 open, C69 highest of day, on second day of conversation.
      discard result.take(given("2026-12-23", acts((54, "#1692"), (61, "#1525D30")), true))
      for number in 1..69:  # Each act of day but two finished before next one came.
        if number notin [54, 61]:
          discard result.take(given("2026-12-24", acts((number, "#" & $(900 + number)))))
      discard result.take(given("2026-12-24", acts((54, "#1692"), (61, "#1525D30")), true))

    for (row, said) in [
      (act(70, "#7"), ""),
      (act(71, "#7"), "New step takes lowest free number above each number given that day " &
        "(COORDINATOR.md, Give what waits); got `C71` against `C70` for `#7`"),
      (act(55, "#7"), "got `C55` against `C70` for `#7`"),
      (act(69, "#7"), "got `C69` against `C70` for `#7`"),  # finished today, so not free today
      (act(61, "#7"), "One number names one step (COORDINATOR.md, Give what waits); got `C61` " &
        "for `#1525D30` and `#7`"),
      (act(70, "#1692"), "Open step keeps its number (COORDINATOR.md, Give what waits); got " &
        "`C70` against `C54` for `#1692`"),
      (act(54, "#1692"), ""),
      (act(54, "#1692", "ship"), ""),  # number tells act, so its words may change
      (act(54, ""), ""),
      (act(61, "#1525"), ""),  # decision named by its issue alone
      (act(70, "#1692", "answer"), ""),  # other act on issue of open one
      (act(70, ""), ""),
      (act(0, "#1692"), ""),  # row whose cell gives no number
    ]:
      checkpoint $row
      var open = opened()
      let found = open.take(given("2026-12-24", @[row]))
      check found.len == ord(said.len > 0)
      check said.len == 0 or (said in found[0].message and found[0].rule == "koch.act-number")

    # New acts read in order of numbers, and number that one table gives twice is finding.
    var open = opened()
    check open.take(given("2026-12-24", acts((71, "#8"), (70, "#7"), (54, "#1692")))).len == 0
    check open.take(given("2026-12-24", acts((72, "#10"), (72, "#10")))).len == 1
    check open.take(given("2026-12-24", acts((54, ""), (54, "#1692")))).len == 1
    check open.take(given("2026-12-24", acts((54, "#1692"), (54, "")))).len == 1

    # Number too low leaves count of day as it was, and act that moved holds its new number.
    check open.take(given("2026-12-24", acts((9, "#12")))).len == 1
    check open.numbersNext("2026-12-24", 1) == @[73]
    check open.take(given("2026-12-24", acts((75, "#1692")))).len == 1
    check open.take(given("2026-12-24", acts((75, "#1692")), true)).len == 0
    check open.numbersNext("2026-12-25", 75)[^1] == 76  # C54 is free, and C75 is not


  test "two open acts on one issue stay apart, and link tells act that names no issue":
    # Cases as review of #1692 ran them: second act read as first one that moved.
    let
      read = act(2, "#1525", "read", @["https://x/a"])
      record = act(3, "#1525", "record")
      passage = act(4, "", "read", @["https://x/passage"])
    var open: ActsOpen
    discard open.take(given("2026-12-23", acts((1, "#6")), true))
    check open.take(given("2026-12-24", @[read])).len == 0
    check open.take(given("2026-12-24", @[record])).len == 0
    check open.take(given("2026-12-24", @[passage])).len == 0
    check open.take(given("2026-12-24", acts((1, "#6")) & @[read, record, passage], true)).len == 0
    check open.numbersNext("2026-12-25", 2) == @[5, 6]

    # Act takes name that later row gives, and row with none leaves it.
    var named = open
    check named.take(given("2026-12-24", @[act(4, "#8", "read")])).len == 0
    check named.take(given("2026-12-24", @[act(4, "")])).len == 0
    check "`C4` #8" in named.lineActs("2026-12-24")

    # Same verb and same links under other number is act that moved.
    for (row, count) in [
      (act(5, "", "read", @["https://x/passage"]), 1),
      (act(5, "", "read", @["https://x/other"]), 0),
      (act(5, "#1525", "read", @["https://x/b"]), 0),
      (act(5, "#1525", "record"), 1),
      (act(4, "#7", "merge", @["https://x/7"]), 1),  # number of passage for other act
      (act(1, "#5", "after"), 1),
      (Act(number: 1, verb: "after", names: @["#5", "#6"]), 0),  # same act, in other words
    ]:
      checkpoint $row
      var tried = open
      check tried.take(given("2026-12-24", @[row])).len == count


  test "first day of conversation judges no new number, since handover holds those before it":
    # Case as review of #1692 ran it: C70 of handover drew finding against C59.
    var open: ActsOpen
    check open.take(given("2026-12-24", acts((58, "#1")), true)).len == 0
    check open.lineActs("2026-12-24").endsWith("This conversation began that day, so take " &
      "higher numbers where handover gives them (COORDINATOR.md, How many coordinators).")
    check open.take(given("2026-12-24", acts((70, "#2")))).len == 0
    check open.numbersNext("2026-12-24", 1) == @[71]
    check open.take(given("2026-12-24", acts((71, "#2")))).len == 1  # act that moved is judged
    check open.take(given("2026-12-25", acts((2, "#3")))).len == 1
    check "began that day" notin open.lineActs("2026-12-25")


  test "act put off takes lowest number from C900 up, and act taken up again takes one of day":
    # Rule of row 63 of #1525, over its own table: C2, C14 and C62 become C900, C901 and C902.
    let day = "2026-12-26"
    func opened(): ActsOpen =
      ## Read state on second day of conversation: three acts open, and C20 highest of day.
      let waiting = acts((2, "#1405"), (14, "#1525"), (62, "#919"))
      discard result.take(given("2026-12-25", waiting, true))
      for number in (1..20).toSeq.filterIt(it notin [2, 14]):
        discard result.take(given("2026-12-26", acts((number, "#" & $(700 + number)))))
      discard result.take(given("2026-12-26", waiting, true))
    func off(number: int; name: string): Act =
      ## Compose act whose cell ends with `(put off)`.
      result = act(number, name)
      result.has_suffix = true
    var open = opened()
    check open.numbersNext(day, 3, is_off = true) == @[900, 901, 902]
    check open.take(given(day, @[off(900, "#1405"), off(901, "#1525"), off(902, "#919")], true))
      .len == 0
    check open.numbersNext(day, 2, is_off = true) == @[903, 904]
    check open.numbersNext(day, 2) == @[21, 22]  # act put off raises no count of day

    # It keeps its number over midnight, and number of one that finished is free at once.
    let left = @[act(900, "#1405"), act(902, "#919")]  # number alone tells it, with no suffix
    check open.take(given("2026-12-27", left, true)).len == 0
    check open.numbersNext("2026-12-27", 3, is_off = true) == @[901, 903, 904]
    check open.numbersNext("2026-12-27", 2) == @[1, 2]

    # Each move across C900 is right at one number alone, and each move inside range is finding.
    const
      rule_off = "Step put off takes lowest number from `C900` up that no open step holds " &
        "(COORDINATOR.md, Give what waits); got "
      rule_new = "New step takes lowest free number above each number given that day " &
        "(COORDINATOR.md, Give what waits); got "
      rule_kept = "Open step keeps its number (COORDINATOR.md, Give what waits); got "
    for (row, next, said) in [
      (act(1, "#919"), 2, ""),  # taken up again
      (act(5, "#919"), 6, rule_new & "`C5` against `C1` for `#919`"),
      (off(1, "#919"), 2, rule_off & "`C1` against `C901` for `#919`"),  # suffix denies number
      (act(901, "#919"), 1, rule_kept & "`C901` against `C902` for `#919`"),
      (off(903, "#919"), 1, rule_kept & "`C903` against `C902` for `#919`"),
      (off(901, "#7"), 1, ""),  # new act that is put off at once
      (act(901, "#7"), 1, ""),
      (off(903, "#7"), 1, rule_off & "`C903` against `C901` for `#7`"),
      (off(899, "#7"), 1, rule_off & "`C899` against `C901` for `#7`"),
      (off(902, "#7"), 1, "got `C902` for `#919` and `#7`"),
    ]:
      checkpoint $row
      var tried = open
      let found = tried.take(given("2026-12-27", @[row]))
      check found.len == ord(said.len > 0)
      check said.len == 0 or said in found[0].message
      check tried.numbersNext("2026-12-27", 1) == @[next]
      let has_left = row.names == @["#919"]  # So C902 is free at once, and act stands once.
      check (902 in tried.numbersNext("2026-12-27", 3, is_off = true)) == has_left

    # Cases as review of #1898 ran them: one table takes up one act and puts off other one, so
    #   number that `prompt` printed is right, and number that this table frees is not.
    for is_whole in [false, true]:
      var tried = open
      check tried.take(given("2026-12-27", @[act(1, "#1405"), act(902, "#919")], is_whole))
        .len == 0
      check tried.numbersNext("2026-12-27", 2, is_off = true) == @[900, 901]
      tried = open
      check tried.take(given("2026-12-27",
        @[act(1, "#1405"), off(901, "#7"), act(902, "#919")], is_whole)).len == 0
      tried = open
      check tried.take(given("2026-12-27",
        @[act(1, "#1405"), off(900, "#7"), act(902, "#919")], is_whole)).len == 1

    # Number that act put off leaves stays used that day, so it names no other act.
    var left_free = opened()
    check left_free.take(given("2026-12-27", @[off(900, "#1405")])).len == 0
    check left_free.numbersNext("2026-12-27", 3) == @[1, 3, 4]
    check left_free.numbersNext("2026-12-28", 3) == @[1, 2, 3]

    # Act that names nothing moves by its text.
    var bare: ActsOpen
    discard bare.take(given("2026-12-26", acts((1, "")), true))
    check bare.take(given("2026-12-27", @[off(900, "")])).len == 0
    check "open steps: `C900` merge (" in bare.lineActs("2026-12-27")

    # Act that keeps number of day once it is put off is finding, on first day too.
    var kept = opened()
    check kept.take(given(day, @[off(14, "#1525")]))[0].message ==
      rule_off & "`C14` against `C900` for `#1525`."
    check kept.take(given(day, @[off(900, "#1525")])).len == 0
    var first: ActsOpen
    check first.take(given(day, @[off(14, "#1525"), act(3, "#8")])).len == 1
    check first.take(given(day, @[off(905, "#9")])).len == 0  # handover can hold those below it


  test "table of sign-off closes each act that it leaves out, but for one row names":
    var open: ActsOpen
    discard open.take(given("2026-12-24", acts((1, "#1"), (2, "#2"), (3, "#3"), (4, ""))))
    check open.take(given("2026-12-24", acts((2, "#2"), (0, "#3"), (0, "")), true)).len == 0
    check open.numbersNext("2026-12-25", 3) == @[1, 4, 5]  # C4 names nothing, so its row tells none
    check open.take(given("2026-12-25", acts((3, "#3")))).len == 0  # act named there stays open
    check open.take(given("2026-12-25", newSeq[Act](), true)).len == 0
    check open.numbersNext("2026-12-25", 1) == @[1]


  test "line of numbers names next ones, highest one and each open act":
    var open: ActsOpen
    check open.lineActs("2026-12-24") == ""  # no table yet
    check open.take(given("2026-12-22", acts((0, "#9")), true)).len == 0
    check open.lineActs("2026-12-24") == ""  # and no number yet
    let rows = acts((2, "#1692"), (4, ""), (5, "#1525D30"), (901, "#919"))
    check open.take(given("2026-12-23", rows)).len == 0  # first day judges none
    check open.take(given("2026-12-24", rows & acts((1, "#8")))).len == 0
    check open.lineActs("2026-12-24") == "Next new steps of 2026-12-24 (UTC) take `C3`, `C6`, " &
      "`C7`, `C8`, `C9`, `C10`, `C11`, `C12`, `C13`, `C14`; steps put off take `C900`, `C902`, " &
      "`C903`; highest given that day: `C1`; open steps: `C1` #8, `C2` #1692, `C4` merge, `C5` " &
      "#1525D30, `C901` #919 (COORDINATOR.md, Give what waits)."
    check "take `C3`, `C6`, `C7`, " in open.lineActs("2026-12-25")
    check "highest given that day: none" in open.lineActs("2026-12-25")
    discard open.take(given("2026-12-25", newSeq[Act](), true))
    check "open steps: none" in open.lineActs("2026-12-25")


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
        for number in open.numbersNext(day, count):
          check number > highest and waiting.allIt(it.number != number)
          highest = number
          inc count_named
          waiting.add act(number, "#" & $(count_named mod 40), ["merge", "read"][count_named mod 2])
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
      "## 1 of 1 · Ronri\n\n| # | Delegate | You do | What follows |\n| --- | --- | --- | --- |\n" &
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
          # Messages before row 63 of #1525 gave act put off so, and it stays open.
      put_off = entry("assistant", "2026-12-24", signoff(("C58", merge), ("C900", decide)))
    check before.contextActs("2026-12-24")
      .startsWith("Next new steps of 2026-12-24 (UTC) take `C1`, ")
    check "open steps: `C58` #1692, `C61` #1525D30 (" in before.contextActs("2026-12-24")
    check "take `C62`, " in before.contextActs("2026-12-23")
    check "open steps: none" in
      (before & entry("assistant", "2026-12-24", signoff())).contextActs("2026-12-24")
    check "open steps: `C58` #1692, `C900` #1525D30 (" in
      (before & put_off).contextActs("2026-12-24")
    check "take `C59`, " in entry("assistant", "2026-12-24", table(("58", merge)))
      .contextActs("2026-12-24")  # number of message before row 47 has no letter
    check "take `C59`, " in entry("assistant", "2026-12-24",
      table(("C58", merge)).replace("| You do |", "| Act |")).contextActs("2026-12-24")
      # Header of message before #1967 gives its numbers still.
    check "`C58` #1692" in (before & entry("assistant", "2026-12-24",
      signoff(("C58", merge)).replace("Since (UTC)", "Since"))).contextActs("2026-12-24")
      # Table whose header breaks its form closes no act.
    check "".contextActs("2026-12-24") == ""
    check entry("assistant", "2026-12-24", "I read.").contextActs("2026-12-24") == ""

    # Stop judges tables of this turn alone, against each table before it.
    for (text, count) in [
      (table(("C1", "Merge #7"), ("C58", merge)), 0),
      (table(("C2", "Merge #7")), 1),
      (table(("C58", "Merge #7")), 1),
      (table(("C62", merge)), 1),
      (table(("C1", "Merge #7"), ("C14", "Name the package (put off)")), 1),
      (table(("C1", "Merge #7"), ("C900", "Name the package (put off)")), 0),
      (table(("C61", decide & " (put off)")), 1),
      (table(("C900", decide & " (put off)")), 0),
      (signoff(("C58", merge), ("C900", decide)), 0),
      (signoff(("C58", merge), ("C901", decide)), 1),
      (table(("C09", "Merge #7")), 0),  # no number, and other check names its form
      ("```\n" & table(("C9", "Merge #7")) & "```\n", 0),  # example inside fence
      (table(("C9", "Merge #7")).replace(" It ships. |", ""), 0),  # row out of shape
      (table(("C9", "Merge #7")).replace("| # | Delegate | You do | What", "| # | You do | What")
        .replace(" follows |", " follows | Delegate |")
        .replace("[ronri](" & THREAD & ") | Merge #7 | It ships.",
          "Merge #7 | It ships. | [ronri](" & THREAD & ")"), 0),  # columns in other order
      (table(("C1", "Merge #7")) & "\n" & signoff(("C1", "Merge #7"), ("C58", merge)), 0),
    ]:
      checkpoint text
      let turn = (before & entry("assistant", "2026-12-23", table(("C80", "Merge #6"))) &
        entry("user", "2026-12-24", "Go on.") & entry("assistant", "2026-12-24", text))
        .parseTurn(is_coordinator = true)
      check turn.checkActsNumbered.len == count

    # Link tells act that names no issue, and act put off raises no count.
    let
      passage = "Read [the passage](https://x/passage)"
      shown = before & entry("assistant", "2026-12-24", table(("C1", passage)))
      moved = (shown & entry("assistant", "2026-12-24", table(("C2", passage))))
        .parseTurn(is_coordinator = true)
      named = entry("assistant", "2026-12-24", table(("C2", "Name the package")))
      put_later = entry("assistant", "2026-12-24", table(("C900", "Name the package (put off)")))
    check moved.checkActsNumbered.anyIt(
      "got `C2` against `C1` for `Read the passage`" in it.message)
    check "take `C2`, " in (shown & put_later).contextActs("2026-12-24")
    check "open steps: `C1` Read the passage, `C58` #1692, `C61` #1525D30, `C900` Name the " &
      "package (COORDINATOR.md" in (shown & named & put_later).contextActs("2026-12-24")

    # Wrong number of turn before this one is not named again.
    let turns = (before & entry("assistant", "2026-12-24", table(("C9", "Merge #7"))) &
      entry("user", "2026-12-24", "Go on.") & entry("assistant", "2026-12-24", "Done."))
      .parseTurn(is_coordinator = true)
    check turns.givens.len > 0 and turns.checkActsNumbered.len == 0
    check before.parseTurn.givens.len == 0  # other role numbers no act
