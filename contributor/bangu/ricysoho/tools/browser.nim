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

import std/[base64, json, os, osproc, strutils, tables]

import ../src/browser/tree
import ../src/ricysoho/[live, nif, prose, samples, terms]
import ../tests/browser/skeleton
import ../tests/sample_tatoeba/sentences
import ../tests/suites/corpora
import ./[browser_compile, drive, page]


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
  SUITES = [("suite_script", ""), ("suite_live", ""), ("suite_live", MODE_REFUSED),
      ("suite_points", ""), ("suite_tanru", "")]
    ## ro cipra pe `tests/browser/` ge'u .e lo tadji poi le papri cu dunda ke'a
    ##   .i le cipra pe lo mivyselci'a cu fasnu re roi gi'e pa roi fasnu ne'i lo papri poi to'e
    ##       curmi lo gunka
  DIRECTORY_TREE = DIRECTORY_DRIVE / "tree"
    ## lo vasru be lo se cipra pe le papri pe lo tricu
    ##   .i ji'a vasru lo pixra poi le jbezba cu dunda ke'a
  TEXTS_TREE = [
    "mi klama le zarci",
    "mi klama le",  # le jufra cu denpa lo sumti
    "mi klama le zarci .i do cu cu klama",  # pa srera be le gerna
    "mi si do klama zoi gy. a & <b> .gy. .i fa'o blah",  # `CLL 19.13` .e `CLL 19.15`
    "lo mlatu xyzzq cu klama\n\nmi klama\nle zarci",  # pa valsi cu srera
    "li 16 du .i li 5% cu du li $5",  # lo sinxa poi sinxa lo cmavo
    "coi \u{1F600} mi klama",  # pa lerfu poi zmadu `U+FFFF`
  ]
    ## lo cmalu se cipra pe le papri pe lo tricu
  WORDS_BOOK = 10_000
    ## lo ni pa clani se cipra cu vasru su'o valsi
    ##   .i ri selzba lo selci'agri to `corpora.nim` toi ki'u lo nu no selfi'i cu selra'e `git`
  PATH_COLLECTOR = "tools" / "drive" / "collector.nim"  ## le crepu be lo pixra pe le papri
  DIRECTORY_FONT_FACES = ROOT_SERVED / "font-faces"
    ## lo vasru poi `koch drive` tcidu ke'a
    ##   .i le vasru cu mintu `DIRECTORY_FONT_FACES` pe `font_stacks.nim` pe `curator`
  PATH_CONTROL = DIRECTORY_FONT_FACES / "control.html"
    ## le tropapri poi `koch drive` ciska ke'a pu lo nu `drive` fasnu
    ##   .i le tropapri cu na zasti bu'u lo bartu be `koch drive`
  PATH_WRITTEN = DIRECTORY_FONT_FACES / "written.json"
    ## lo se tcidu be le crepu be'o poi `koch drive` pilno ke'a
  PAGE_CONTROL = "control"  ## lo cmene poi `written.json` dunda ke'a le tropapri
  PAGE_TREE = "tree"  ## lo cmene poi `written.json` dunda ke'a le papri pe lo tricu
  DIRECTORY_FILES = "files"
    ## lo vasru poi zvati lo mlana be `written.json` gi'e vasru ro lertai poi le papri cu cusku ke'a
    ##   .i lo datnyvei pe ro lertai cu selcme lo snina'u pe lo stuzi pe le lertai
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


proc writeCasesTree() =
  ## ciska ro se cipra pe le papri pe lo tricu
  ##   .i ro se cipra cu ponse le selci'a .e `NIF` pe ro ju'agri ge'u .e le pixra poi le jbezba cu
  ##       dunda ke'a
  ##   .i le pixra cu claxu lo cmene be lo linji ki'u lo nu le papri po'o ka'e merli
  removeDir(DIRECTORY_TREE)
  createDir(DIRECTORY_TREE)
  var
    texts = @TEXTS_TREE
    book: seq[string]
    words = 0
  for (_, text) in SAMPLES: texts.add text
  for (_, text) in textsCorpora():
    if words >= WORDS_BOOK: break
    for span in text.paragraphs:
      book.add text[span]
      words += text[span].splitWhitespace.len
  texts.add book.join("\n\n")
  for k in 0 ..< texts.len:
    var nif, bars = ""
    for span in texts[k].paragraphs:
      let text = texts[k][span]
      var reader = initReaderLive()
      discard reader.push(text)
      discard reader.finish
      nif.add reader.toNif
      let
        parts = reader.toNif.toParts
        bounds = parts.bounds(text)
      for n in 0 ..< parts.len:
        bars.add parts[n].toHtmlBars(text, bounds[n], Language.English) &
            parts[n].toHtmlFaults(Language.English) & "\n"
    writeFile(DIRECTORY_TREE / $k & ".text", texts[k])
    writeFile(DIRECTORY_TREE / $k & ".nif", nif)
    writeFile(DIRECTORY_TREE / $k & ".bars", bars)
  writeFile(DIRECTORY_TREE / "count.text", $texts.len)



