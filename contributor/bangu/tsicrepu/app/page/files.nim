## Name files that stand beside page: library that runs model, and model in parts.
##   Host of page bounds size of each file, so build cuts model, and worker joins its parts again.
##   Build and page read one list, so neither names file that other one lacks.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/strformat


const  #  Fix names and sizes of files.
  LIBRARY* = "onnxruntime-web-1.31.1.wasm"  ## Name library, as store does.
  LICENCE* = "onnxruntime-licence.txt"
    ## Name text of licence of library, which licence asks each copy to carry.
  BYTES_MODEL* = 131_602_886  ## Fix size of model, which build holds file of store to.
  BYTES_LIBRARY* = 14_848_852  ## Fix size of library, so that page can say how much is to come.
  BYTES_PART = 30_000_000  ## Bound size of part; claude.ai takes file of 32 MiB at most.


func constructParts(): seq[tuple[name: string, first, bytes: int]] {.compileTime.} =
  ## Construct list of parts: name of each, and which bytes of model it holds.
  for first in countup(0, BYTES_MODEL - 1, BYTES_PART):
    result.add (
      &"model-1.0.0.part{result.len}.bin", first, min(BYTES_PART, BYTES_MODEL - first)
    )

const PARTS* = constructParts()  ## List parts of model, in order.
