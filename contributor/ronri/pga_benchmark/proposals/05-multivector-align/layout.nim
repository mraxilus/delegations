## Hold multivector to alignment of 16 bytes at no cost in size (`multivector-align`).
##   Evaluation compiles this against changed library at each algebra its claim names.
##   Exit code is verdict: every law below holds, or program stops on assertion.
##   Multivector starts on 16 bytes in every storage caller holds, raw memory of `alloc` included.
##     So AVX build never faults on aligned move there.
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
  COUNTS_RAW = [1, 1024]  ## Fix sizes of raw blocks, in multivectors.
    ##   Allocator starts large one 48 bytes into cache line, so law fails at 64 bytes.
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
  for count in COUNTS_RAW:  # Heap, as raw blocks of caller that manages its own memory.
    let raw = createU(Multivector, count)
    doAssert offset(raw) == 0,
      &"Raw block of `{count}` starts on alignment; got offset `{offset(raw)}`."
    dealloc raw
  doAssert offset(addr MULTIVECTORS_GLOBAL[0]) == 0,  # Global.
    &"Global multivector starts on alignment; got offset `{offset(addr MULTIVECTORS_GLOBAL[0])}`."
  doAssert offset(addr local) == 0,  # Stack.
    &"Local multivector starts on alignment; got offset `{offset(addr local)}`."
  echo "multivector-align: laws hold at ", DIMENSIONS, "D, conformal ", IS_CONFORMAL, ", ",
    ALIGNMENT, " bytes, ", local[Basis.scalar]


main()
