## Write files that somebody keeps: those that git holds, and pages that go up; tool side only.
##   File that next step of same verb reads takes plain `writeFile`, since that step reads it whole.

{.experimental: "strictFuncs".}


proc writeKept*(path, text: string) = writeFile(path, text)
  ## Write file that somebody keeps.
