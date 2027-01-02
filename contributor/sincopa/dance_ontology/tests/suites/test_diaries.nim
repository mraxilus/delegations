## Hold log of app to its times of day, and to length that message can hold.

{.experimental: "strictFuncs".}

import std/[strutils, unittest]

import ../../phone/diaries


suite "Internal: Log of the app":
  test "line has time of day, also past midnight and west of it":
    for (origin, expected) in [
      (0'i64, "00:01:02.003 "), (86_390_000'i64, "00:00:52.003 "), (-3_600_000'i64, "23:01:02.003 ")
    ]:
      var diary = Diary(origin: origin)
      diary.note 62_003_000_000'u64, "band is here"
      check diary.text == expected & "band is here\n" and diary.fresh == diary.text


  test "log that starts anew takes earlier lines from disk too, and none from its night":
    var diary = Diary()
    diary.add "line of day before\n"
    diary.note 0, "band is here"
    diary.forget
    check diary.text == "" and diary.fresh == "" and diary.is_anew
    diary.note 0, "band is gone"
    check diary.text.count('\n') == 1 and diary.fresh == diary.text
    check diary.night.count('\n') == 2 and "day before" notin diary.night


  test "text that grows long loses oldest lines alone, and whole ones":
    var diary = Diary()
    diary.add "line of day before\n"
    check diary.fresh == ""  # Disk has it.
    for i in 0..<5000: diary.note uint64(i) * 1_000_000_000, "line " & $i
    let lines = diary.text.strip.splitLines
    check diary.text.len in 59_900..60_000 and lines[^1].endsWith(" line 4999")
    for i, line in lines: check line.endsWith(" line " & $(5000 - lines.len + i))
