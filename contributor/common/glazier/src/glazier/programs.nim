## Read outline of letter from font face whose curves are cubic, as `.otf` has them.
##   Internal of glazier: `glyphs.nim` reads through it, and no user imports it, so its names can
##       change with any version.
##   Each letter is small program, which draws by numbers that it put aside before.
##   |------------|----------------------------|---------------------------------------|
##   | Name here  | Name there                 | Specification of Adobe                |
##   |------------|----------------------------|---------------------------------------|
##   | `List`     | INDEX                      | Technical Note 5176, chapter 5        |
##   | `read`     | Top DICT, Private DICT     | same, chapters 4, 9 and 15            |
##   | `Programs` | CharStrings, Global Subrs, | same, chapters 14 and 16              |
##   |            |     Local Subrs            |                                       |
##   | `draw`     | Type 2 operators           | Technical Note 5177, chapters 3 and 4 |
##   |------------|----------------------------|---------------------------------------|
##
##   Hints are passed over, since page that asks for plain letters has none either.
##   Refused, since no font face of store has it: program that computes, letter that is made of two
##       others, and font face that parts its letters among several dictionaries.
##     Font faces of Chinese and Japanese do last one.

{.experimental: "strictFuncs".}

import std/[math, parseutils]

import ./[letters, tables]


type  #  Define where programs stand in font face.
  List = object  ## Define list of byte runs, each found by its rank.
    at, count: int  ## Hold where list starts, and how many runs it has.
    size: int  ## Count bytes of each place that list states.

  Programs* = object  ## Define program of each glyph, and parts that they share.
    glyphs, shared, own: List

const  #  Bound what one program can hold, as specification does.
  NUMBERS_MOST = 48  ## Put at most so many numbers aside.
  CALLS_MOST = 10  ## Let one part call another so deep at most.



#[ Lists and Dictionaries ]#

func initList(table: openArray[uint8], at: int): List =
  ## Read head of list.
  result = List(at: at, count: table.word(at))
  if result.count > 0: result.size = int(table[at+2])


func place(table: openArray[uint8], list: List, rank: int): int =
  ## Read where run of this rank starts, and where one before it ends.
  for i in 0..<list.size:
    result = result shl 8 or int(table[list.at+3+rank*list.size+i])
  result += list.at + 2 + (list.count + 1) * list.size


func run(table: openArray[uint8], list: List, rank: int): Slice[int] =
  ## Find bytes of run.
  doAssert rank in 0..<list.count,
    "Program must name part that font face has; got `" & $rank & "` of `" & $list.count & "`."
  result = table.place(list, rank)..<table.place(list, rank + 1)
  doAssert result.a >= 0 and result.b < table.len and result.len >= 0,
    "Part of font face must end in its table."


func after(table: openArray[uint8], list: List): int =
  ## Find byte that follows list.
  if list.count == 0: list.at + 2 else: table.place(list, list.count)


iterator entries(
  table: openArray[uint8], within: Slice[int]
): tuple[name: int, values: seq[float]] =
  ## Walk entries of dictionary: name of each, which stands after its values.
  ##   Name of two bytes counts from 256 on.
  const signs = ["0", "1", "2", "3", "4", "5", "6", "7", "8", "9", ".", "E", "E-", "", "-"]
  var
    at = within.a
    values: seq[float]
  while at <= within.b:
    let first = int(table[at])
    inc at
    case first
    of 0..21:
      var name = first
      if first == 12:
        name = 256 + int(table[at])
        inc at
      yield (name, values)
      values.setLen(0)
    of 28:
      values.add float(table.wordSigned(at))
      at += 2
    of 29:
      values.add float(cast[int32](uint32(table.long(at))))
      at += 4
    of 30:
      var
        text = ""
        is_over = false
      while not is_over:
        for half in [table[at] shr 4, table[at] and 15]:
          if half == 15: is_over = true
          elif not is_over: text.add signs[int(half)]
        inc at
      var value: float
      doAssert text.len > 0 and text.parseFloat(value) == text.len,
        "Number of font face must be one; got `" & text & "`."
      values.add value
    of 32..246: values.add float(first - 139)
    of 247..250:
      values.add float((first - 247) * 256 + int(table[at]) + 108)
      inc at
    of 251..254:
      values.add float(-(first - 251) * 256 - int(table[at]) - 108)
      inc at
    else: doAssert false, "Dictionary of font face must hold no byte `" & $first & "`."


