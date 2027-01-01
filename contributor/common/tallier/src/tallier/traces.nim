## Count what machine ran for each routine, from trace that `lackey` of valgrind writes.
##   Trace holds line for each instruction, and after it one for each access that it made:
##       |---------------------|--------------------------------|
##       | Line                | Says                           |
##       |---------------------|--------------------------------|
##       | `I  0400d7d4,8`     | instruction, with its bytes    |
##       | ` L 1ffeffe7e,8`    | load                           |
##       | ` S 1ffeffe80,8`    | store                          |
##       | ` M 0421a2c0,4`     | load and store of same bytes   |
##       |---------------------|--------------------------------|
##   It names no routine, so reader follows calls itself, and needs no program to drive it.
##     Call stores address of return, and next instruction stands elsewhere: routine opens there.
##     Return loads same place, and next instruction stands elsewhere: routine closes.
##     Jump to first instruction of other routine is last call of routine that jumps.
##       Both stay open, and close at same return.
##     Stack grows down, so call that stores above place of open one says that it is gone.
##       So exception of C++, which leaves routines with no return, heals at next call.
##   Work of routine is what callgrind calls inclusive cost: its return is in, and its call is not.
##   Program loads at address of its own, and reader finds it by first instructions of `_start`.
##   Instruction with `rep` lists once for each turn, as callgrind counts it.
##   Cost: trace does not say which thread ran instruction, so program with several mixes them.
##   Cost: valgrind runs about 8 million instructions each second, so it suits short program.

{.experimental: "strictFuncs".}

import std/[options, strutils]

import ./[allocators, assemblies, symbols]


const
  BYTES_PAGE = 4096'u  ## Divide address at which program loads.
  BYTES_STACKS = 1'u shl 30  ## Tell stacks of two threads apart, which valgrind sets far apart.
  RUN_START = 8  ## Count instructions of program in turn that settle where it loads.
  SYMBOL_START = "_start"  ## Name routine that kernel enters first.


type
  Work* = object  ## Define what machine ran.
    instructions*: int
    bytes_read*, bytes_written*: int
    floats_one*: int
      ## Count instructions that take one float, moves among them.
      ##   Code of shared library is not read, so nobody counts those there.
    floats_many*: int  ## Count those that take two or more, moves among them.
    arithmetics*: array[Arithmetic, int]
      ## Count results of each kind, where instruction on four floats at once gives four.

  Share* = object  ## Define what one routine cost.
    calls*: int  ## Count calls from outside itself, so recursion counts once.
    own*: Work  ## Leave out what routines that it called did.
    whole*: Work  ## Take it in.
    shared*: Work
      ## Give part of `whole` that ran in shared libraries, which can choose code by processor.
    allocator*: Work
      ## Give part of `whole` that ran in allocator of Nim, with what that called.
      ##   It hangs on each block that program took before, so neighbour moves it.
    calls_shared*, calls_allocator*: int  ## Count calls that led into each of both parts.
    least*, most*: int  ## Give instructions of its cheapest and its dearest call.
    instructions_each*: seq[int]
      ## List what each call ran in program itself, in order, for marked routine alone.
      ##   Libraries and allocator stand out, as each moves with machine or with neighbour.
      ##   Cost: list grows with calls, so routine with no mark has none.

  Total = object  ## Define what ran until now, with parts of it that stand apart.
    whole, shared, allocator: Work
    calls_shared, calls_allocator: int

  Entered = object  ## Define one routine that is open.
    slot: uint  ## Locate address of return on stack.
    symbol: int  ## Hold index of its symbol, or -1 where it has none.
    total: Total  ## Hold what ran until it opened.

  Trace* = object  ## Define reader of one trace, line by line.
    symbols: seq[Symbol]
    owners: seq[int32]  ## Hold index of symbol by offset of instruction, or -1.
    widths: seq[Width]  ## Hold width by offset of instruction.
    arithmetics: seq[array[Arithmetic, int]]  ## Hold its results by offset too.
    is_code: seq[bool]  ## Say at which offsets instruction starts.
    base: uint  ## Locate first instruction in file.
    shift: Option[uint]  ## Hold how far from file program loaded, once it is known.
    shift_tried: uint
    count_tried: int
    start: uint  ## Locate `_start` in file.
    entered: seq[Entered]
    depths: seq[int]  ## Count open entries of each symbol.
    shares: seq[Share]
    runs: seq[int]  ## Count runs by offset of instruction.
    total: Total
    is_allocator: seq[bool]  ## Say which symbols hand out memory.
    depth_allocator: int  ## Count open ones of them.
    address, next, slot: uint  ## Hold last instruction, one after it, and place that it used.
    owner: int  ## Hold index of symbol of last instruction.
    is_shared: bool  ## Say that it ran in shared library.
    is_stored, is_loaded: bool  ## Say that last instruction stored or loaded address there.
    slot_first: uint  ## Locate address of return of first call.
    has_other_stack: bool