#[ ni'o ni'o ni'o lo nu jitro ]#

proc findChromium(): string =
  ## dunda le samtci pe `Chromium`
  ##   .i le samtci cu du lo selcme be `VARIABLE_CHROMIUM`
  ##   .i va'o lo drata le samtci cu du lo se sabji be le sorcu be'o poi se kalri
  ##   .i lo kunti lerpoi va'o lo nu le re krasi cu dunda no samtci
  let named = getEnv(VARIABLE_CHROMIUM)
  if named.len > 0:
    if named.fileExists: return named
    stderr.writeLine "le datnyvei poi `" & VARIABLE_CHROMIUM & "` cu judri ke'a cu bilga lo ka " &
        "zasti .i ku'i `" & named & "`"
    return ""
  let (output, code) = execCmdEx(
    "nim r --hints:off --warnings:off " & quoteShell(PATH_KOCH) & " fetch-assets " & FILE_CHROMIUM)
  if code != 0:
    stderr.writeLine "`" & VARIABLE_CHROMIUM & "` .a le sorcu cu bilga lo ka sabji `Chromium` .i " &
        "`koch fetch-assets` cu cpacu `" & FILE_CHROMIUM & "` le sorcu .i ku'i le famna'u cu du `" &
        $code & "` .i le samtci cu cusku `" & output.strip & "`"
    return ""
  removeDir(DIRECTORY_CHROMIUM)
  createDir(DIRECTORY_CHROMIUM)
  let
    archive = output.strip.splitLines[^1]  # lo judri poi le sorcu cu sabji le vreji bu'u ke'a
    (unpacked, code_unzip) = execCmdEx(
      "unzip -q " & quoteShell(archive) & " -d " & quoteShell(DIRECTORY_CHROMIUM))
  if code_unzip != 0:
    stderr.writeLine "le vreji pe `Chromium` cu bilga lo ka kalri .i ku'i le famna'u cu du `" &
      $code_unzip & "` .i le samtci cu cusku `" & unpacked.strip & "`"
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
    stderr.writeLine "le cipra po'u `" & name & "` cu bilga lo ka snada ne'i `Chromium` .i ku'i " &
        "le famna'u cu du `" & $run.code & "`"
    return 1


proc runSuitePage(chromium, page, mode: string): int =
  ## pilno le cipra pe le papri pe lo tricu ne'i pa papri poi selzba sepi'o le cipra
  ##   .i dunda li 1 va'o lo nu le cipra cu fliba
  let
    headers = (if mode == MODE_REFUSED: @[POLICY_REFUSED] else: @[])
    moded = page.replace("<body>", "<body data-mode=\"" & mode & "\">")
    run = chromium.runPage(moded, ROOT_SERVED, headers)
  for line in run.lines: echo line
  if run.code != 0:
    stderr.writeLine "le cipra be le papri cu bilga lo ka snada ne'i `Chromium` .i ku'i le " &
        "famna'u cu du `" & $run.code & "`"
    return 1


proc toFile(source: string): string =
  ## ciska lo stuzi pe `source` fi pa datnyvei poi selcme lo snina'u pe le stuzi
  ##   .i le datnyvei cu zvati lo mlana be `written.json`
  ##   .i `source` krasi be pa lertai gi'e selkra `data:`
  ##   .i dunda lo judri be le datnyvei be'o poi selkra `written.json`
  ##   .i lo kunti lerpoi va'o lo nu `source` na krasi be pa lertai poi selpu'i ne'i le papri
  let
    opening = source.find("data:font/")
    marker = source.find(";base64,", opening)
  if opening < 0 or marker < 0: return ""
  let
    subtype = source[opening + "data:font/".len ..< marker]
    payload = source[marker + ";base64,".len ..< source.find({'"', '\'', ')'}, marker)]
    bytes = payload.decode
    file = DIRECTORY_FILES / bytes.digestText & "." & subtype
  writeFile(DIRECTORY_FONT_FACES / file, bytes)
  file


