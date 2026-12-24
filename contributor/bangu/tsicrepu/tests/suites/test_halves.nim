## Hold numbers of 16 bits to IEEE 754, over every one of them, and bytes that file keeps.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[math, sequtils, unittest]

import ../../app/teaching/halves


const LAST_FINITE = 0x7bff'u16  ## Name greatest number that is not infinite.



suite "Internal: Halves":
  test "Known numbers read as IEEE 754 says":
    for (half, number) in {
      0x0000'u16: 0.0,
      0x0001: pow(2.0, -24),
      0x03ff: 1023 * pow(2.0, -24),
      0x0400: pow(2.0, -14),
      0x3555: 0.333251953125,
      0x3c00: 1.0,
      0xc000: -2.0,
      0x7bff: 65504.0,
      0x7c00: Inf,
      0xfc00: -Inf,
    }:
      check float(half.toFloat32) == number
    check 0x7e00'u16.toFloat32.isNaN


  test "Each number but one that is none comes back from 32 bits":
    for half in 0'u16..uint16.high:
      let number = half.toFloat32
      if number.isNaN: check (number.toHalf and 0x7c00) == 0x7c00 and (number.toHalf and 0x3ff) != 0
      else: check number.toHalf == half


  test "Number between two rounds to nearer one, and from middle to even one":
    for half in 0'u16..<LAST_FINITE:
      let
        (low, high) = (half.toFloat32, toFloat32(half + 1))
        middle = low + (high - low) / 2  # Exact, since 32 bits hold one more bit.
      check toHalf(middle) == (if half mod 2 == 0: half else: half + 1)
      check toHalf(-middle) == (0x8000'u16 or (if half mod 2 == 0: half else: half + 1))
      check toHalf(cast[float32](cast[uint32](middle) - 1)) == half
      check toHalf(cast[float32](cast[uint32](middle) + 1)) == half + 1


  test "Number past greatest one is infinite only where it rounds so":
    check toHalf(65519.996) == LAST_FINITE
    check toHalf(65520) == 0x7c00
    check toHalf(-1e30) == 0xfc00


  test "Numbers written for file stand in it one after another, in either width":
    let numbers = toSeq(0'u16..LAST_FINITE).mapIt(it.toFloat32)
    var
      halves = newSeq[uint16](numbers.len)
      wholes = newSeq[float32](numbers.len)
    let (narrow, wide) = (numbers.toBytes(is_half = true), numbers.toBytes(is_half = false))
    check narrow.len == 2 * numbers.len
    check wide.len == 4 * numbers.len
    copyMem(addr halves[0], addr narrow[0], narrow.len)
    copyMem(addr wholes[0], addr wide[0], wide.len)
    check halves == toSeq(0'u16..LAST_FINITE)
    check wholes == numbers
