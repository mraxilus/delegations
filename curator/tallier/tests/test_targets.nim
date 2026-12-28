discard """
action: run
cmd: "nim c --hints:off -d:testing -d:nimUnittestOutputLevel:PRINT_FAILURES $options $file"
"""
## Test that import builds where it cannot count, i.e. for Windows and macOS, and names routines
##     under flags that change how they are spelled.
##   Compiler makes C for each system here, with no linker of it, so nothing runs.
##     So choice of module and each type is held, and figures there stay untried.
##   Program that names routines runs here, on Linux.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[os, osproc, strutils, unittest]


const
  FOLDER_PROGRAMS = currentSourcePath().parentDir / "programs"
  PATH_PROGRAM = FOLDER_PROGRAMS / "stopped.nim"
    ## Locate program that imports tallier and can start it.
  SYSTEMS = ["windows", "macosx", "linux"]  ## List systems, last of which holds test itself.
  SECONDS_FLOWN = 60  ## Bound program that hangs under fault, and ends in under 1 s without it.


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


  test "each build names routine behind copy, and stripped one names nobody":
    let folder = getTempDir() / "tallier_named_" & $getCurrentProcessId()
    for (flags, expected) in [
      ("-d:release", "callers 10 start= ∧ copyOuter"),
      ("-d:release -d:lto", "callers 10 start= ∧ copyOuter"),
      ("-d:release --debugger:native", "callers 10 start= ∧ copyOuter"),  # names as C++ does
      ("-d:release --backend:cpp", "callers 10 start= ∧ copyOuter"),
      ("--stackTrace:off", "callers 10 start= ∧ copyOuter"),
      ("-d:release --passL:-s", "callers"),
    ]:
      let (output, code) = execCmdEx(
        "nim c -r --hints:off --warnings:off " & flags & " --nimcache:" & quoteShell(folder) &
          " -o:" & quoteShell(folder / "named") & " " & quoteShell(FOLDER_PROGRAMS / "named.nim")
      )
      checkpoint flags & ": " & output
      check code == 0
      check output.strip == expected
      removeDir(folder)


  test "copy in `finally` is made, counted and named while exception flies, on each thread":
    # Trace that looks at flag of exception holds its lock for good, so time bounds program.
    let folder = getTempDir() / "tallier_flown_" & $getCurrentProcessId()
    for flags in ["-d:release", "--stackTrace:on"]:
      let (output, code) = execCmdEx(
        "nim c --hints:off --warnings:off " & flags & " --nimcache:" & quoteShell(folder) &
          " -o:" & quoteShell(folder / "flown") & " " &
          quoteShell(FOLDER_PROGRAMS / "flown.nim") & " && timeout " & $SECONDS_FLOWN & " " &
          quoteShell(folder / "flown")
      )
      checkpoint flags & ": " & output
      check code == 0
      check output.strip == "12288 made, 12288 named, 4096.0 after"
      removeDir(folder)


  test "child of program ends, though thread of its parent traced copy as it forked":
    let
      folder = getTempDir() / "tallier_forked_" & $getCurrentProcessId()
      (output, code) = execCmdEx(
        "nim c -r --hints:off --warnings:off -d:release --nimcache:" & quoteShell(folder) &
          " -o:" & quoteShell(folder / "forked") & " " &
          quoteShell(FOLDER_PROGRAMS / "forked.nim")
      )
    checkpoint output
    check code == 0
    check output.strip == "600 of 600 children ended"
    removeDir(folder)


  test "stack that trace knows keeps its name where kernel gives no more memory":
    let folder = getTempDir() / "tallier_starved_" & $getCurrentProcessId()
    for flags in ["-d:release", "--stackTrace:on"]:
      let (output, code) = execCmdEx(
        "nim c -r --hints:off --warnings:off " & flags & " --nimcache:" & quoteShell(folder) &
          " -o:" & quoteShell(folder / "starved") & " " &
          quoteShell(FOLDER_PROGRAMS / "starved.nim")
      )
      checkpoint flags & ": " & output
      check code == 0
      check output.strip == "9000 known, 200 new, named in part: true\n" &
        "bytes whole: true, error kept: true, growth whole: true"
      removeDir(folder)


  test "library names its own routines, in program that holds tallier too":
    # Found by reviewer on 2026-12-24: it looked for them in file of program, and named others.
    let
      folder = getTempDir() / "tallier_library_" & $getCurrentProcessId()
      command = "nim c --hints:off --warnings:off -d:release --nimcache:" & quoteShell(folder)
      source = quoteShell(FOLDER_PROGRAMS / "named.nim")
      (path_program, path_library) = (folder / "named", folder / "named.so")
      (output, code) = execCmdEx(
        command & " -o:" & quoteShell(path_program) & " " & source & " && " &
          command & "_library --app:lib -o:" & quoteShell(path_library) & " " & source & " && " &
          quoteShell(path_program) & " " & quoteShell(path_library)
      )
    checkpoint output
    check code == 0
    check output.strip == "callers 10 start= ∧ copyOuter"
    removeDir(folder)
    removeDir(folder & "_library")
