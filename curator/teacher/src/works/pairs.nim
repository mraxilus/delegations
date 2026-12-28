## Build storage for two numbers of one item, new at each call, which is fault `Fault.Built` alone.
##   Page builds typed array, as routine that returns multivector does, and program builds on heap.
##     Compiler of browser drops small list of numbers that nobody keeps, and keeps typed array.
##     Cost: one type has two forms, one for each target.

{.experimental: "strictFuncs".}

type Pair* = (when defined(js): array[2, float] else: seq[float])  ## Define storage of two numbers.


func initPair*(x, y: float): Pair =
  ## Build storage that holds 𝑥 and 𝑦.
  when not defined(js): result.setLen(2)
  result[0] = x
  result[1] = y
