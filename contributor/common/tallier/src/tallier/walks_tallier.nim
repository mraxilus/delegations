## Walk memory one word after other, in place of routines of C library that do so.
##   `guards.nim` has compiler import this module into program that it counts, and nobody else does.
##     Each routine takes name that it has in C, so linker finds it here, and asks no library.
##       Code that gcc writes calls it too, and so do code of C and each library of program.
##     Import puts name of this module into each one of program, so it takes name of tallier too.
##       Program that had `walks` of its own would else build no more.
##   C library picks its own by processor, and each reads more or less by place of its text.
##     Short text near end of page of memory is read in small steps, and in one large one elsewhere.
##     So constant that moved had same work read 590,672 to 648,032 bytes (#2218).
##   Each one here does work that its arguments and its bytes decide, and no address.
##     Copy, fill and comparison take 64 bytes in one step, then 8, then last ones alone.
##       So each runs less than loop of program that does same work, from some 800 bytes on.
##     Search for part takes 8 bytes in one step, and search for byte one.
##       C has that one stop at its match, though its size can pass end of memory.
##     Text of C is taken byte by byte too, since nobody knows its end before.
##   Cost: these take more instructions than library does, which can take 32 bytes at once.
##     So they stand in no build whose time counts, and `inspect` shows library that ships.
##   Cost: C library itself calls its own still, as where it writes file.
##   Cost: program that defines one of these names itself links no more.
##
##   |---------------------------------------|------------------------------------------------|
##   | Routine of C                          | Who calls it                                   |
##   |---------------------------------------|------------------------------------------------|
##   | `memcpy`, `memmove`, `memset`         | copies and default values of large types       |
##   | `__memcpy_chk` and its two siblings   | same, where gcc of Ubuntu learns size late     |
##   | `memcmp`, and `bcmp` of clang         | `==` and `cmp` of texts                        |
##   | `memchr`, `memmem`                    | `find` of `strutils`                           |
##   | `strlen`, `strcmp`                    | texts that come from C                         |
##   |---------------------------------------|------------------------------------------------|

{.experimental: "strictFuncs".}

{.used.}  # Program names nothing of this module, so its build would call import unused.

# Keep compiler from calling these routines by themselves, where it takes loop for copy or fill.
#   Loops stay as written too, since vectors of processor would read by place again.
{.localPassC: "-O2 -fno-builtin -fno-tree-slp-vectorize -fno-tree-vectorize -fno-unroll-loops".}
when defined(gcc): {.localPassC: "-fno-tree-loop-distribute-patterns".}  # Clang knows none.

{.push checks: off, lineTrace: off, profiler: off, raises: [], stackTrace: off.}


const  #  Bound steps, and find byte in word by one subtraction.
  (WIDTH, WIDTH_STEP) = (csize_t(8), csize_t(64))
    ## Give bytes of word, and of step that long run is walked by.
  ONES = 0x0101_0101_0101_0101'u64
    ## Set lowest bit of each byte, which taken off word borrows from byte that reads 0.
    ##   Bit Twiddling Hacks of Stanford give this: graphics.stanford.edu/~seander/bithacks.html.
  TOPS = 0x8080_8080_8080_8080'u64  ## Set highest bit of each byte, which shows that borrow.


# Define types of C whose values stand at any place, and that program wrote as any type.
#   Size of vector comes first, since it sets alignment of its own.
{.emit: """/*TYPESECTION*/
typedef unsigned long WordWalked __attribute__((aligned(1), may_alias));
typedef long long PairWalked __attribute__((vector_size(16), aligned(1), may_alias));
""".}


type  #  Define types of C, so each routine here has form that compiler of C knows.
  Given {.importc: "const void*", nodecl.} = pointer
  GivenText {.importc: "const char*", nodecl.} = pointer
  Word {.importc: "WordWalked", nodecl.} = uint64  ## Define 8 bytes.
  Pair {.importc: "PairWalked", nodecl.} = object
    ## Define 16 bytes, which each processor of x86-64 moves at once.



