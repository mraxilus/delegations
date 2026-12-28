## Compose what program for Windows carries beside itself, for driver's `windows` and `wine`.
##   Pure over text, so suite reads it on both backends; compiler, zip and Wine stay in driver.
##   Module of its own for reason `declarations.nim` gives: driver compiles no project code.

{.experimental: "strictFuncs".}

import std/[math, strutils]


const DENSITY_WHOLE = 96  ## Name dots to inch at which Windows calls scale of screen 100%.


func versionPackage*(package: string): string =
  ## Read version out of package description; empty where none stands.
  for line in package.splitLines:
    let parts = line.split('=', maxsplit = 1)
    if parts.len == 2 and parts[0].strip == "version": return parts[1].strip(chars = {' ', '"'})
  ""


func densityScreen*(scale: string): int =
  ## Give scale of screen, as `1.5`, in dots to inch, which registry of Windows holds it as.
  int(round(float(DENSITY_WHOLE) * scale.parseFloat))


func readme*(version, source: string): string =
  ## Compose text for person who opens zip, in lines that every editor of Windows breaks.
  ("""
PGA Visualiser """ & version & """ for Windows (64-bit)

1. Extract the whole folder. The program needs the folder "fonts" beside it.
2. Start pga_visualiser.exe. Nothing is installed.
3. Windows can say that it does not know the publisher, since the file is not
   signed. Choose "More info", then "Run anyway".

It needs a graphics driver with OpenGL 3.3 or later.
It follows the display scale of Windows, as 150%.
To remove the program, delete the folder.

LICENSE.md holds the licence of the program, and the folder "licences" holds
those of the parts that others wrote. Each font file names its own licence.
Source: """ & source & """

""").replace("\n", "\r\n")
