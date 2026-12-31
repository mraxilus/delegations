## Give all parts of acts on desk: each one of small domain, and samples of large one.

{.experimental: "strictFuncs".}

import std/[options, sequtils]

import ../../programs/desks, ../../src/tailor


func toCells*(): seq[Point] =
  ## List middle of each cell, row by row.
  for row in 1..SPLIT:
    for column in 1..SPLIT: result.add toPoint($row & $column).get


func partsAll*(desk: Desk, act: Act): seq[seq[Part]] =
  ## List parts of act: each thing, cell, direction and size, and samples of stroke and words.
  let names = desk.things.mapIt(it.name)
  case act
  of Act.Move:
    for name in names:
      for cell in toCells(): result.add @[initThing(name), initPlace(cell)]
  of Act.Push:
    for name in names:
      for direction in Direction: result.add @[initThing(name), initDirection(direction)]
  of Act.Size:
    for name in names:
      for size in 1..SIZE_MOST: result.add @[initThing(name), initAmount(size)]
  of Act.Join:
    for a in names:
      for b in names:
        if a != b: result.add @[initThing(a), initThing(b)]
  of Act.Draw:
    for cell in toCells():
      let stroke = @[cell, "28".toPoint.get, "82".toPoint.get].deduplicate(isSorted = true)
      result.add @[initStroke(stroke)]
  of Act.Write:
    for cell in toCells(): result.add @[initPlace(cell), initText("tea, milk")]
  of Act.Remove:
    for name in names: result.add @[initThing(name)]
