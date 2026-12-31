## Test names of places: each one reads back, stands in its broader one, and is shortest.

{.experimental: "strictFuncs".}

import std/[options, random, sequtils, unittest]

import ../../src/tailor/places


const
  SAMPLES = 400  #  Count strokes of random walk.
  STEPS = 1..60  #  Bound places of each one.
  STRIDE = 20  #  Bound units between two places of it.


suite "Internal: Places":
  test "name of each place reads back":
    var count = 0
    for x in 0 ..< UNITS:
      for y in 0 ..< UNITS:
        let point = Point(x: x, y: y)
        if point.toDigits.toPoint == some(point): inc count
    check count == UNITS * UNITS


  test "name of cell is two digits, and longer name stands inside it":
    for row in '1'..'9':
      for column in '1'..'9':
        let
          name = row & column
          cell = name.toPoint.get
        check cell.toDigits == name
        check (name & "55").toPoint == some(cell)
        for pair in ["11", "19", "91", "99", "37"]:
          let inner = (name & pair).toPoint.get
          check inner.toCell == cell
          check max(abs(inner.x - cell.x), abs(inner.y - cell.y)) <= CELL div 2


  test "zero, odd count and word name no place":
    for text in ["", "4", "40", "05", "123", "4a", "12345678"]: check text.toPoint.isNone


  test "step leads to next cell, and never off surface":
    for direction in Direction:
      let back =
        case direction
        of Direction.Left: Direction.Right
        of Direction.Right: Direction.Left
        of Direction.Up: Direction.Down
        of Direction.Down: Direction.Up
      for x in countup(CELL div 2, UNITS - 1, CELL):
        for y in countup(CELL div 2, UNITS - 1, CELL):
          let
            point = Point(x: x, y: y)
            next = point.stepped(direction)
          check next.x >= 0 and next.x < UNITS and next.y >= 0 and next.y < UNITS
          if next != point: check next.stepped(back) == point


  test "simplified stroke keeps both ends, and drops only places near what stays":
    var generator = initRand(0)
    for _ in 1..SAMPLES:
      var stroke = @[Point(x: generator.rand(UNITS - 1), y: generator.rand(UNITS - 1))]
      for _ in 1..generator.rand(STEPS):
        let (x, y) = (generator.rand(-STRIDE..STRIDE), generator.rand(-STRIDE..STRIDE))
        stroke.add initPoint(stroke[^1].x + x, stroke[^1].y + y)
      let short = stroke.simplified
      check short[0] == stroke[0] and short[^1] == stroke[^1]
      check short.allIt(it in stroke)
      for point in stroke:
        let near = (0 ..< short.high).toSeq.anyIt(point.gap(short[it], short[it + 1]) <= 9.0)
        check near