#[ Places ]#

template at(start: pointer, index: csize_t): untyped =
  ## Name byte at index.
  cast[ptr UncheckedArray[uint8]](start)[index]


template wordAt(start: pointer, index: csize_t): untyped =
  ## Name 8 bytes from index on.
  cast[ptr Word](cast[uint](start) + uint(index))[]


template pairAt(start: pointer, index: csize_t): untyped =
  ## Name 16 bytes from index on.
  cast[ptr Pair](cast[uint](start) + uint(index))[]



#[ Copies ]#

proc abort() {.header: "<stdlib.h>", importc, noreturn.}
  ## Stop program, as C library does where its work would pass room that compiler knows.



template copyUp(into, source: pointer, size: csize_t) =
  ## Copy bytes from first one on.
  var index = csize_t(0)
  while index + WIDTH_STEP <= size:
    pairAt(into, index) = pairAt(source, index)
    pairAt(into, index + 16) = pairAt(source, index + 16)
    pairAt(into, index + 32) = pairAt(source, index + 32)
    pairAt(into, index + 48) = pairAt(source, index + 48)
    index += WIDTH_STEP
  while index + WIDTH <= size:
    wordAt(into, index) = wordAt(source, index)
    index += WIDTH
  while index < size:
    at(into, index) = at(source, index)
    inc index


template move(into, source: pointer, size: csize_t) =
  ## Copy bytes between places that can share some, from end on where first one would be lost.
  if cast[uint](into) - cast[uint](source) >= uint(size): copyUp(into, source, size)
  else:
    var index = size
    while index >= WIDTH_STEP:
      index -= WIDTH_STEP
      pairAt(into, index + 48) = pairAt(source, index + 48)  # Last one first, as around it.
      pairAt(into, index + 32) = pairAt(source, index + 32)
      pairAt(into, index + 16) = pairAt(source, index + 16)
      pairAt(into, index) = pairAt(source, index)
    while index >= WIDTH:
      index -= WIDTH
      wordAt(into, index) = wordAt(source, index)
    while index > 0:
      dec index
      at(into, index) = at(source, index)


template fill(into: pointer, value: cint, size: csize_t) =
  ## Write one byte to each place.
  let word = Word(ONES * uint64(cast[uint8](value)))
  var
    index = csize_t(0)
    words {.noinit.}: array[2, Word]  # Else Nim would fill it by routine that stands here.
  words[0] = word
  words[1] = word
  while index + WIDTH_STEP <= size:
    pairAt(into, index) = pairAt(addr words, 0)
    pairAt(into, index + 16) = pairAt(addr words, 0)
    pairAt(into, index + 32) = pairAt(addr words, 0)
    pairAt(into, index + 48) = pairAt(addr words, 0)
    index += WIDTH_STEP
  while index + WIDTH <= size:
    wordAt(into, index) = word
    index += WIDTH
  while index < size:
    at(into, index) = cast[uint8](value)
    inc index


proc copyPlain(
  into: pointer, source: Given, size: csize_t
): pointer {.cdecl, dynlib, exportc: "memcpy".} =
  ## Copy bytes between places that share none.
  copyUp(into, source, size)
  into


proc copyChecked(
  into: pointer, source: Given; size, room: csize_t
): pointer {.cdecl, dynlib, exportc: "__memcpy_chk".} =
  ## Copy them where compiler knows their room, and stop program where they pass it.
  if size > room: abort()
  copyUp(into, source, size)
  into


proc movePlain(
  into: pointer, source: Given, size: csize_t
): pointer {.cdecl, dynlib, exportc: "memmove".} =
  ## Copy bytes between places that can share some.
  move(into, source, size)
  into


proc moveChecked(
  into: pointer, source: Given; size, room: csize_t
): pointer {.cdecl, dynlib, exportc: "__memmove_chk".} =
  ## Copy them where compiler knows their room, and stop program where they pass it.
  if size > room: abort()
  move(into, source, size)
  into


