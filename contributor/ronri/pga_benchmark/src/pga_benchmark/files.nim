## Write files that somebody keeps: those that verb records in git, and pages that go up.
##   File that verb copies into git counts too, since nobody reads it between both writes.
##   Each other file of `build/` takes plain `writeFile`; tool side only.

{.experimental: "strictFuncs".}


proc fclose(file: File): cint {.importc, header: "<stdio.h>".}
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
