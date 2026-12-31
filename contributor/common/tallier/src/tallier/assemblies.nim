## Read machine code of program, as `objdump` writes it, with line of C behind each instruction.
##   Text comes from `objdump -d --no-show-raw-insn`, and lines of C from `-l --inlines` beside it.
##   Instruction of routine put inline names each place between, innermost first.
##     Those outside folder of reader are left out, as `memset` of header of C library.
##   Names are those of x86-64, whose last letters tell how many floats instruction takes.
##     `movsd` and `mulsd` take one, and `movupd` and `mulpd` take two or more.
##     Conversion takes one float unless its name holds form of several, as `cvtdq2pd`.
##     Cost: `xorpd` that turns sign of one float reads as many, since its name says no more.

{.experimental: "strictFuncs".}

import std/[sequtils, strutils]


const
  REGISTERS_WIDE = ["%xmm", "%ymm", "%zmm"]  ## Spell registers that hold several numbers.
  MARKS_SEVERAL = ["ps", "pd", "2dq", "dq2"]  ## Spell forms of several numbers in conversion.
  SPELLINGS_ARITHMETIC = [
    ("fmaddsub", 2, 1, 1), ("fmsubadd", 2, 1, 1), ("fmadd", 2, 2, 0), ("fnmadd", 2, 0, 2),
    ("fmsub", 2, 0, 2), ("fnmsub", 2, 0, 2), ("mul", 2, 0, 0), ("addsub", 0, 1, 1),
    ("add", 0, 2, 0), ("hadd", 0, 2, 0), ("sub", 0, 0, 2), ("hsub", 0, 0, 2),
  ]
    ## Spell how names open, with halves of results that are products, sums and differences.
    ##   Longer opening stands before shorter one that opens it.
    ##   `fnmadd` takes product off sum, so it is difference, as same work is without it.
  INLINED = "inlined by "  ## Open line that names caller of routine put inline.


type
  Width* {.pure.} = enum  ## Define how many numbers one instruction takes at once.
    Other,  # no number, or whole number alone, as address is
    One,  # one float
    Many  # two floats or more, or as many whole numbers

  Arithmetic* {.pure.} = enum  ## Define what instruction works out of floats.
    Products, Sums, Differences, Quotients, Roots

  Place* = object  ## Define line of C, and function that it stands in.
    path*: string
    number*: int
    routine*: string

  Instruction* = object  ## Define one instruction of program.
    address*: uint
    text*: string
    width*: Width
    arithmetics*: array[Arithmetic, int]  ## Count results of each kind that it gives at once.
    places*: seq[Place]  ## List places that made it, last of which stands in its routine.


func isClearing(name, operands: string): bool =
  ## Tell whether instruction clears register, which takes no number: `pxor %xmm0,%xmm0`.
  if not name.endsWith("xor") and not name.endsWith("xorps") and not name.endsWith("xorpd"):
    return false
  let registers = operands.strip.split(',')
  registers.len >= 2 and registers.allIt(it == registers[0])


func width(text: string): Width =
  ## Tell how many numbers instruction takes, by its name and its registers.
  ##   What touches register of several numbers takes them all, unless its name says otherwise.
  let
    parts = text.split(maxsplit = 1)
    name = parts[0].strip(trailing = false, chars = {'v'})
    operands = if parts.len > 1: parts[1] else: ""
  if not REGISTERS_WIDE.anyIt(it in operands): Width.Other
  elif name in ["movd", "movq"] or name.isClearing(operands): Width.Other  # Moves bits, or clears.
  elif name.startsWith("cvt"):
    if MARKS_SEVERAL.anyIt(it in name): Width.Many else: Width.One
  elif "broadcast" in name: Width.Many
  elif name.endsWith("ss") or name.endsWith("sd") or name in ["movhpd", "movlpd"]: Width.One
  else: Width.Many


func arithmetics(text: string): array[Arithmetic, int] =
  ## Count results of each kind that instruction gives, by its name and its widest register.
  ##   `mulpd` on `%ymm` gives four products, and `vfmadd` gives sum with each product.
  ##   Cost: it reads no mask of AVX-512, no x87, no float of 16 bits, and no `dpps`, `rcpps` or
  ##       `rsqrtps`. So masked one counts each number, and rest count none.
  let
    parts = text.split(maxsplit = 1)
    name = parts[0].strip(trailing = false, chars = {'v'})
  if parts.len < 2: return
  let
    bytes = if "%zmm" in parts[1]: 64 elif "%ymm" in parts[1]: 32 else: 16
    count =
      if name.endsWith("ss") or name.endsWith("sd"): 1
      elif name.endsWith("ps"): bytes div 4
      elif name.endsWith("pd"): bytes div 8
      else: return
  for (opening, products, sums, differences) in SPELLINGS_ARITHMETIC:
    if not name.startsWith(opening): continue
    result[Products] = count * products div 2
    result[Sums] = count * sums div 2
    result[Differences] = count * differences div 2
    return
  if name.startsWith("div"): result[Quotients] = count
  elif name.startsWith("sqrt"): result[Roots] = count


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
        address: fromHex[uint](line[0..<at_tab].strip),
        text: code,
        width: code.width,
        arithmetics: code.arithmetics,
      )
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
