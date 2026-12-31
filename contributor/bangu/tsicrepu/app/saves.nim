## Save each file that person keeps, and leave what stood at its path until new one is whole.
##   `writeFile` drops last answer of system, so full disk could cut end of file with no word of it.
##     `glazier/saves` asks for that answer, and gives it back (STYLE.md §7).
##     Cost: file under way takes room beside old one, as model of 131 MB does.
##     Cost: program that is killed as it saves leaves that file, as `glazier_1.part`, and nothing
##         removes it, since other program can still write one of that name.
##   Programs here end on `IOError`, so failure is raised as one.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, oserrors]

import glazier/saves


proc save*[B: byte | char](path: string, bytes: openArray[B]) =
  ## Save bytes as file at path; raise `IOError` where system did not take each of them.
  var save = initSave(path)
  save.add bytes
  let failure = save.finish
  if failure.isSome:
    raise newException(IOError, "File `" & path & "` should be saved whole; got `" &
        failure.get.osErrorMsg & "`.")
