## Write files that somebody keeps: those that git holds, and pages that go up; tool side only.
##   File that next step of same verb reads takes plain `writeFile`, since that step reads it whole.

{.experimental: "strictFuncs".}


proc fclose(file: File): cint {.header: "<stdio.h>", importc.}
  ## Close file, with answer 0 where system took each byte of it.
  ##   `close` of standard library drops that answer (STYLE.md §7). `flushFile` would raise on it
  ##     under flag for whole project, and that flag renames symbols in script of page.


proc writeKept*(path, text: string) =
  ## Write file that somebody keeps, or raise where system could not take it whole.
  ##   `writeFile` tells nobody where full disk cuts last 4,095 bytes.
  let file = open(path, fmWrite)
  try: file.write text
  except IOError:
    file.close
    raise
  if file.fclose != 0:
    raise newException(IOError, "Disk could not take whole file; got `" & path & "`.")
