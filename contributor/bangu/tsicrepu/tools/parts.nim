## Put part that tells stress behind model, so that one file holds both.
##   Model is file of store, and part stands in repository as text (`app/teaching/stress.txtpb`).
##     So better part takes no new release of model, which holds 131 MB.
##   ONNX is format of Protocol Buffers, whose readers join two messages where their bytes meet.
##     So file of both is bytes of model, then those of part.
##   Cost: `protoc` runs for each subcommand that hears, and each file of both takes 131 MB on disk.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, os, osproc, strutils]

import ./[recordings, writes]


const  #  Fix paths of part and of its schema.
  PATH_PART* = "app" / "teaching" / "stress.txtpb"  ## Name part, as text.
  DIRECTORY_SCHEMA = "app" / "teaching"  ## Name folder of schema.
  SCHEMA = "network.proto"  ## Name schema of ONNX, as far as this project reads it.
  MESSAGE = "tsicrepu.Network"  ## Name message that whole file is.
  HEADER = """
# Part of model that tells stress, which `tools/parts.nim` puts behind file of model.
#   `nim r tools/build.nim stress` wrote it, and `app/teaching/stresses.nim` says what it does.
#   Text format of ONNX, by schema `app/teaching/network.proto`, as `protoc` prints it.

"""
    ## Open text of part.
  ENDING = ".onnx"  ## Close name of file of both.
  DIGITS_DIGEST = 16  ## Fix digits of digest of part that name of file of both holds.


proc convert(way, source, target: string): bool =
  ## Turn text of part into bytes, or bytes into text, as `way` says.
  ##   `protoc` says nothing where disk is full, so `cat` writes what it gives.
  let command = ["protoc", "--" & way & "=" & MESSAGE, "--proto_path=" & DIRECTORY_SCHEMA, SCHEMA]
      .quoteShellCommand & " < " & quoteShell(source) & " | cat > " & quoteShell(target)
  execCmd(["bash", "-o", "pipefail", "-c", command].quoteShellCommand) == 0


proc writePart*(part, path: string): bool =
  ## Write bytes of part as text, under header that says what it is.
  ##   Old text stands until new one is whole.
  let
    text = part & ".txtpb"
    copy = path & ".part"
  defer: removeFile(text)
  result = "decode".convert(part, text) and copy.writeWhole(HEADER, [text])
  if result: moveFile(copy, path)


proc completeModel*(path, directory: string): Option[string] =
  ## Give path of file with model, then part; none on failure.
  ##   Name holds digests of both, so no other pair ever serves in its place.
  ##     Name never changes, so file that lacks bytes is made anew, where it would serve for good.
  ##   Each file with other part goes, since each takes 131 MB.
  ##     Cost: run that still opens such file then fails, while one that opened it goes on.
  createDir(directory)
  for opening in ["stress-", "whole-"]: removeLeft(directory, opening)
  let  # Two runs share none.
    part = directory / ("stress-" & $getCurrentProcessId())
    copy = directory / ("whole-" & $getCurrentProcessId())
  defer: removeFile(part)
  if not "encode".convert(PATH_PART, part): return
  let
    ending = "-" & part.digest[0..<DIGITS_DIGEST] & ENDING
    whole = directory / (path.digest & ending)
  for file in walkFiles(directory / ("*" & ENDING)):
    if not file.endsWith(ending): discard file.tryRemoveFile  # Run beside this one can be first.
  if not whole.fileExists or whole.getFileSize != path.getFileSize + part.getFileSize:
    if not copy.writeWhole(files = [path, part]): return
    moveFile(copy, whole)
  some(whole)
