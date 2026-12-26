## Name files that stand beside page: library that runs model, and model in parts.
##   Host of page bounds size of each file, so build cuts model, and worker joins its parts again.
##   Each part is WebAssembly module, whose one section holds its bytes and names no code.
##     Host serves files of kinds that it knows, and plain bytes are none of them.
##       Viewer of claude.ai answered 415 for such file on 2026-12-25, and gave module.
##     Cost: few bytes stand before model in each file, which worker drops.
##   Build and page read one list, so neither names file that other one lacks.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[strformat, strutils]


const  #  Fix names and sizes of files.
  LIBRARY* = "onnxruntime-web-1.31.1.wasm"  ## Name library, as store does.
  LICENCE* = "onnxruntime-licence.txt"
    ## Name text of licence of library, which licence asks each copy to carry.
  VERSION_MODEL = "1.0.0"  ## Name release of model.
  TEXT_STRESS = staticRead("../teaching/stress.txtpb")  ## Hold part of model that tells stress.
  BYTES_STORE = 131_602_886  ## Fix size of model as store holds it, whose bytes come first.
  BYTES_MODEL* = BYTES_STORE + 2_402  ## Fix size with that part, which build holds file to.
  BYTES_LIBRARY* = 14_848_852  ## Fix size of library, so that page can say how much is to come.
  BYTES_PART = 30_000_000  ## Bound size of part; claude.ai takes file of 32 MiB at most.


func toSize(count: int): string =
  ## Spell count as WebAssembly does: seven bits to byte, lowest first, high bit while more come.
  var rest = count
  while rest >= 128:
    result.add char(rest mod 128 + 128)
    rest = rest div 128
  result.add char(rest)


func header*(bytes: int): string =
  ## Spell start of module whose custom section holds so many bytes, which follow it.
  const name = toSize(5) & "model"
  "\0asm\1\0\0\0" & "\0" & toSize(name.len + bytes) & name


func constructVersion(text: string): string {.compileTime.} =
  ## Construct name of text from its letters, by hash FNV-1a of 32 bits.
  ##   Compiler reckons it alike for both backends, while `hash` of library differs between them.
  var hash = 2_166_136_261'u32
  for letter in text: hash = (hash xor uint32(letter)) * 16_777_619'u32
  hash.toHex.toLowerAscii


func constructParts(): seq[tuple[name: string, first, bytes: int]] {.compileTime.} =
  ## Construct list of parts: name of each, and which bytes of model it holds.
  ##   Part that holds stress is named by its text, so no browser keeps old one for new one.
  ##     Rest keeps its names, so new part of stress costs visitor that file alone.
  for first in countup(0, BYTES_MODEL - 1, BYTES_PART):
    let
      bytes = min(BYTES_PART, BYTES_MODEL - first)
      version =
        if first + bytes <= BYTES_STORE: VERSION_MODEL
        else: VERSION_MODEL & "-" & constructVersion(TEXT_STRESS)
    result.add (&"model-{version}.part{result.len}.wasm", first, bytes)

const PARTS* = constructParts()  ## List parts of model, in order.
