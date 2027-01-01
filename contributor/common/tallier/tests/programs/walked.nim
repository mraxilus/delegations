## Walk memory through C library, as program that reads text does.
##   `-d:walked.place=<count>` puts text that is compared so many bytes past start of page.
##     Short text right before end of page is read in small steps by C library, and else in large.
##   `test_guards.nim` counts it.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, strutils]

import ../../src/tallier/probes


const
  PLACE {.define: "walked.place".} = 0  ## Count bytes between start of page and text.
  BYTES_PAGE = 4096
  COUNT = 512  ## Count numbers of long run, i.e. 4,096 bytes.
  TEXT = repeat("the mesh and the plane meet in a line, each point of which lies on horizon ", 9)

var
  PAGES {.align: BYTES_PAGE.}: array[2 * BYTES_PAGE, char]  ## Hold text at any place of page.
  START {.volatile.} = PLACE  ## Hide place from compiler, so each build runs same code.
  NAME {.volatile.} = cstring(TEXT)
  WORD = "antiscalar"
  PARTS: seq[string]
  FOUND {.volatile.} = 0
  NUMBERS, NUMBERS_INTO: array[COUNT, int]
  SIZE {.volatile.} = sizeof(NUMBERS)
    ## Hide size from compiler, which would else write copy and fill into routine itself.


proc splitText() {.apart.} = PARTS = TEXT.split(' ')
  ## Copy each word of text, which looks for each end of word.


proc sortParts() {.apart.} = PARTS.sort
  ## Compare words with each other.


proc findWord() {.apart.} =
  ## Look for word in text, among its parts and at its place.
  FOUND += TEXT.find(WORD) + PARTS.find(WORD) + NAME.len
  FOUND += ord(equalMem(addr PAGES[START], addr WORD[0], WORD.len))


proc copyBlock() {.apart.} = copyMem(addr NUMBERS_INTO, addr NUMBERS, SIZE)
  ## Copy long run by one call.

proc copyEach() {.apart.} =
  ## Copy it number by number.
  for index in 0..<COUNT: NUMBERS_INTO[index] = NUMBERS[index]


proc compareBlock() {.apart.} = FOUND += ord(equalMem(addr NUMBERS, addr NUMBERS_INTO, SIZE))
  ## Compare two equal runs by one call.

proc compareEach() {.apart.} =
  ## Compare them number by number.
  var index = 0
  while index < COUNT and NUMBERS[index] == NUMBERS_INTO[index]: inc index
  FOUND += index


proc findBlock() {.apart.} = FOUND += TEXT.find('!')
  ## Look by one call for letter that text lacks.

proc findEach() {.apart.} =
  ## Look for it letter by letter.
  var index = 0
  while NAME[index] notin {'!', '\0'}: inc index
  FOUND += index


proc fillBlock() {.apart.} = zeroMem(addr NUMBERS_INTO, SIZE)
  ## Clear long run by one call.

proc fillEach() {.apart.} =
  ## Clear it number by number.
  for index in 0..<COUNT: NUMBERS_INTO[index] = 0


proc main() =
  ## Fill what probes walk, and run each of them once.
  for index in 0..<COUNT: NUMBERS[index] = index
  for index, letter in WORD: PAGES[START+index] = letter
  splitText()
  sortParts()
  findWord()
  copyBlock()
  copyEach()
  compareBlock()
  compareEach()
  findBlock()
  findEach()
  fillBlock()
  fillEach()


when isMainModule: main()
