discard """
action: run
cmd: "nim c --hints:off -d:testing -d:nimUnittestOutputLevel:PRINT_FAILURES $options $file"
"""
## Test that import builds where it cannot count, i.e. for Windows and macOS.
##   Compiler makes C for each system here, with no linker of it, so nothing runs.
##     So choice of module and each type is held, and figures there stay untried.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[os, osproc, strutils, unittest]


const
  PATH_PROGRAM = currentSourcePath().parentDir / "programs" / "stopped.nim"
    ## Locate program that imports tallier and can start it.
  SYSTEMS = ["windows", "macosx", "linux"]  ## List systems, last of which holds test itself.


suite "Internal: Targets":
  test "import builds for each system, and wraps nothing where linker is not known to":
    for system in SYSTEMS:
      let
        folder = getTempDir() / "tallier_targets_" & system & "_" & $getCurrentProcessId()
        (output, code) = execCmdEx(
          "nim c --hints:off --compileOnly -d:release -d:is_imported --os:" & system &
            " --nimcache:" & quoteShell(folder) & " " & quoteShell(PATH_PROGRAM)
        )
      checkpoint system & ": " & output
      check code == 0
      var has_wrapper = false
      for path in walkFiles(folder / "*.c"):
        if "__wrap_memcpy" in readFile(path): has_wrapper = true
      check has_wrapper == (system == "linux")
      removeDir(folder)