proc fillPlain(
  into: pointer, value: cint, size: csize_t
): pointer {.cdecl, dynlib, exportc: "memset".} =
  ## Write one byte to each place.
  fill(into, value, size)
  into


proc fillChecked(
  into: pointer, value: cint; size, room: csize_t
): pointer {.cdecl, dynlib, exportc: "__memset_chk".} =
  ## Write it where compiler knows its room, and stop program where it passes that.
  if size > room: abort()
  fill(into, value, size)
  into



#[ Comparisons ]#

template compare(a, b: pointer, size: csize_t): cint =
  ## Give difference of first two bytes that differ, and 0 where none does.
  var
    index = csize_t(0)
    difference = cint(0)
  template differing(place: csize_t): uint64 =
    ## Give bits that differ in word at place.
    uint64(wordAt(a, place)) xor uint64(wordAt(b, place))
  while index + WIDTH_STEP <= size:
    let some = differing(index) or differing(index + 8) or differing(index + 16) or
        differing(index + 24) or differing(index + 32) or differing(index + 40) or
        differing(index + 48) or differing(index + 56)
    if some != 0: break
    index += WIDTH_STEP
  while index + WIDTH <= size and differing(index) == 0: index += WIDTH
  while index < size and difference == 0:
    difference = cint(at(a, index)) - cint(at(b, index))
    inc index
  difference


proc comparePlain(a, b: Given, size: csize_t): cint {.cdecl, dynlib, exportc: "memcmp".} =
  ## Tell which of two runs of bytes comes first.
  compare(a, b, size)


proc compareEqual(a, b: Given, size: csize_t): cint {.cdecl, dynlib, exportc: "bcmp".} =
  ## Tell whether two runs of bytes differ, as clang asks.
  compare(a, b, size)


proc compareTexts(a, b: GivenText): cint {.cdecl, dynlib, exportc: "strcmp".} =
  ## Tell which of two texts of C comes first.
  var index = csize_t(0)
  while at(a, index) != 0 and at(a, index) == at(b, index): inc index
  cint(at(a, index)) - cint(at(b, index))



#[ Searches ]#

template findFrom(text: pointer; value: uint8; start, finish: csize_t): csize_t =
  ## Find first place of byte from start on, and give finish where there is none.
  let word = ONES * uint64(value)
  var index = csize_t(start)
  while index + WIDTH <= finish:
    let differing = uint64(wordAt(text, index)) xor word  # Byte that is searched reads 0 here.
    if ((differing - ONES) and not differing and TOPS) != 0: break
    index += WIDTH
  while index < finish and at(text, index) != value: inc index
  index


proc findByte(
  text: Given, value: cint, size: csize_t
): pointer {.cdecl, dynlib, exportc: "memchr".} =
  ## Find first place of byte, and give nil where there is none.
  ##   Read nothing past that place, since size can pass end of memory there (C11, 7.24.5.1).
  var index = csize_t(0)
  while index < size and at(text, index) != cast[uint8](value): inc index
  if index < size: cast[pointer](cast[uint](text) + uint(index)) else: nil


proc findPart(
  text: Given, size: csize_t, part: Given, size_part: csize_t
): pointer {.cdecl, dynlib, exportc: "memmem".} =
  ## Find first place of run of bytes, and give nil where there is none.
  ##   Cost: text that nearly holds part at each place takes work of both lengths together.
  if size_part == 0: return cast[pointer](text)
  if size < size_part: return nil
  let finish = size - size_part + 1  # Of places where whole part fits.
  var index = findFrom(text, at(part, 0), 0, finish)
  while index < finish:
    let place = cast[pointer](cast[uint](text) + uint(index))
    if compare(place, part, size_part) == 0: return place
    index = findFrom(text, at(part, 0), index + 1, finish)
  nil


proc measureText(text: GivenText): csize_t {.cdecl, dynlib, exportc: "strlen".} =
  ## Count bytes of text of C, before byte that ends it.
  while at(text, result) != 0: inc result


{.pop.}
