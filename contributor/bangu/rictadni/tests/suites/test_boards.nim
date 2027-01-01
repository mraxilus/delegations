## Hold board of letters, and steps over controls and rows, for person with few keys.

{.experimental: "strictFuncs".}

import std/[options, sequtils, strutils, unittest]

import ../../app/boards
import ../../src/rictadni/english


suite "Internal: Boards":
  test "names complete last word of text, once few are left":
    let gismu = ["cukla", "cukta", "culno", "datni", "datka", "broda"]
    for (text, words) in [
      ("cuk", @["cukla", "cukta"]), ("purdi cukt", @["cukta"]), ("datni+da", @["datni", "datka"]),
      ("cukta", @[]), ("purdi ", @[]), ("", @[]), ("x", @[]), ("CUKT", @["cukta"]),
    ]:
      checkpoint text
      let completed = text.completed(gismu, is_word = true)
      check completed.mapIt(it.name) == words
      for (name, whole) in completed.mapIt((it.name, it.text)):
        check whole.endsWith(name) and whole.startsWith(text[0 ..< text.rfind({' ', '+'}) + 1])
    check "".completed(gismu[0..4], is_word = true).len == NAMES_MOST  # all of short list
    check "notes be".completed(["notes beside", "be"], is_word = false).mapIt(it.text) ==
        @["notes beside"]


  test "three letters leave few gismu in most cases":
    let
      gismu = listGismu()
      few = gismu.countIt(it[0..2].completed(gismu, is_word = true).len > 0)
    checkpoint $few & " of " & $gismu.len
    check gismu.len > 1_300
    check few * 10 > gismu.len * 8
    check gismu.allIt(it[0..3].completed(gismu, is_word = true).len > 0)


  test "steps visit each control and each row once, and come round":
    for (controls, rows, field) in [
      (5, 0, none(int)), (5, 3, some(1)), (5, 3, some(4)), (1, 7, some(0)), (1, 0, some(0)),
    ]:
      var
        (stop, seen) = (none(Stop), newSeq[Stop]())
      for _ in 1..controls + rows:
        stop = stop.stepped(1, controls, rows, field)
        check stop.get notin seen
        seen.add stop.get
      check seen.countIt(it.is_row) == rows
      check seen.filterIt(it.is_row).mapIt(it.at) == (0..<rows).toSeq  # in their order
      check stop.stepped(1, controls, rows, field).get == seen[0]
      check none(Stop).stepped(-1, controls, rows, field).get == seen[^1]
      for k, here in seen: check some(here).stepped(-1, controls, rows, field).get == seen[k-1+(
          if k == 0: seen.len else: 0)]
      if rows > 0: check some(Stop(at: field.get)).stepped(1, controls, rows, field).get.is_row
    check none(Stop).stepped(1, 0, 0).isNone