func initPrograms*(table: openArray[uint8], units: int): Programs =
  ## Find programs in table `CFF `, whose numbers count in so many units to em square.
  const  #  Name entries, those of two bytes from 256 on.
    (name_own, name_matrix, name_kind, name_several) = (19, 256 + 7, 256 + 6, 256 + 30)
    (name_glyphs, name_private) = (17, 18)
  let
    names = table.initList(int(table[2]))
    tops = table.initList(table.after(names))
    texts = table.initList(table.after(tops))
  result.shared = table.initList(table.after(texts))
  for (name, values) in table.entries(table.run(tops, 0)):
    case name
    of name_glyphs: result.glyphs = table.initList(int(values[0]))
    of name_private:
      let at = int(values[1])
      for (name, values) in table.entries(at ..< at + int(values[0])):
        if name == name_own: result.own = table.initList(at + int(values[0]))
    of name_kind: doAssert values[0] == 2.0, "Programs of font face must be of type 2."
    of name_matrix:
      doAssert abs(values[0] * float(units) - 1.0) < 1e-3 and
          abs(values[3] * float(units) - 1.0) < 1e-3 and values[1] == 0.0 and values[2] == 0.0,
        "Font face must draw in units of its em square."
    of name_several:
      doAssert false, "Font face must keep its letters in one dictionary, and this one has several."
    else: discard
  doAssert result.glyphs.at > 0, "Font face must hold program for each glyph."



#[ Programs ]#

