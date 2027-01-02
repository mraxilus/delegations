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
        (halt, seen) = (Halt(is_between: true), newSeq[Halt]())
      for _ in 1..controls + rows:
        halt = halt.stepped(1, controls, rows, field).get
        check halt notin seen and not halt.is_between
        seen.add halt
      check seen.countIt(it.is_row) == rows
      check seen.filterIt(it.is_row).mapIt(it.at) == (0..<rows).toSeq  # in their order
      check halt.stepped(1, controls, rows, field).get == seen[0]
      for k, here in seen: check here.stepped(-1, controls, rows, field).get == seen[k-1+(
          if k == 0: seen.len else: 0)]
      if rows > 0: check Halt(at: field.get).stepped(1, controls, rows, field).get.is_row
    check Halt().stepped(1, 0, 0).isNone


  test "walk whose control is gone goes on from its place, either way":
    for (controls, rows, field) in [(5, 0, none(int)), (5, 3, some(1))]:
      for at in 0..controls:  # exhaustive
        checkpoint $at & " of " & $controls & ", " & $rows & " rows"
        let
          gone = Halt(is_between: true, at: at)
          (next, last) = (gone.stepped(1, controls, rows, field).get,
              gone.stepped(-1, controls, rows, field).get)
        check next.stepped(-1, controls, rows, field).get == last  # nothing stands between them
        if field.isNone or at != field.get + 1: check next == Halt(at: at mod controls)
