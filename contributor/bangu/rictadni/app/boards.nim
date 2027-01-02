## Group letters for person who takes one thing at time, and find words that letters open.
##   Person with few keys takes group first, then letter of it, so each letter takes some seven
##       presses, where one flat list would take fifty.
##   Names that complete what stands in field come before groups, once few are left to step over.
##   Module also says where step leads among controls of page and rows of open menu.
##   Cost: letter outside ASCII, as `é`, needs keyboard, voice or file, as on board of `tailor`.
##     That one holds no `"` either, which text of settings needs for each key.
##   Module touches no element of page, so suite holds it with no browser.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[math, options, sequtils, strutils]


type
  Completed* = object  ## Define name that completes text, and text that it gives.
    name*, text*: string

  Halt* = object  ## Define where walk halts: on control of page, or on row of open menu.
    is_row*: bool
    is_between*: bool  ## Tell whether walk stands just before control, as one that had it is gone.
    at*: int  ## Hold place of control among controls, or of row among rows.

  Lettering* {.pure.} = enum  ## Define what letters of one group are, for person who hears them.
    Small, Digits, Marks, Brackets, Signs, Capitals

const
  GROUPS* = [
    (Lettering.Small, "abcdefg"), (Lettering.Small, "hijklmn"), (Lettering.Small, "opqrstu"),
    (Lettering.Small, "vwxyz'"), (Lettering.Digits, "0123456789"), (Lettering.Marks, ".,/-_:;?!"),
    (Lettering.Brackets, "\"()[]{}<>"), (Lettering.Signs, "@#$%&*+=\\|^~`"),
    (Lettering.Capitals, "ABCDEFG"), (Lettering.Capitals, "HIJKLMN"),
    (Lettering.Capitals, "OPQRSTU"), (Lettering.Capitals, "VWXYZ"),
  ]
    ## Hold letters by group, in order that steps walk them; space has button of its own.
    ##   Small letters come first, since words of lojban take those alone, and `'` is one of them.
  NAMES_MOST* = 5
    ## Bound names that come before groups, since each one is step more on way to next letter.
    ##   Five gismu share four letters, from `broda` to `brodu`, and no more do.
    ##     So four letters always lead to names, and three do for most gismu (`test_boards.nim`).

static:
  for letter in '!'..'~':
    doAssert GROUPS.countIt(letter in it[1]) == 1,
      "Each sign that keyboard types should stand in one group; got `" & letter & "`."


func isOpening(sought, name: string): bool =
  ## Tell whether name goes on from letters sought, which are small; first other letter ends it.
  if name.len <= sought.len: return
  for at, letter in sought:
    if name[at].toLowerAscii != letter: return
  true


func completed*(text: string; names: openArray[string]; is_word: bool): seq[Completed] =
  ## List names that go on from text, or from its last word alone; none where they are too many.
  ##   Name that stands there already completes nothing, and hides no other one.
  let
    opening = if is_word: text.rfind({' ', '+'}) + 1 else: 0
    sought = text[opening..^1].toLowerAscii
  for name in names:
    if not sought.isOpening(name): continue
    if result.len == NAMES_MOST: return @[]
    result.add Completed(name: name, text: text[0..<opening] & name)


func stepped*(now: Halt; by, controls, rows: int; field = none(int)): Option[Halt] =
  ## Say where so many steps lead from halt, round whole page; none where page has nothing to halt
  ##   on.
  ##   Rows stand right after field of menu, so person steps from it to what it finds.
  ##   Between two controls, one step leads to either of them.
  let
    total = controls + rows
    last = if rows > 0 and field.isSome: field.get else: controls
  if total == 0: return
  let
    place =
      if now.is_row: last + 1 + now.at
      elif now.at > last: now.at + rows
      else: now.at
    goal = floorMod(place + by - (if now.is_between and by > 0: 1 else: 0), total)
  some(
    if goal <= last: Halt(at: goal)
    elif goal <= last + rows: Halt(is_row: true, at: goal - last - 1)
    else: Halt(at: goal - rows)
  )
