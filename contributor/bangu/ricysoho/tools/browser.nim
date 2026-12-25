## pilno ro cipra pe le vi selgu'a ge'u zi'e poi fasnu ne'i lo tcidu be lo papri ku'o ta'i lo minde
##     po'u `drive`
##   .i zbasu le samtci
##   .i fanva ro cipra pe `tests/browser/` fi `JavaScript`
##   .i ciska lo selci'a poi lo cipra cu tcidu ke'a gi'e kansa le seldu'a be le jbezba
##   .i pilno ro cipra ne'i `headless Chromium` to `drive.nim` toi
##
##   |-------------|------------------------------------------------------------------------------|
##   | lo fancu    | lo smuni                                                                     |
##   |-------------|------------------------------------------------------------------------------|
##   | `compileJs` | fanva pa datnyvei fi `JavaScript` ta'i le samtci poi selbe'i                 |
##   | `runDrive`  | zbasu je pilno ro cipra ne'i `Chromium`                                      |
##   |             | .i li 1 va'o lo nu fliba                                                     |
##   |-------------|------------------------------------------------------------------------------|
##
## ni'o le cipra pe lo mivyselci'a cu rapfau ne'i pa papri poi lo javni pe lo selvau be ke'a cu to'e
##     curmi ro gunka
##   .i se ki'u bo lo cilta pe le papri cu basti le gunka pe le tcidu ta'i le samtci va'o lo nu le
##       papri cu to'e curmi lo gunka
##
## ni'o ro cipra pe le samtci cu fasnu ne'i pa papri pe vo'a ge'u zi'e noi cpacu le cipra po'o
##     sepi'o lo judri be le cipra
##   .i ro cipra cu vasru le cripu ta'i le samtci poi selbe'i
##   .i ki'u bo ro samtci poi `Nim` fanva ke'a punji ro fancu pe vo'a lo stuzi poi ro da ka'e pilno
##       ke'a
##   .i pa boi remoi samtci ne'i pa papri cu basti ro fancu pe le pamoi ge'u zi'e poi ke'a .e pa
##       fancu pe le remoi cu selcme pa cmene
##   .i le gunka pe le cipra pe lo mivyselci'a cu selkra le judri ta'i lo nu le gunka pe le samtci
##       cu selkra le judri be le samtci
##
## ni'o lo selfinselci'a pe le cipra pe lo mivyselci'a cu vasru pa valsi poi galfi lo pu valsi
##   .i pa datselci'a cu jorne lo jufra pe `Tatoeba`
##   .i le jbezba cu dunda le selci'a be fi `NIF` be'o pe ro selci'a ta'i lo nu `readTextParts`
##       dunda lo pagbu be lo selci'a poi mulseltcidu
##   .i le flalu pe `test_live.nim` cipra lo du'u lo mivyselci'a cu mintu le pagbu
##
## ni'o ro selci'a cu datnyvei gi'e vasru pa lerpoi
##   .i se ki'u bo no tarmi be lo datni cu zvati lo jbini be le sabji samtci .e le papri
##
## ni'o `Chromium` poi selpli cu du lo selcme be `LOJBAN_CHROMIUM`
##   .i va'o lo drata `Chromium` poi selpli cu du `headless shell` pe `Chrome for Testing` ge'u zi'e
##       noi `koch fetch-assets` cpacu ke'a lo sorcu pe `delegations` zi'e noi se kalri ne'i
##       `build/chromium/`

{.experimental: "strictFuncs".}

import std/[os, osproc, strutils]

import ../src/ricysoho/[live, nif, prose]
import ../tests/browser/skeleton
import ../tests/sample_tatoeba/sentences
import ./drive


