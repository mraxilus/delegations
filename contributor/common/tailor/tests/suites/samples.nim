## Give all parameters of actions on desk: each one of small domain, and samples of large one.

{.experimental: "strictFuncs".}

import std/[options, sequtils]

import ../../programs/desks, ../../src/tailor


func toCells*(): seq[Point] =
  ## List middle of each cell, row by row.
  for row in 1..SPLIT:
    for column in 1..SPLIT: result.add toPoint($row & $column).get


func parametersAll*(desk: Desk, action: Action): seq[seq[Parameter]] =
  ## List parameters of action: each thing, cell, direction and size; samples of stroke and words.
  let names = desk.things.mapIt(it.name)
  case action
  of Action.Move:
    for name in names:
      for cell in toCells(): result.add @[initThing(name), initPlace(cell)]
  of Action.Push:
    for name in names:
      for direction in Direction: result.add @[initThing(name), initDirection(direction)]
  of Action.Size:
    for name in names:
      for size in 1..SIZE_MOST: result.add @[initThing(name), initAmount(size)]
  of Action.Join:
    for a in names:
      for b in names:
        if a != b: result.add @[initThing(a), initThing(b)]
  of Action.Draw:
    for cell in toCells():
      let stroke = @[cell, "28".toPoint.get, "82".toPoint.get].deduplicate(isSorted = true)
      result.add @[initStroke(stroke)]
  of Action.Write:
    for cell in toCells(): result.add @[initPlace(cell), initText("tea, milk")]
  of Action.Remove:
    for name in names: result.add @[initThing(name)]
