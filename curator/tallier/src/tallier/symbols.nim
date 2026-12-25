## Read routines that file of program names, with place of each.
##   File holds them in table of symbols, which compiler writes and `strip` takes away.
##   Reader knows ELF of 64 bits, lowest byte first, which Linux runs; other file gives none.
##     Cost: offsets of fields stand here as numbers, as format fixes them.
##       |----------------|--------|-------|---------------------------------------------|
##       | Part           | Offset | Bytes | Field                                       |
##       |----------------|--------|-------|---------------------------------------------|
##       | file           | 40     | 8     | where its sections stand                    |
##       |                | 58     | 2     | bytes of each section                       |
##       |                | 60     | 2     | count of sections                           |
##       | section        | 4      | 4     | its type                                    |
##       |                | 24     | 8     | where its content stands                    |
##       |                | 32     | 8     | bytes of content                            |
##       |                | 40     | 4     | section that holds names of its symbols     |
##       | symbol         | 0      | 4     | where its name stands                       |
##       |                | 4      | 1     | its type, in lower four bits                |
##       |                | 8      | 8     | its address                                 |
##       |                | 16     | 8     | its bytes                                   |
##       |----------------|--------|-------|---------------------------------------------|

{.experimental: "strictFuncs".}

import std/[algorithm, options]


const
  CLASS_64 = '\2'  ## Spell class of file whose addresses take 64 bits.
  ORDER_LITTLE = '\1'  ## Spell order of bytes, lowest first.
  SECTION_SYMBOLS = 2'u32  ## Spell type of section that holds symbols.
  SYMBOL_ROUTINE = 2  ## Spell type of symbol that names routine.


type Symbol* = object  ## Define one routine of file: where it starts, where it ends, and its name.
  start*, finish*: uint
  name*: string


func number(text: string; at, bytes: int): uint =
  ## Read number of so many bytes in file, lowest first; 0 past its end.
  if at < 0 or at + bytes > text.len: return 0
  for index in countdown(bytes - 1, 0): result = result shl 8 or uint(ord(text[at+index]))


func readSymbols*(file: string): seq[Symbol] =
  ## Read each routine that table of symbols names, in order of address; none where file has none.
  ##   Fields stand where ELF puts them, for file of 64 bits.
  if file.len < 64 or file[0..3] != "\x7FELF": return
  if file[4] != CLASS_64 or file[5] != ORDER_LITTLE: return
  let
    sections = int(file.number(40, 8))
    bytes_section = int(file.number(58, 2))
  for section in 0..<int(file.number(60, 2)):
    let at = sections + section * bytes_section
    if uint32(file.number(at + 4, 4)) != SECTION_SYMBOLS: continue
    let
      start = int(file.number(at + 24, 8))
      bytes = int(file.number(at + 32, 8))
      at_names = sections + int(file.number(at + 40, 4)) * bytes_section
      names = int(file.number(at_names + 24, 8))
    for symbol in countup(start, start + bytes - 24, 24):
      if int(file.number(symbol + 4, 1) and 15) != SYMBOL_ROUTINE: continue
      let
        at_name = names + int(file.number(symbol, 4))
        address = file.number(symbol + 8, 8)
      var name = ""
      for index in at_name..<file.len:
        if file[index] == '\0': break
        name.add file[index]
      result.add Symbol(start: address, finish: address + file.number(symbol + 16, 8), name: name)
  result.sort(func(a, b: Symbol): int = cmp(a.start, b.start))


func find*(symbols: seq[Symbol], address: uint): Option[int] =
  ## Get index of routine that holds address.
  let index = symbols.upperBound(address, func(symbol: Symbol, address: uint): int =
    cmp(symbol.start, address)) - 1
  if index < 0 or address >= symbols[index].finish: none(int) else: some(index)


func findCaller*(symbols: seq[Symbol], address_return: uint): Option[Symbol] =
  ## Get routine that holds call before that return address.
  ##   Call can stand last in its routine, and then its return address opens next one.
  let index = symbols.find(address_return - 1)
  if index.isNone: none(Symbol) else: some(symbols[index.get])