const  # lo stodi pe le sabji samtci .e le cipra
  PATH_BRIDGE* = "src" / "javascript" / "bridge.nim"
    ## le datnyvei poi jarco le genturfa'i `JavaScript`
  PATH_SCRIPT* = "build" / "ricysoho.js"
    ## le samtci poi lo minde po'u `javascript` zbasu ke'a le cripu
  ROOT_SERVED = "build"
    ## lo vasru poi le sabji samtci cu sabji ke'a
    ##   .i ro datnyvei ne'i le vasru cu se sabji sepi'o lo judri be vo'a
  DIRECTORY_DRIVE = ROOT_SERVED / "drive"  ## lo vasru be ro samtci .e ro selci'a pe lo cipra
  DIRECTORY_LIVE = DIRECTORY_DRIVE / "live"
    ## lo vasru be lo selci'a pe le cipra pe lo mivyselci'a ge'u ge'u .e le selci'a be fi `NIF` be'o
    ##     pe ro le selci'a
  MODE_REFUSED = "refused"
    ## lo tadji be lo papri poi lo javni pe lo selvau be ke'a cu to'e curmi ro gunka
  POLICY_REFUSED = ("Content-Security-Policy", "worker-src 'none'")
    ## lo sedli'i pe lo papri pe `MODE_REFUSED`
    ##   .i le sedli'i cu to'e curmi ro gunka ta'i lo nu lo javni pe lo papri cu ka'e to'e curmi ro
    ##       gunka
  SUITES = [("suite_script", ""), ("suite_live", ""), ("suite_live", MODE_REFUSED)]
    ## ro cipra pe `tests/browser/` ge'u .e lo tadji poi le papri cu dunda ke'a
    ##   .i le cipra pe lo mivyselci'a cu fasnu re roi gi'e pa roi fasnu ne'i lo papri poi to'e
    ##       curmi lo gunka
  PATH_KOCH = ".." / ".." / ".." / "koch.nim"
    ## le jitro samtci pe `delegations` ge'u zi'e poi le vi samtci cu cpedu `Chromium` ke'a
  FILE_CHROMIUM = "chrome-headless-shell-linux64-153.0.8010.12.zip"
    ## `headless shell` pe `Chrome for Testing 153.0.8010.12` ta'i le cmene poi lo sorcu pe
    ##     `delegations` dunda ke'a
    ##   .i le cmene cu vasru lo farvi namcu to `ARCHIVES` pe `curator/overseer/src/assets.nim` toi
  DIRECTORY_CHROMIUM = ROOT_SERVED / "chromium"
    ## lo vasru poi `Chromium` pe le sorcu cu se kalri ne'i ke'a
  PATH_CHROMIUM_UNPACKED = DIRECTORY_CHROMIUM / "chrome-headless-shell-linux64" /
    "chrome-headless-shell"
    ## le samtci pe `Chromium` ge'u zi'e noi zvati le vreji poi se kalri
  SENTENCES_LIVE = 12
    ## lo du'u xo kau jufra pe `Tatoeba` seljo'e fi pa selci'a pe le cipra pe lo mivyselci'a
    ##   .i le samtci cu tcidu ro valsi ta'i pa pagbu gi'e nitcu lo temci poi pilji li ji'i 37 le
    ##       temci pe le jbezba ku'o gi'e tcidu le selci'a re roi
  TEXTS_LIVE = [
    # zo si vimcu zo cadzu .e zo do .e zo .i
    "mi klama .i do cadzu si si si ko",  # `CLL 19.13`
    # zo li'u rinka lo nu lo jufra poi se lidne zo lu rapseltcidu
    "lu mi klama .i do cadzu li'u .i ko",  # `CLL 19.9`
    "zoi gy. café \u{1F600} .gy. cu melbi .i mi klama .i do cadzu si si si ko",
      # le selci'a be fi `NIF` cu vasru pa lerfu poi zmadu `U+FFFF` ku'o pu pa nu katna
      #   .i zo zoi sitna le lerfu to `CLL 19.10` toi
      #   .i `\u{1F600}` basti le lerfu ki'u lo nu no lertai poi le vi selgu'a cu benji ke'a pixra
      #       le lerfu to `Article X.8` toi
    "mi su do .i ko",  # zo su fanmo le selci'a poi lidne zo su to lo seljdi bu'u `#859` toi
    "lo'u mi su do le'u .i ko",  # ca lo nu zo le'u klama kei zo su se sitna to `CLL 19.9` toi
  ]
    ## lo selfinselci'a pe le cipra pe lo mivyselci'a
    ##   .i ro le selci'a cu vasru pa valsi poi galfi lo pu valsi



#[ ni'o ni'o ni'o lo nu zbasu ]#

proc compileJs*(source, output: string, defines: openArray[string] = []): int =
  ## fanva pa datnyvei fi `JavaScript` sepi'o `-d:release` ta'i le samtci poi selbe'i gi'e dunda lo
  ##     famna'u pe le fanva
  ##   .i le fanva cu du le fanva poi fanva le vi jitro samtci
  ##   .i le fanva cu no roi du lo datfanva poi selcme `nim` gi'e selvau `PATH`
  createDir(output.parentDir)
  var arguments = @["js", "--hints:off", "-d:release", "--out:" & output]
  for define in defines: arguments.add "-d:" & define
  arguments.add source
  let process = startProcess(getCurrentCompilerExe(), args = arguments, options = {poParentStreams})
  result = process.waitForExit
  process.close
  if result != 0: stderr.writeLine "Compile of `" & source & "` failed; got exit `" & $result & "`."


