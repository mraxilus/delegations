## Hold multivector to alignment of 16 bytes at no cost in size (`multivector-align`).
##   Evaluation compiles this against changed library at each algebra its claim names.
##   Exit code is verdict: every law below holds, or program stops on assertion.
##   Multivector starts on 16 bytes wherever compiler or `alloc` places it, so no build faults on
##     aligned move there. Caller that shifts block of its own must keep 16 bytes.
##   Large `seq` starts on cache line under `--mm:orc` and `--mm:arc` with allocator of Nim. That is
##     gain of proposal, and alignment of 16 bytes alone does not promise it, so law holds it.
##   Laws read width of coefficient from library, so they hold at each float width.
##   Law on `MultivectorScalars` goes when P04 (`basis-set-forms`) lands, since P04 aligns it by
##     count.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/strformat

import pga


const  # Size multivector, and state alignment proposed.
  ALIGNMENT = 16  ## Set alignment proposed: bytes to which `alloc` aligns each block.
  COUNT_LARGE = 1024  ## Count multivectors of large `seq` and large block, past 4 KiB at each size.
  LINE = 64  ## Count bytes of one cache line.
  SIZE = sizeof(default(Multivector)[Basis.scalar]) * (ord(Basis.high) + 1)
    ## Count bytes of 2^D coefficients at width library gives them, multivector unpadded.

var MULTIVECTORS_GLOBAL: array[3, Multivector]  ## Place multivectors where linker lays them out.


proc main() =
  ## Check size, alignment and address of multivector in each storage caller holds.

  func offset(address: pointer): uint =
    ## Get bytes address lies past last multiple of alignment.
    cast[uint](address) mod ALIGNMENT

  let
    multivectors = newSeq[Multivector](3)
    boxed = new Multivector
  var local: Multivector
  local[Basis.scalar] = 1.0
  doAssert alignof(Multivector) == ALIGNMENT,  # Aligned as `alloc` aligns.
    &"Multivector aligns to `{ALIGNMENT}` bytes; got `{alignof(Multivector)}`."
  doAssert alignof(MultivectorScalars) == alignof(Coefficient),  # Other sets keep alignment.
    &"Basis-set type other than whole set aligns as coefficient; " &
      &"got `{alignof(MultivectorScalars)}`."
  doAssert sizeof(Multivector) == SIZE,  # No padding.
    &"Multivector holds its coefficients alone, `{SIZE}` bytes; got `{sizeof(Multivector)}`."
  doAssert offset(addr multivectors[0]) == 0,  # Heap, as `seq`.
    &"First element of `seq` starts on alignment; got offset `{offset(addr multivectors[0])}`."
  doAssert offset(addr multivectors[1]) == 0,  # Every element of `seq`.
    &"Second element of `seq` starts on alignment; got offset `{offset(addr multivectors[1])}`."
  doAssert offset(addr boxed[]) == 0,  # Heap, as `ref`.
    &"Multivector behind `ref` starts on alignment; got offset `{offset(addr boxed[])}`."
  for count in [1, COUNT_LARGE]:  # Heap, as raw blocks of caller that manages its own memory.
    let
      raw = createU(Multivector, count)
      missed = cast[uint](raw) mod uint(alignof(Multivector))
    doAssert missed == 0,  # Alignment of type, not constant, so type past that of `alloc` fails.
      &"Raw block of `{count}` starts on alignment of multivector; got offset `{missed}`."
    dealloc raw
  when defined(gcDestructors) and not defined(useMalloc):  # Large `seq`, on cache line.
    let
      large = newSeq[Multivector](COUNT_LARGE)
      missed_line = cast[uint](addr large[0]) mod LINE
    doAssert missed_line == 0,
      &"Large `seq` starts on cache line; got offset `{missed_line}`."
  doAssert offset(addr MULTIVECTORS_GLOBAL[0]) == 0,  # Global.
    &"Global multivector starts on alignment; got offset `{offset(addr MULTIVECTORS_GLOBAL[0])}`."
  doAssert offset(addr local) == 0,  # Stack.
    &"Local multivector starts on alignment; got offset `{offset(addr local)}`."
  echo "multivector-align: laws hold at ", DIMENSIONS, "D, conformal ", IS_CONFORMAL, ", ",
    ALIGNMENT, " bytes, ", local[Basis.scalar]


main()
