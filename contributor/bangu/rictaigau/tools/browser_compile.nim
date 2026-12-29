## fanva pa datnyvei fi `JavaScript` .a le jbezba
##   .i le zbasu be le papri .e le jitro be lo cipra cu pilno le vi datnyvei
##   .i ri sepli `browser.nim` ki'u lo nu `browser.nim` cu cpacu `page.nim`
##
## ni'o ti fukpi `tools/browser_compile.nim` pe `ricysoho` to `Article II.9` toi
##   .i ki'u bo pa selgu'a cu cpacu pa drata selgu'a tu'a lo nu tcidu po'o to `#1058D1 a` toi
##   .i ca lo nu `atlas.lock` cenba kei ti cpacu ro nu cikre le se fukpi

{.experimental: "strictFuncs".}

import std/[os, osproc]


proc compiled(source: string, arguments: openArray[string]): int =
  ## fanva pa datnyvei gi'e dunda lo famna'u pe le fanva
  ##   .i le fanva cu du le fanva poi fanva le vi jitro samtci
  ##   .i le fanva cu no roi du lo datfanva poi selcme `nim` gi'e selvau `PATH`
  let process = startProcess(getCurrentCompilerExe(), args = @arguments & @[source],
      options = {poParentStreams})
  result = process.waitForExit
  process.close
  if result != 0: stderr.writeLine "Compiler should compile `" & source & "`; it exits `" &
      $result & "`."


proc compileJs*(source, output: string, defines: openArray[string] = []): int =
  ## fanva pa datnyvei fi `JavaScript` sepi'o `-d:release` ta'i le samtci poi selbe'i gi'e dunda lo
  ##     famna'u pe le fanva
  createDir(output.parentDir)
  var arguments = @["js", "--hints:off", "-d:release", "--out:" & output]
  for define in defines: arguments.add "-d:" & define
  source.compiled(arguments)