proc writeTextsLive() =
  ## ciska ro selci'a pe le cipra pe lo mivyselci'a ge'u ge'u .e le selci'a be fi `NIF` be'o poi le
  ##     jbezba cu dunda ke'a le selci'a
  ##   .i ro le selci'a cu zvati pa drata datnyvei poi vasru pa lerpoi po'o
  removeDir(DIRECTORY_LIVE)
  createDir(DIRECTORY_LIVE)
  var sentences: seq[string]
  # va'o lo nu pilno lo katna kei ro jufra cu selfu'i
  for k in 0 ..< SENTENCES_LIVE: sentences.add SENTENCES_TATOEBA[k].text
  let texts = @TEXTS_LIVE & @[sentences.join(" .i ")]
  for k in 0 ..< texts.len:
    writeFile(DIRECTORY_LIVE / $k & ".text", texts[k])
    writeFile(DIRECTORY_LIVE / $k & ".nif", readTextParts(texts[k]).reading.toNifParts)
  writeFile(DIRECTORY_LIVE / "count.text", $texts.len)



#[ ni'o ni'o ni'o lo nu jitro ]#

proc findChromium(): string =
  ## dunda le samtci pe `Chromium`
  ##   .i le samtci cu du lo selcme be `VARIABLE_CHROMIUM`
  ##   .i va'o lo drata le samtci cu du lo se sabji be le sorcu be'o poi se kalri
  ##   .i lo kunti lerpoi va'o lo nu le re krasi cu dunda no samtci
  let named = getEnv(VARIABLE_CHROMIUM)
  if named.len > 0:
    if named.fileExists: return named
    stderr.writeLine "Chromium `" & VARIABLE_CHROMIUM & "` names should exist; got `" & named & "`."
    return ""
  let (output, code) = execCmdEx(
    "nim r --hints:off --warnings:off " & quoteShell(PATH_KOCH) & " fetch-assets " & FILE_CHROMIUM)
  if code != 0:
    stderr.writeLine "Chromium should come from `" & VARIABLE_CHROMIUM & "`, or from store of " &
      "repository, which `koch fetch-assets` serves as `" & FILE_CHROMIUM & "`; got exit `" &
      $code & "`: " & output.strip
    return ""
  removeDir(DIRECTORY_CHROMIUM)
  createDir(DIRECTORY_CHROMIUM)
  let
    archive = output.strip.splitLines[^1]  # lo judri poi le sorcu cu sabji le vreji bu'u ke'a
    (unpacked, code_unzip) = execCmdEx(
      "unzip -q " & quoteShell(archive) & " -d " & quoteShell(DIRECTORY_CHROMIUM))
  if code_unzip != 0:
    stderr.writeLine "Archive of Chromium should unpack; got exit `" & $code_unzip & "`: " &
      unpacked
    return ""
  PATH_CHROMIUM_UNPACKED


proc runSuite(chromium, name, mode: string): int =
  ## pilno pa cipra ne'i pa papri pe le cipra
  ##   .i le papri cu dunda pa tadji le cipra sepi'o pa ckaji pe `body`
  ##   .i ciska ro linji poi le cipra cu cusku ke'a
  ##   .i dunda li 1 va'o lo nu le cipra cu fliba
  let
    script = "<script src=\"/drive/" & name & ".js\"></script>"
    headers = (if mode == MODE_REFUSED: @[POLICY_REFUSED] else: @[])
    run = chromium.runPage(SKELETON_PAGE[0] & name & SKELETON_PAGE[1] & mode &
      SKELETON_PAGE[2] & script & SKELETON_PAGE[3], ROOT_SERVED, headers)
  for line in run.lines: echo line
  if run.code != 0:
    stderr.writeLine "Suite `" & name & "` should pass in Chromium; got code `" & $run.code & "`."
    return 1


proc runDrive*(): int =
  ## zbasu le samtci .e lo cipra gi'e ciska lo selci'a pe lo cipra
  ##   .i ba bo pilno ro cipra ne'i `Chromium`
  ##   .i dunda li 1 va'o lo nu su'o nu zbasu .a su'o cipra cu fliba
  if compileJs(PATH_BRIDGE, PATH_SCRIPT) != 0: return 1
  for name in ["suite_script", "suite_live"]:
    if compileJs("tests" / "browser" / name & ".nim", DIRECTORY_DRIVE / name & ".js",
        ["testing"]) != 0:
      return 1
  writeTextsLive()
  let chromium = findChromium()
  if chromium.len == 0: return 1
  for (name, mode) in SUITES: result = max(result, chromium.runSuite(name, mode))