#[ Sums ]#

func `+=`(work: var Work, other: Work) =
  ## Add up work, field by field.
  for sum, term in fields(work, other):
    when sum is array:
      for kind, count in term: sum[kind] += count
    else: sum += term


func `-`(a, b: Work): Work =
  ## Take earlier total off later one.
  result = a
  for sum, term in fields(result, b):
    when sum is array:
      for kind, count in term: sum[kind] -= count
    else: sum -= term



#[ Start ]#

func initTrace*(symbols: seq[Symbol], code: seq[Instruction]): Trace =
  ## Prepare reader for program that holds these routines and this code.
  if code.len == 0: raise newException(ValueError, "Program must hold code; got none.")
  result.symbols = symbols
  result.base = code[0].address
  let bound = int(code[^1].address - result.base) + 1
  result.owners = newSeq[int32](bound)
  result.widths = newSeq[Width](bound)
  result.arithmetics = newSeq[array[Arithmetic, int]](bound)
  result.is_code = newSeq[bool](bound)
  result.runs = newSeq[int](bound)
  result.shares = newSeq[Share](symbols.len)
  result.depths = newSeq[int](symbols.len)
  for symbol in symbols: result.is_allocator.add symbol.name.isAllocator
  result.owner = -1

  # Give each instruction its routine, and give part that stands apart to routine that it left.
  var owners: seq[int]
  for index, symbol in symbols:
    owners.add symbols.findOwner(index)
    if symbol.name == SYMBOL_START: result.start = symbol.start
  if result.start == 0:
    raise newException(ValueError, "Program must name `" & SYMBOL_START & "`; it was stripped.")
  for instruction in code:
    let
      offset = int(instruction.address - result.base)
      index = symbols.find(instruction.address)
      owner = if index.isNone: -1 else: owners[index.get]
    result.owners[offset] = int32(owner)
    result.widths[offset] = instruction.width
    result.arithmetics[offset] = instruction.arithmetics
    result.is_code[offset] = true



#[ Calls ]#

func open(trace: var Trace; symbol: int, slot: uint) =
  ## Open routine whose return stands at that place of stack, unless it is open there.
  ##   Routines that jump to each other in turn would else add entry for each jump.
  for index in countdown(trace.entered.high, 0):
    if trace.entered[index].slot != slot: break
    if trace.entered[index].symbol == symbol: return
  if symbol >= 0 and trace.is_allocator[symbol]:
    if trace.depth_allocator == 0: inc trace.total.calls_allocator
    inc trace.depth_allocator
  trace.entered.add Entered(slot: slot, symbol: symbol, total: trace.total)
  if symbol < 0: return
  if trace.depths[symbol] == 0: inc trace.shares[symbol].calls
  inc trace.depths[symbol]


func close(trace: var Trace, slot: uint) =
  ## Close each routine whose return stands at that place of stack or below it.
  template share: untyped = trace.shares[entered.symbol]
    ## Alias what closing routine cost, since strict `func` takes no address of it.
  while trace.entered.len > 0 and trace.entered[^1].slot <= slot:
    let entered = trace.entered.pop
    if entered.symbol < 0: continue
    if trace.is_allocator[entered.symbol]: dec trace.depth_allocator
    dec trace.depths[entered.symbol]
    if trace.depths[entered.symbol] > 0: continue
    let
      work = trace.total.whole - entered.total.whole
      shared = trace.total.shared - entered.total.shared
      allocator = trace.total.allocator - entered.total.allocator
    share.whole += work
    share.shared += shared
    share.allocator += allocator
    if trace.symbols[entered.symbol].is_apart:
      share.instructions_each.add work.instructions - shared.instructions - allocator.instructions
    share.calls_shared += trace.total.calls_shared - entered.total.calls_shared
    share.calls_allocator += trace.total.calls_allocator - entered.total.calls_allocator
    share.least = if share.calls == 1: work.instructions else: min(share.least, work.instructions)
    share.most = max(share.most, work.instructions)


func add(trace: var Trace, work: Work) =
  ## Add work to total, and to part that it ran in: allocator first, whose libraries it holds too.
  trace.total.whole += work
  if trace.depth_allocator > 0: trace.total.allocator += work
  elif trace.is_shared: trace.total.shared += work


func settle(trace: var Trace, address: uint) =
  ## Find how far from file program loaded, by run of instructions from `_start` on.
  if trace.count_tried > 0:
    let offset = address - trace.shift_tried - trace.base
    if offset < uint(trace.is_code.len) and trace.is_code[int(offset)]: inc trace.count_tried
    else: trace.count_tried = 0
  if trace.count_tried == 0 and address >= trace.start and
      (address - trace.start) mod BYTES_PAGE == 0:
    trace.shift_tried = address - trace.start
    trace.count_tried = 1
  if trace.count_tried == RUN_START: trace.shift = some(trace.shift_tried)



