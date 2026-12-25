## Read machine code of program, as `objdump` writes it, with line of C behind each instruction.
##   Text comes from `objdump -d --no-show-raw-insn`, and lines of C from `-l --inlines` beside it.
##   Instruction of routine put inline names each place between, innermost first.
##     Those outside folder of reader are left out, as `memset` of header of C library.
##   Names are those of x86-64, whose last letters tell how many floats instruction takes.
##     `movsd` and `mulsd` take one, and `movupd` and `mulpd` take two or more.
##     Cost: `xorpd` that turns sign of one float reads as many, since its name says no more.

{.experimental: "strictFuncs".}

import std/strutils


const
  REGISTERS_WIDE = ["%xmm", "%ymm", "%zmm"]  ## Spell registers that hold several numbers.
  INLINED = "inlined by "  ## Open line that names caller of routine put inline.


type
  Width* {.pure.} = enum  ## Define how many numbers one instruction takes at once.
    Other,  # no number, or whole number alone, as address is
    One,  # one float
    Many  # two floats or more, or as many whole numbers

  Place* = object  ## Define line of C, and function that it stands in.
    path*: string
    number*: int
    routine*: string

  Instruction* = object  ## Define one instruction of program.
    address*: uint
    text*: string
    width*: Width
    places*: seq[Place]  ## List places that made it, last of which stands in its routine.


func width(text: string): Width =
  ## Tell how many numbers instruction takes, by its name and its registers.
  let name = text.split(maxsplit = 1)[0]
  var is_wide = false
  for register in REGISTERS_WIDE:
    if register in text: is_wide = true
  if not is_wide: Width.Other
  elif name.endsWith("ss") or name.endsWith("sd"): Width.One
  elif name.endsWith("ps") or name.endsWith("pd"): Width.Many
  elif name.strip(trailing = false, chars = {'v'}).startsWith("p"): Width.Many
  elif "movdq" in name: Width.Many
  else: Width.Other


func readPlace(line: string): Place =
  ## Read `<path>:<number>`, and `(<routine>)` where it follows; number 0 where line is no place.
  let at = line.rfind(':')
  if at < 0: return
  var number = 0
  for sign in line[at+1..^1]:
    if sign notin Digits: break
    number = 10 * number + ord(sign) - ord('0')
  if number == 0: return
  let at_name = line.find('(', at)
  Place(
    path: line[0..<at],
    number: number,
    routine: if at_name < 0: "" else: line[at_name+1..^1].strip(chars = {')'}),
  )


func readAssembly*(text: string, folder = ""): seq[Instruction] =
  ## Read each instruction in order, with places that stand in folder, where text gives any.
  ##   Text names place again only where it changed, but names each caller of inlined one always.
  var
    routine = ""
    first: Place  # Innermost place, which text leaves out while it stays.
    places: seq[Place]
    is_after_code = true
  for line in text.splitLines:
    let at_tab = line.find(":\t")
    if at_tab > 0 and line[0] == ' ':
      let code = line[at_tab+2..^1].strip
      if code.len == 0: continue
      is_after_code = true
      var instruction = Instruction(
        address: fromHex[uint](line[0..<at_tab].strip), text: code, width: code.width)
      for place in places:
        if folder.len > 0 and place.path.startsWith(folder): instruction.places.add place
      result.add instruction
    elif line.endsWith("():"): routine = line[0..^4]
    elif line.startsWith(INLINED):
      if is_after_code: places = @[first]
      places.add line[INLINED.len..^1].readPlace
      is_after_code = false
    else:
      var place = line.readPlace
      if place.number == 0: continue
      place.routine = routine
      first = place
      places = @[first]
      is_after_code = false
