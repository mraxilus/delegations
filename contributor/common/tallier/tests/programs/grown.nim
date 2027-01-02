## Hold probes that take memory, and neighbours that insert into lists of several kinds.
##   C file of runtime holds routines of each kind, so gcc puts other ones inline there.
##     One is allocator of Nim, and no name tells its body apart then.
##   `-d:is_crowded` adds neighbours, and `-d:grown.count=<count>` gives each probe more elements.
##   `test_guards.nim` counts it.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/macros

import ../../src/tallier/probes


type Node = ref object  ## Define object that takes block of its own.
  next: Node


const ELEMENTS {.define: "grown.count".} = 100  ## Count elements that each probe makes.


var
  COUNT {.volatile.} = ELEMENTS  ## Hide count from compiler.
  LIST, NUMBERS: seq[int]
  TEXTS: seq[string]


proc growList() {.apart.} =
  ## Add numbers to empty list, which takes larger block each time that it is full.
  LIST = @[]
  for number in 0..<COUNT: LIST.add number


proc listNumbers() {.apart.} = NUMBERS = newSeq[int](COUNT)
  ## Make list of numbers by one call.

proc listTexts() {.apart.} = TEXTS = newSeq[string](COUNT)
  ## Make list of texts so, by routine that runtime makes for itself too.


proc chainNodes() {.apart.} =
  ## Make objects, each of which holds one before it, then let all of them go.
  var node: Node
  for _ in 0..<COUNT: node = Node(next: node)


when defined(is_crowded):
  const KINDS = 4  ## Count kinds of list; with gcc 13.3.0, 3 moved probe, and 2 did not.


  proc insertRow(size: static int) {.noinline.} =
    ## Put row before others, in list whose kind no other size has.
    var rows = newSeq[array[size, int]](COUNT)
    rows.insert(default(array[size, int]), 0)


  macro insertRows(): untyped =
    ## Do so for each kind.
    result = newStmtList()
    for size in 1..KINDS: result.add newCall(bindSym"insertRow", newLit(size))


proc main() =
  ## Run each once.
  when defined(is_crowded): insertRows()
  growList()
  listNumbers()
  listTexts()
  chainNodes()


when isMainModule: main()
