## Test reader of trace and reader of machine code, over small texts written by hand.
##   Each trace here has one shape of call, so test names shape that broke.
##     `test_inspections.nim` holds same reader to callgrind, over program that runs.

{.experimental: "strictFuncs".}

import std/[strutils, unittest]

import ../../src/tallier/[assemblies, symbols, traces]


const
  SHIFT = 0x40000'u  ## Load program so far from its file.
  LIBRARY = 0x900000'u  ## Locate code outside program.
  STACK = 0x1ffe000000'u  ## Locate address of return of first call; each deeper one stands lower.
  ROUTINES = [("_start", 0x1000'u, 10), ("outer", 0x1040'u, 8), ("inner", 0x1080'u, 8),
    ("outer.cold", 0x10c0'u, 4), ("last", 0x1100'u, 4), ("rawAlloc_u0__system", 0x1140'u, 8)]
    ## List routines, each with its place and count of instructions, all of 4 bytes.


func symbolsAll(): seq[Symbol] =
  ## Give each routine as file of program names it.
  for (name, start, count) in ROUTINES:
    result.add Symbol(start: start, finish: start + uint(4 * count), name: name)


func codeAll(): seq[Instruction] =
  ## Give each instruction; second one of each routine multiplies float, and third takes several.
  for (_, start, count) in ROUTINES:
    for index in 0..<count: result.add Instruction(
      address: start + uint(4 * index),
      width: (case index
        of 1: Width.One
        of 2: Width.Many
        else: Width.Other),
      arithmetics: [Products: ord(index == 1), Sums: 0, Differences: 0, Quotients: 0, Roots: 0],
    )


proc run(trace: var Trace; address: uint; count = 1) =
  ## Write so many instructions in turn, from that address of file on.
  for index in 0..<count:
    trace.read("I  " & toHex(address + SHIFT + uint(4 * index), 8).toLowerAscii & ",4")


proc touch(trace: var Trace; mark: char, address: uint; bytes = 8) =
  ## Write one load, store or change.
  trace.read(" " & mark & " " & toHex(address, 10).toLowerAscii & "," & $bytes)


proc call(trace: var Trace; address: uint; depth: int) =
  ## Write store of address of return, and first instruction of routine called.
  trace.touch('S', STACK - uint(16 * depth))
  trace.run(address)


proc leave(trace: var Trace; address: uint; depth: int) =
  ## Write return: load of its address, and instruction that it leads to.
  trace.touch('L', STACK - uint(16 * depth))
  trace.run(address)


proc started(): Trace =
  ## Give reader that has found program, with first call of `outer` made.
  result = initTrace(symbolsAll(), codeAll())
  result.run(0x1000, 10)
  result.call(0x1040, 0)


proc shareNamed(trace: Trace, name: string): Share =
  ## Get what routine of that name cost.
  for index, (other, _, _) in ROUTINES:
    if other == name: return trace.share(index)


suite "Internal: Traces":
  test "return belongs to routine that it closes, and call to one that made it":
    var trace = started()
    trace.run(0x1044, 2)
    trace.call(0x1080, 1)
    trace.run(0x1084, 3)
    trace.leave(0x104c, 1)
    trace.leave(0x1028, 0)
    trace.finish
    let (outer, inner) = (trace.shareNamed("outer"), trace.shareNamed("inner"))
    check inner.calls == 1 and inner.own == inner.whole
    check inner.whole.instructions == 4
    check inner.whole.arithmetics[Arithmetic.Products] == 1
    check outer.whole.arithmetics[Arithmetic.Products] == 2
    check outer.own.arithmetics[Arithmetic.Products] == 1
    check inner.whole.floats_one == 1 and inner.whole.floats_many == 1
    check inner.whole.bytes_read == 8 and inner.whole.bytes_written == 0
    check outer.own.instructions == 4 and outer.whole.instructions == 8
    check outer.own.bytes_written == 8  # address that its call stored
    check (inner.least, inner.most) == (4, 4)


  test "routine that ends by jump to other one holds it too":
    var trace = started()
    trace.run(0x1100, 4)
    trace.leave(0x1028, 0)
    trace.run(0x1080, 2)  # opens again by jump, from routine that nobody called
    trace.finish
    check trace.shareNamed("outer").own.instructions == 1
    check trace.shareNamed("outer").whole.instructions == 5
    check trace.shareNamed("last").whole.instructions == 4
    check trace.shareNamed("inner").calls == 0


  test "jump to first instruction of routine from its own loop is no call":
    var trace = started()
    trace.run(0x1044, 3)
    trace.run(0x1040, 3)
    trace.leave(0x1028, 0)
    trace.finish
    check trace.shareNamed("outer").calls == 1
    check trace.shareNamed("outer").whole.instructions == 7


  test "routines that jump to each other in turn take no memory for each jump":
    # Found by reviewer on 2026-12-25: reader held 3 GB after 20,000,000 jumps.
    var trace = started()
    let held = getOccupiedMem()
    for _ in 0..<20_000:
      trace.run(0x1100)
      trace.run(0x1080)
    check getOccupiedMem() - held < 65_536
    trace.leave(0x1028, 0)
    trace.finish
    check trace.shareNamed("inner").calls == 1 and trace.shareNamed("last").calls == 1
    check trace.shareNamed("outer").whole.instructions == 40_001
    check trace.shareNamed("inner").whole.instructions == 39_999


  test "calls on other stack, as each thread has, are told":
    var trace = started()
    check not trace.isOnOtherStack
    trace.call(0x1080, 1)
    check not trace.isOnOtherStack
    trace.touch('S', 0x5000000)
    trace.run(0x1100)
    check trace.isOnOtherStack


  test "routine that calls itself counts one call, and its work once":
    var trace = started()
    for depth in 1..3:
      trace.run(0x1044)
      trace.call(0x1040, depth)
    for depth in countdown(3, 1): trace.leave(0x1048, depth)
    trace.leave(0x1028, 0)
    trace.call(0x1040, 0)
    trace.leave(0x1028, 0)
    trace.finish
    let outer = trace.shareNamed("outer")
    check outer.calls == 2
    check outer.whole == outer.own
    check (outer.least, outer.most, outer.whole.instructions) == (1, 10, 11)


  test "instruction that repeats and stores is no call":
    var trace = started()
    for turn in 0..<5:
      trace.run(0x1044)
      trace.touch('S', STACK + 0x100 + uint(8 * turn))  # result of caller, above each return
    trace.run(0x1048)
    trace.leave(0x1028, 0)
    trace.finish
    check trace.shareNamed("outer").whole.instructions == 7
    check trace.shareNamed("outer").whole.bytes_written == 40


  test "routines that error left with no return are closed by next call":
    var trace = started()
    trace.call(0x1080, 1)
    trace.call(0x1100, 2)
    trace.run(LIBRARY - SHIFT, 5)  # unwinds, and enters `outer` again
    trace.run(0x1050)
    trace.call(0x1100, 1)
    trace.leave(0x1054, 1)
    trace.leave(0x1028, 0)
    trace.finish
    check trace.shareNamed("inner").calls == 1
    check trace.shareNamed("last").calls == 2
    check trace.shareNamed("last").most == 7  # unwinding too, since no return came
    check trace.shareNamed("outer").whole.instructions == 11
    check trace.shareNamed("outer").shared.instructions == 5
    check trace.shareNamed("last").shared.instructions == 5
    check trace.shareNamed("inner").shared == trace.shareNamed("last").shared


  test "work of allocator stands apart, with library that it calls, and each call counts":
    var trace = started()
    for turn in 0..<2:
      trace.run(0x1044)
      trace.call(0x1140, 1)
      trace.run(0x1144, 2)
      trace.call(LIBRARY - SHIFT, 2)
      trace.leave(0x114c, 2)
      trace.leave(0x1048, 1)
    trace.call(LIBRARY - SHIFT, 1)
    trace.run(LIBRARY + 4 - SHIFT, 2)
    trace.leave(0x104c, 1)
    trace.leave(0x1028, 0)
    trace.finish
    let outer = trace.shareNamed("outer")
    check outer.allocator.instructions == 2 * (3 + 1 + 1)  # its own, library, and return
    check (outer.calls_allocator, outer.calls_shared) == (2, 1)
    check outer.shared.instructions == 3
    check outer.whole.instructions == 1 + 2 * 2 + 1 + 10 + 3
    check outer.own.instructions == 6
    let allocator = trace.shareNamed("rawAlloc_u0__system")
    check allocator.calls == 2 and allocator.calls_allocator == 0


  test "part that compiler moved away belongs to its routine":
    var trace = started()
    trace.run(0x10c0, 4)
    trace.run(0x1050)
    trace.leave(0x1028, 0)
    trace.finish
    check trace.shareNamed("outer").calls == 1
    check trace.shareNamed("outer").own.instructions == 6
    check trace.shareNamed("outer.cold").own.instructions == 0


  test "change of memory reads and writes, and address of return is known by its eight bytes":
    var trace = started()
    trace.touch('M', 0x5000, 4)
    trace.touch('L', STACK, 4)
    trace.run(0x1080)  # jump, since load of four bytes is no return
    trace.leave(0x1028, 0)
    trace.finish
    let outer = trace.shareNamed("outer").own
    check (outer.bytes_read, outer.bytes_written) == (8, 4)
    check trace.shareNamed("inner").calls == 1


  test "program is found where it loads, and not where library looks alike":
    var trace = initTrace(symbolsAll(), codeAll())
    trace.read("==12== Lackey, an example Valgrind tool")
    trace.run(0x3000, 5)  # stands as far into its page as `_start`
    trace.run(0x3021, 4)
    trace.run(0x1000, 10)
    trace.call(0x1040, 0)
    trace.leave(0x1028, 0)
    trace.finish
    check trace.shareNamed("outer").whole.instructions == 1
    check trace.runs(0x1040) == 1 and trace.runs(0x1044) == 0


  test "routine that is open as program ends counts to its end":
    var trace = started()
    trace.call(0x1080, 1)
    trace.run(0x1084, 2)
    trace.finish
    check trace.shareNamed("inner").whole.instructions == 3
    check trace.shareNamed("outer").whole.instructions == 4


  test "program with no name of its start, or trace with no start, raises":
    expect ValueError: discard initTrace(@[], codeAll())
    expect ValueError: discard initTrace(symbolsAll(), @[])
    var trace = initTrace(symbolsAll(), codeAll())
    trace.run(0x1040, 3)
    expect ValueError: trace.finish


suite "Internal: Assemblies":
  test "name and registers of instruction tell how many numbers it takes":
    var text = ""
    const cases = [
      ("movsd  (%rdi),%xmm0", Width.One), ("vaddss %xmm1,%xmm2,%xmm0", Width.One),
      ("cvtsi2sd %rax,%xmm0", Width.One), ("mulpd  %xmm1,%xmm0", Width.Many),
      # Found by reviewer on 2026-12-25: each of next nine read as other width.
      ("cvttsd2si %xmm0,%rax", Width.One), ("cvtsi2sdq (%rdi),%xmm0", Width.One),
      ("vcvtsd2siq %xmm0,%rax", Width.One), ("cvtdq2pd %xmm1,%xmm0", Width.Many),
      ("vbroadcastsd (%rdi),%ymm0", Width.Many), ("vmovddup (%rdi),%xmm0", Width.Many),
      ("vextractf128 $0x1,%ymm0,%xmm1", Width.Many), ("movhpd (%rdi),%xmm0", Width.One),
      ("pxor   %xmm1,%xmm0", Width.Many),
      ("movups %xmm0,(%rsi)", Width.Many), ("vfmadd231pd %ymm1,%ymm2,%ymm0", Width.Many),
      ("pxor   %xmm0,%xmm0", Width.Other), ("vxorps %xmm1,%xmm1,%xmm1", Width.Other),
      ("vpaddd %ymm1,%ymm2,%ymm0", Width.Many),
      ("movdqa %xmm0,(%rsp)", Width.Many), ("movq   %rax,%xmm0", Width.Other),
      ("push   %rbx", Width.Other), ("add    $0x8,%rsp", Width.Other),
      ("rep stos %rax,%es:(%rdi)", Width.Other), ("ret", Width.Other),
    ]
    for index, (code, _) in cases: text.add "    " & toHex(16 + index, 4) & ":\t" & code & "\n"
    let read = text.readAssembly
    check read.len == cases.len
    for index, (code, width) in cases:
      checkpoint code
      check read[index].address == uint(16 + index)
      check read[index].text == code
      check read[index].width == width
      check read[index].places.len == 0


  test "name and widest register of instruction tell results of each kind":
    const cases = [
      ("mulsd  %xmm1,%xmm0", [1, 0, 0, 0, 0]), ("mulpd  (%rdi),%xmm0", [2, 0, 0, 0, 0]),
      ("vmulps %ymm1,%ymm2,%ymm0", [8, 0, 0, 0, 0]), ("addsd  %xmm1,%xmm0", [0, 1, 0, 0, 0]),
      ("vaddpd %zmm1,%zmm2,%zmm0", [0, 8, 0, 0, 0]), ("haddpd %xmm1,%xmm0", [0, 2, 0, 0, 0]),
      ("subps  %xmm1,%xmm0", [0, 0, 4, 0, 0]), ("addsubpd %xmm1,%xmm0", [0, 1, 1, 0, 0]),
      ("divpd  %xmm1,%xmm0", [0, 0, 0, 2, 0]), ("sqrtsd %xmm1,%xmm0", [0, 0, 0, 0, 1]),
      ("vfmadd231pd %ymm1,%ymm2,%ymm0", [4, 4, 0, 0, 0]),
      ("vfnmadd213sd %xmm1,%xmm2,%xmm0", [1, 0, 1, 0, 0]),
      ("vfmsub132sd %xmm1,%xmm2,%xmm0", [1, 0, 1, 0, 0]),
      ("vfmaddsub132pd %ymm1,%ymm2,%ymm0", [4, 2, 2, 0, 0]),
      ("vfnmsub231ps %xmm1,%xmm2,%xmm0", [4, 0, 4, 0, 0]),
      ("vfmsubadd213pd %xmm1,%xmm2,%xmm0", [2, 1, 1, 0, 0]),
      ("vhsubps %ymm1,%ymm2,%ymm0", [0, 0, 8, 0, 0]),
      ("vdivss (%rdi),%xmm1,%xmm0", [0, 0, 0, 1, 0]), ("vsqrtps %zmm1,%zmm0", [0, 0, 0, 0, 16]),
      ("add    $0x8,%rsp", [0, 0, 0, 0, 0]), ("movupd (%rdi),%xmm0", [0, 0, 0, 0, 0]),
      ("xorpd  %xmm1,%xmm0", [0, 0, 0, 0, 0]), ("paddd  %xmm1,%xmm0", [0, 0, 0, 0, 0]),
      ("ret", [0, 0, 0, 0, 0]),
    ]
    for (code, results) in cases:
      checkpoint code
      check ("    1040:\t" & code & "\n").readAssembly[0].arithmetics == results


  test "instruction names each place in folder that made it, innermost first":
    # Form of `objdump -dl --inlines` of binutils 2.42, read on 2026-12-25.
    const text = """
0000000000001040 <add_u0__names>:
add_u0__names():
/t/cache/@mnames.nim.c:203
    1040:~endbr64
    1044:~mov    %rdi,%r8
memset():
/usr/include/string_fortified.h:59 (discriminator 1)
inlined by /t/cache/@mnames.nim.c:149 (nimSetMem_u0__system)
inlined by /t/cache/@mnames.nim.c:207 (add_u0__names)
    1048:~xor    %eax,%eax
inlined by /t/cache/@mnames.nim.c:149 (nimSetMem_u0__system)
inlined by /t/cache/@mnames.nim.c:207 (add_u0__names)
    104c:~rep stos %rax,%es:(%rdi)
raiseLater():
/t/cache/@mnames.nim.c:90
inlined by /t/cache/@mnames.nim.c:208 (add_u0__names)
    1050:~test   %eax,%eax
inlined by /t/cache/@mnames.nim.c:208 (add_u0__names)
    1052:~je     1058
add_u0__names():
/t/cache/@mnames.nim.c:208
    1054:~ret
""".replace('~', '\t')  # Mark stands for tab.
    let
      own = "add_u0__names"
      read = text.readAssembly("/t/cache")
      places = [@[(203, own)], @[(203, own)], @[(149, "nimSetMem_u0__system"), (207, own)],
        @[(149, "nimSetMem_u0__system"), (207, own)], @[(90, "raiseLater"), (208, own)],
        @[(90, "raiseLater"), (208, own)], @[(208, own)]]
    check read.len == places.len
    for index, instruction in read:
      var found: seq[(int, string)]
      for place in instruction.places:
        check place.path == "/t/cache/@mnames.nim.c"
        found.add (place.number, place.routine)
      check found == places[index]
    for instruction in text.readAssembly: check instruction.places.len == 0
