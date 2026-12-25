## spuda ro minde pe le vi selgu'a
##   .i le minde cu selpli sepi'o `nim r tools/build.nim <command>` bu'u le vasru pe le vi selgu'a
##
##   |----------------|----------------------------------------------------------------------------|
##   | lo minde       | lo jalge                                                                   |
##   |----------------|----------------------------------------------------------------------------|
##   | `page`         | zbasu le papri pe lo nu ciska fi `pages/editor.html` ne'i `build/`         |
##   |                | .i le papri cu vasru lo lertai poi lo sorcu cu sabji ke'a                  |
##   |                | .i le papri cu vasru le samtci ne'i le mintu datnyvei                      |
##   |                | .i `tools/page.nim` zbasu le papri                                         |
##   | `translations` | cpacu `Alice`                                                              |
##   |                | .i punji le prosa `build/translations/`                                    |
##   |                | .i karbi le snina'u le stosni                                              |
##   | `drive`        | zbasu le papri gi'e jitro ro cipra pe `tests/browser/`                     |
##   |                | .i ro le cipra cu fasnu ne'i `headless Chromium`                           |
##   |                | .i crepu le tropapri poi `koch drive` ciska ke'a                           |
##   |                | .i `tools/browser.nim` gasnu le vi minde                                   |
##   | `system`       | cusku lo bakfu poi lo minde .e lo cipra cu nitcu ke'a                      |
##   |                | .i ro linji cu cusku pa bakfu                                              |
##   |----------------|----------------------------------------------------------------------------|
##
## ni'o le jitro samtci cu sisti sepi'o li 0 va'o lo nu le minde cu mulno
##   .i le jitro samtci cu sisti sepi'o li 1 va'o lo nu le minde cu fliba
##   .i le jitro samtci cu sisti sepi'o li 2 va'o lo nu lo nu pilno cu srera
##
## ni'o le jitro samtci cu cpacu no bakfu
##   .i ki'u bo `koch list-packages` pilno le minde po'u `system` pu lo nu `Atlas` punji le bakfu
##   .i se ki'u bo ro drata minde cu se gasnu pa sepli samtci
##   .i le sepli samtci cu se fanva sepi'o le samtci poi fanva le vi jitro samtci
##
## ni'o `ricysoho` ponse le minde po'u `head`
##   .i ki'u bo le genturfa'i cu ralte le liste poi le vi selgu'a cu tcidu ke'a
##
## ni'o jdima fa lo nu le jitro samtci cu selpli bu'u le vasru pe le vi selgu'a
##   .i ki'u bo ro judri vi cu selkra le vasru

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[os, osproc]


const  # lo stodi pe lo minde
  USAGE = "Usage: nim r tools/build.nim <page|translations|drive|system>\n"
    ## le selci'a poi selsku va'o lo nu lo nu pilno cu srera
  SYSTEM = [
    ("lojban-common",
      "word lists of Logical Language Group, read by `page`, `drive` and suites"),
    ("coreutils",
      "`sha256sum`, which `page` and `translations` check digest with, and `sleep`, which " &
      "fake of Chromium of `test_drive.nim` blocks in"),
    ("curl",
      "fetcher of pages, which verb `translations` fetches Alice with, and fake of Chromium " &
      "of `test_drive.nim` reports end of run with"),
    ("unzip", "unpacker of archive of Chromium, which store serves and verb `drive` drives"),
    ("libbrotli1", "decoder of `woff2`, which `koch drive` reads font faces of page through"),
  ]
    ## lo bakfu poi lo minde cu nitcu ke'a
    ##   .i ro le bakfu cu kansa lo krinu to `Article II.8` toi
    ##   .i lo minde po'u `system` cusku lo cmene po'o



#[ ni'o ni'o ni'o lo minde ]#

proc runProgram(source: string, arguments: openArray[string] = []): int =
  ## fanva pa sepli samtci gi'e pilno ri gi'e dunda lo famna'u pe ri
  ##   .i le fanva cu no roi du lo datfanva poi selcme `nim` gi'e selvau `PATH`
  ##   .i ro samtci cu ponse pa vasru pe vo'a ne'i `nimcache/`
  ##   .i ki'u bo le fadni vasru pe le fanva cu se pilno ro fukpi be le sorcu
  let process = startProcess(getCurrentCompilerExe(),
      args = @["r", "--hints:off", "--warnings:off", "--nimcache:nimcache/" & source.splitFile.name,
        source] & @arguments,
      options = {poParentStreams})
  result = process.waitForExit
  process.close


proc main(): int =
  ## gasnu le minde poi le pamoi sumti cu cmene ke'a
  ##   .i le pagbu poi cuxna lo minde cu selkra `case paramStr(1)` ta'i lo nu `koch` tcidu le pagbu
  ##   .i `koch` cpacu `drive` .e `system` le pagbu po'o to `test_driver.nim` toi
  if paramCount() != 1:
    stderr.write USAGE
    return 2
  case paramStr(1)
  of "page": runProgram("tools/page.nim", ["page"])
  of "translations": runProgram("tools/page.nim", ["translations"])
  of "drive": runProgram("tools/browser.nim")
  of "system":
    for (name, _) in SYSTEM: echo name
    0
  else:
    stderr.write USAGE
    2


when isMainModule:
  quit main()