func draw*(steps: var seq[StepOutline], table: openArray[uint8], programs: Programs, glyph: int) =
  ## Add steps of outline that program of glyph draws.
  ##   Place between two units goes to nearest one.
  ##   Longer than sixty lines: each operator reads same numbers, and moves same pen.
  var
    numbers: array[NUMBERS_MOST, float]
    count = 0
    calls: array[CALLS_MOST, Slice[int]]
    depth = 0
    hints = 0  # Count them, since mask holds one bit for each.
    x, y = 0.0
    run = table.run(programs.glyphs, glyph)

  template unit(place: float): int16 = int16(round(place))
    ## Round place to unit.

  template add(number: float) =
    ## Put number aside.
    doAssert count < NUMBERS_MOST, "Program of letter must put fewer numbers aside."
    numbers[count] = number
    inc count

  template move(across, up: float) =
    ## Lift pen, and begin next part.
    x += across
    y += up
    steps.add StepOutline(kind: KindStep.Move, x: x.unit, y: y.unit)

  template line(across, up: float) =
    ## Draw straight.
    x += across
    y += up
    steps.add StepOutline(kind: KindStep.Line, x: x.unit, y: y.unit)

  template curve(across_first, up_first, across_last, up_last, across, up: float) =
    ## Draw bent, each place counted from one before it.
    let
      (x_first, y_first) = (x + across_first, y + up_first)
      (x_last, y_last) = (x_first + across_last, y_first + up_last)
    (x, y) = (x_last + across, y_last + up)
    steps.add StepOutline(
      kind: KindStep.Cubic,
      x: x.unit,
      y: y.unit,
      x_first: x_first.unit,
      y_first: y_first.unit,
      x_last: x_last.unit,
      y_last: y_last.unit,
    )

  template n(i: int): float = numbers[i]
    ## Read number that was put aside.

  template call(list: List) =
    ## Go on in part that last number names, and come back after it.
    let bias = if list.count < 1240: 107 elif list.count < 33_900: 1131 else: 32_768
    doAssert count > 0 and depth < CALLS_MOST, "Program of letter must call parts less deep."
    dec count
    calls[depth] = run
    inc depth
    run = table.run(list, int(numbers[count]) + bias)

  # Run program until it says that letter ends.
  while true:
    doAssert run.len > 0, "Program of letter must end by itself."
    let first = int(table[run.a])
    inc run.a
    case first
    of 28, 32..255:
      # Put number aside, in one of its five forms.
      case first
      of 28:
        add(float(table.wordSigned(run.a)))
        run.a += 2
      of 32..246: add(float(first - 139))
      of 247..250:
        add(float((first - 247) * 256 + int(table[run.a]) + 108))
        inc run.a
      of 251..254:
        add(float(-(first - 251) * 256 - int(table[run.a]) - 108))
        inc run.a
      else:
        add(float(cast[int32](uint32(table.long(run.a)))) / 65_536.0)
        run.a += 4
      continue
    of 10:
      call(programs.own)
      continue
    of 29:
      call(programs.shared)
      continue
    of 11:
      doAssert depth > 0, "Program of letter must return only from part that it called."
      dec depth
      run = calls[depth]
      continue
    of 14:
      # Width of letter can stand before its first operator, and table `hmtx` states it too.
      doAssert count < 4, "Letter must draw its own outline, and this one is made of two others."
      return

    # Count hints; those before mask can stand without operator of their own.
    of 1, 3, 18, 23: hints += count div 2
    of 19, 20:
      hints += count div 2
      run.a += (hints + 7) div 8

    # Draw: each step goes on from end of one before it.
    of 21: move(n(count - 2), n(count - 1))
    of 22: move(n(count - 1), 0.0)
    of 4: move(0.0, n(count - 1))
    of 5:
      for i in countup(0, count - 2, 2): line(n(i), n(i + 1))
    of 6, 7:
      for i in 0..<count:
        if (first == 6) == (i mod 2 == 0): line(n(i), 0.0) else: line(0.0, n(i))
    of 8:
      for i in countup(0, count - 6, 6):
        curve(n(i), n(i + 1), n(i + 2), n(i + 3), n(i + 4), n(i + 5))
    of 24:
      for i in countup(0, count - 8, 6):
        curve(n(i), n(i + 1), n(i + 2), n(i + 3), n(i + 4), n(i + 5))
      line(n(count - 2), n(count - 1))
    of 25:
      for i in countup(0, count - 8, 2): line(n(i), n(i + 1))
      let i = count - 6
      curve(n(i), n(i + 1), n(i + 2), n(i + 3), n(i + 4), n(i + 5))
    of 26:
      let odd = count mod 4
      for i in countup(odd, count - 4, 4):
        curve(if i == 1: n(0) else: 0.0, n(i), n(i + 1), n(i + 2), 0.0, n(i + 3))
    of 27:
      let odd = count mod 4
      for i in countup(odd, count - 4, 4):
        curve(n(i), if i == 1: n(0) else: 0.0, n(i + 1), n(i + 2), n(i + 3), 0.0)
    of 30, 31:
      var is_across = first == 31
      for i in countup(0, count - 4, 4):
        let rest = if count - i == 5: n(i + 4) else: 0.0
        if is_across: curve(n(i), 0.0, n(i + 1), n(i + 2), rest, n(i + 3))
        else: curve(0.0, n(i), n(i + 1), n(i + 2), n(i + 3), rest)
        is_across = not is_across
    of 12:
      let second = int(table[run.a])
      inc run.a
      case second
      of 34:
        curve(n(0), 0.0, n(1), n(2), n(3), 0.0)
        curve(n(4), 0.0, n(5), -n(2), n(6), 0.0)
      of 35:
        curve(n(0), n(1), n(2), n(3), n(4), n(5))
        curve(n(6), n(7), n(8), n(9), n(10), n(11))
      of 36:
        curve(n(0), n(1), n(2), n(3), n(4), 0.0)
        curve(n(5), 0.0, n(6), n(7), n(8), -(n(1) + n(3) + n(7)))
      of 37:
        let
          across = n(0) + n(2) + n(4) + n(6) + n(8)
          up = n(1) + n(3) + n(5) + n(7) + n(9)
          is_flat = abs(across) > abs(up)
        curve(n(0), n(1), n(2), n(3), n(4), n(5))
        curve(
          n(6), n(7), n(8), n(9),
          if is_flat: n(10) else: -across,
          if is_flat: -up else: n(10)
        )
      else: doAssert false, "Program of letter must only draw; got operator `12 " & $second & "`."
    else: doAssert false, "Program of letter must only draw; got operator `" & $first & "`."
    count = 0
