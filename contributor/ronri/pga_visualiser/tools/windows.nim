## Compose what program for Windows carries beside itself, and list runs that drive it there.
##   Pure over text, so suite reads it on both backends; `glazier` holds compiler, zip and Wine.
##   Module of its own for reason `declarations.nim` gives: build script compiles no project code.

{.experimental: "strictFuncs".}

import std/strutils


type RunDriven* = tuple  ## Define one scripted run of window, as this host and Windows take it.
  name: string
  settings: seq[string]  ## Give settings of its environment, as `NAME=value`.
  flags: seq[string]


func runsWindows*(runs: seq[RunDriven]): seq[RunDriven] =
  ## Add to runs of every system one that only Windows can take, whose mouse program can move.
  ##   It shows its window, since Windows gives mouse to none that is hidden.
  runs & (
    name: "--drive-outside", settings: default(seq[string]),
    flags: @["--drive-outside", "--frames:2000"],
  )


func toLines*(runs: seq[RunDriven]): string =
  ## Write one run on each line, settings first, as job `drive-windows` of repository reads them.
  ##   Blank alone parts two words there, so no word may hold one.
  for run in runs:
    let words = run.settings & run.flags
    for word in words:
      doAssert word.len > 0 and not word.contains(Whitespace),
        "Word of run must hold no blank; got `" & word & "`."
    result.add words.join(" ") & "\n"


func licenceFaces*(source, licence: string): string =
  ## Compose licence of font faces that source of Dear ImGui holds, as their terms ask for it.
  ##   Source gives notice of each in one comment, and its own licence has terms of both, MIT's.
  const
    opening = "// MIT License / "
    terms = "Permission is hereby granted"
  for line in source.splitLines:
    if line.toLowerAscii.startsWith(opening.toLowerAscii): result.add line[opening.len..^1] & "\n"
  let at = licence.find(terms)
  doAssert result.len > 0 and at >= 0,
    "Dear ImGui must give notice of its font faces, and terms of MIT; got `" & result & "`."
  result = "The MIT License (MIT)\n\n" & result & "\n" & licence[at..^1]


func readme*(version, source: string): string =
  ## Compose text for person who opens zip; `glazier` gives its lines ends of Windows.
  """
PGA Visualiser """ & version & """ for Windows (64-bit)

1. Extract the whole folder. The program needs the folder "fonts" beside it.
2. Start pga_visualiser.exe. Nothing is installed.
3. Windows can say that it does not know the publisher, since the file is not
   signed. Choose "More info", then "Run anyway".

It needs a graphics build script with OpenGL 3.3 or later.
It follows the display scale of Windows, as 150%.
To remove the program, delete the folder.

LICENSE.md holds the licence of the program, and the folder "licences" holds
those of the parts that others wrote. Each font file names its own licence.
Source: """ & source & "\n"