proc collected(chromium, page: string): JsonNode =
  ## tcidu le papri sepi'o le crepu gi'e dunda lo selbe'i be le crepu
  ##   .i `nil` va'o lo nu le nu cipra cu fliba
  let
    script = "<script src=\"/drive/collector.js\"></script>"
    run = chromium.runPage(page.replace("</body>", script & "</body>"), ROOT_SERVED)
  if run.code != 0 or "/collected" notin run.posted: return nil
  run.posted["/collected"].parseJson


proc collectPages(chromium: string, faces: Table[string, string]): int =
  ## tcidu le papri pe lo tricu sepi'o le crepu
  ##   .i va'o lo nu `koch drive` cu ba'o ciska pa tropapri kei tcidu ji'a le tropapri
  ##   .i ciska lo se tcidu be le crepu fi `written.json`
  ##   .i ro lertai poi le papri cu cusku ke'a selci'a fi pa datnyvei pe vo'a
  ##   .i dunda li 1 va'o lo nu le crepu cu fliba .a lo nu le tropapri cu cusku pa lertai
  removeDir(DIRECTORY_FONT_FACES / DIRECTORY_FILES)
  createDir(DIRECTORY_FONT_FACES / DIRECTORY_FILES)
  var written = newJObject()
  let tree = chromium.collected(builtPage(compiledPage(), faces))
  if tree.isNil:
    stderr.writeLine "le crepu cu bilga lo ka benji le datni pe `" & PAGE_TREE & "` .i ku'i " &
        "benji no da"
    return 1
  var declared_tree = newJArray()
  for rule in tree["rules"]:
    let file = rule["source"].getStr.toFile
    if file.len == 0:
      stderr.writeLine "ro lertai pe le papri cu bilga lo ka se vasru le papri ta'i pa `data:`"
      return 1
    declared_tree.add %*{"family": rule["family"], "weight": rule["weight"],
        "range": rule["range"], "file": file}
  written[PAGE_TREE] = %*{"runs": tree["runs"], "declared": declared_tree,
      "refused": tree["refused"]}
  if PATH_CONTROL.fileExists:
    let control = chromium.collected(PATH_CONTROL.readFile)
    if control.isNil:
      stderr.writeLine "le crepu cu bilga lo ka benji le datni pe le tropapri .i ku'i benji no da"
      return 1
    if control["rules"].len > 0:
      stderr.writeLine "le tropapri cu bilga lo ka cusku no lertai .i ku'i cusku `" &
          $control["rules"].len & "`"
      return 1
    written[PAGE_CONTROL] = %*{"runs": control["runs"], "declared": newJArray(),
        "refused": control["refused"]}
  else: echo "no tropapri cu zasti .i ki'u bo `koch drive` cu ciska le tropapri " &
    ".i se ki'u bo `written.json` cu vasru le papri po'o"
  writeFile(PATH_WRITTEN, written.pretty & "\n")
  echo PATH_WRITTEN


proc runDrive*(): int =
  ## zbasu le samtci .e le papri .e lo cipra .e le crepu gi'e ciska lo selci'a pe lo cipra
  ##   .i ba bo pilno ro cipra .e le crepu ne'i `Chromium`
  ##   .i dunda li 1 va'o lo nu su'o nu zbasu .a su'o cipra cu fliba
  if compileJs(PATH_BRIDGE, PATH_SCRIPT) != 0: return 1
  let faces = fontFaces()
  for name in ["suite_script", "suite_live", "suite_points", "suite_tanru", "suite_tree"]:
    if compileJs("tests" / "browser" / name & ".nim", DIRECTORY_DRIVE / name & ".js",
        (if name == "suite_tree": @["testing", DEFINE_TIMED] else: @["testing"])) != 0:
      return 1
  if compileJs(PATH_COLLECTOR, DIRECTORY_DRIVE / "collector.js") != 0: return 1
  writeTextsLive()
  writeCasesTree()
  let chromium = findChromium()
  if chromium.len == 0: return 1
  for (name, mode) in SUITES: result = max(result, chromium.runSuite(name, mode))
  let suite_tree = builtPage(readFile(DIRECTORY_DRIVE / "suite_tree.js"), faces)
  for mode in ["", MODE_REFUSED]: result = max(result, chromium.runSuitePage(suite_tree, mode))
  result = max(result, chromium.collectPages(faces))
