## Write recording into its file as recorder does, for suites that read one back.
##
##   Library writes each piece as it comes, and never whole recording, so this sits beside laws
##       (Article IX.11). It is no suite itself.

{.experimental: "strictFuncs".}

import ../capture/[pieces, recordings]


func written*(recording: Recording): tuple[file: string, ends: seq[int]] =
  ## Write recording as recorder does, and say where each piece ends.
  ##   Bands and films go first, since things that came speak of them.
  result.file = LINE_FORMAT
  for is_told_of in [true, false]:
    for list in recording.fields:
      if (list is seq[Band] or list is seq[Film]) == is_told_of:
        for thing in list:
          result.file.add thing.toPiece
          result.ends.add result.file.len