#[ Lines ]#

func readLine(line: openArray[char]): tuple[address: uint, bytes: int] =
  ## Read address and bytes, which stand after mark; `fromHex` of library takes copy of text.
  var at = 3
  while at < line.len and line[at] != ',':
    let digit =
      case line[at]
      of '0'..'9': ord(line[at]) - ord('0')
      of 'a'..'f': ord(line[at]) - ord('a') + 10
      else: 0  # Space stands before address, where any digit is 0 too.
    result.address = result.address shl 4 or uint(digit)
    inc at
  inc at
  while at < line.len and line[at] in Digits:
    result.bytes = 10 * result.bytes + ord(line[at]) - ord('0')
    inc at


func readInstruction(trace: var Trace; address: uint, bytes: int) =
  ## Follow call, jump or return that led here, then count instruction.
  let
    offset = address - trace.shift.get - trace.base
    is_inside = offset < uint(trace.owners.len)
    owner = if is_inside: int(trace.owners[int(offset)]) else: -1
  if address != trace.next and address != trace.address:  # `rep` lists same address again.
    let is_entry = owner >= 0 and address - trace.shift.get == trace.symbols[owner].start
    if trace.is_loaded: trace.close(trace.slot)
    elif trace.is_stored:
      trace.close(trace.slot)
      if trace.slot_first == 0: trace.slot_first = trace.slot
      if max(trace.slot, trace.slot_first) - min(trace.slot, trace.slot_first) > BYTES_STACKS:
        trace.has_other_stack = true
      trace.open(if is_entry: owner else: -1, trace.slot)
    elif is_entry and trace.entered.len > 0:
      trace.open(owner, trace.entered[^1].slot)
    if not is_inside and not trace.is_shared and not trace.is_loaded and trace.depth_allocator == 0:
      inc trace.total.calls_shared
  trace.address = address
  trace.next = address + uint(bytes)
  trace.owner = owner
  trace.is_stored = false
  trace.is_loaded = false

  # Count it in total, and in routine that holds it.
  trace.is_shared = not is_inside
  var work = Work(instructions: 1)
  if is_inside:
    inc trace.runs[int(offset)]
    work.arithmetics = trace.arithmetics[int(offset)]
    case trace.widths[int(offset)]
    of Width.One: work.floats_one = 1
    of Width.Many: work.floats_many = 1
    of Width.Other: discard
  trace.add work
  if owner >= 0: trace.shares[owner].own += work


func read*(trace: var Trace, line: openArray[char]) =
  ## Read one line of trace; line of valgrind itself says nothing here.
  if line.len < 5 or line[2] != ' ' or line[0] notin {'I', ' '}: return
  let (address, bytes) = line.readLine
  if line[0] == 'I':
    if trace.shift.isNone: trace.settle(address)
    if trace.shift.isSome: trace.readInstruction(address, bytes)
    return
  if trace.shift.isNone: return
  var work: Work
  if line[1] in {'L', 'M'}: work.bytes_read = bytes
  if line[1] in {'S', 'M'}: work.bytes_written = bytes
  trace.add work
  if trace.owner >= 0: trace.shares[trace.owner].own += work

  # Remember place that could hold address of return: last one stored, and one of open routine.
  if bytes != sizeof(uint): return
  if line[1] == 'S':
    trace.is_stored = true
    trace.slot = address
  elif line[1] == 'L' and trace.entered.len > 0 and address >= trace.entered[^1].slot:
    for index in countdown(trace.entered.high, 0):
      if trace.entered[index].slot > address: break
      if trace.entered[index].slot != address: continue
      trace.is_loaded = true
      trace.slot = address
      break


func isStarted*(trace: Trace): bool = trace.shift.isSome
  ## Tell whether trace held start of program.


func finish*(trace: var Trace) =
  ## Close each routine that is open as program ends, as routine that called `quit`.
  if trace.shift.isNone:
    raise newException(ValueError, "Trace must hold start of program; got none.")
  trace.close(high(uint))



#[ Reads ]#

func share*(trace: Trace, symbol: int): Share = trace.shares[symbol]
  ## Get what one routine cost, by index of its symbol.


func isOnOtherStack*(trace: Trace): bool = trace.has_other_stack
  ## Tell whether calls stood on second stack, as thread or coroutine has.
  ##   Work of one routine with what it calls then takes in what other thread did meanwhile.


func runs*(trace: Trace, address: uint): int =
  ## Get how often instruction at that address of file ran.
  let offset = address - trace.base
  if offset < uint(trace.runs.len): trace.runs[int(offset)] else: 0
