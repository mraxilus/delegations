## Write each file that build script makes whole, or leave none and say why.
##   `writeFile` and `close` drop last answer of system, so full disk could cut end of file with no
##       word of it (STYLE.md §7).
##     `fclose` of C gives that answer.
##   Build script imports no package, so it cannot save through `glazier/saves`.
##     `app/saves.nim` does so for programs that restore packages.
##     Cost: file that stood at path is gone where disk refuses new one, so caller that keeps old
##         one writes beside it, then moves file.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/os


proc fclose(file: File): cint {.header: "<stdio.h>", importc.}
  ## Close file, with answer 0 where system took each byte.


proc writeWhole*(path: string; bytes = ""; files: openArray[string] = []): bool =
  ## Write bytes, then those of each file, as one file at path; tell whether it stands there whole.
  var
    file: File
    reason: string
  try:
    file = open(path, fmWrite)
    file.write bytes
    for source in files: file.write readFile(source)
  except IOError: reason = getCurrentExceptionMsg()
  if not file.isNil and file.fclose != 0 and reason.len == 0: reason = osErrorMsg(osLastError())
  if reason.len == 0: return true
  stderr.writeLine "File `" & path & "` should be written whole; got `" & reason & "`."
  discard path.tryRemoveFile
