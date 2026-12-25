## zbasu le papri pe lo nu ciska le calku poi selra'e ne'i `git` ta'i lo minde po'u `page` ku'o .e
##     lo minde po'u `translations`
##   .i fanva ro datnyvei pe le vi selgu'a ge'u zi'e poi fasnu ta'i `JavaScript` ku'o fi
##       `JavaScript`
##
##   |------------------|-------------------------------------------------------------------------|
##   | lo fancu         | lo smuni                                                                |
##   |------------------|-------------------------------------------------------------------------|
##   | `compileJs`      | fanva pa datnyvei fi `JavaScript` ta'i le samtci poi selbe'i            |
##   | `fontFaces`      | lo stuzi pe ro lertai poi le tarmi cu vasru ke'a ku'o ta'i le sorcu     |
##   | `compiledLayers` | le se fanva samtci pe le papri                                          |
##   | `works`          | ro selfi'i poi lo stopapri be ke'a cu zvati `build/translations/`       |
##   | `builtEditor`    | le papri poi selzba fi le calku .e le se dunda samtci                   |
##   | `writePage`      | zbasu ne'i `build/` gi'e ciska le judri .e le snina'u .e le ni barda    |
##   | `writeWorks`     | cpacu lo stopapri be ro selfi'i gi'e karbi le snina'u le stosni         |
##   |------------------|-------------------------------------------------------------------------|
##
## ni'o le papri cu du le calku po'u `pages/editor.html`
##   .i ro sinxa pe le calku cu se basti to `CONTRIBUTOR.md, Pages and assets` toi
##
## ni'o ro lertai poi le tarmi be ro lojbo papri cu punji ke'a basti pa sinxa
##   .i `koch fetch-assets` sabji le lertai ba lo nu cipra lo du'u lo snina'u cu mintu le sorcu pe
##       `delegations` to `curator/overseer/src/assets.nim` toi
##   .i le lertai cu selpu'i ne'i le papri ta'i pa `data:`
##   .i se ki'u bo le papri cu cusku no cmene be lo lertai poi lo viska ka'e claxu ke'a to
##       `Article X.8` toi
##
## ni'o le papri cu vasru le selfi'i pe `Alice` va'o lo nu le stopapri cu zvati to `#1382D7` toi
##   .i le selfi'i na selra'e `delegations` to `D3 a` pe `#819` toi
##   .i se ki'u bo pa papri poi selzba ne'i le cipskami cu vasru no selfi'i
##
## ni'o le selzbapapri cu du pa clali'i ne'i `build/` noi `git` na jundi ke'a
##   .i le papri cu no roi selra'e `git`
##   .i jdima fa lo nu le papri cu vasru le mulno genturfa'i .e xa lertai
##   .i so'e lo stuzi pe le papri cu pagbu le genturfa'i .a le lertai
##
## ni'o ti sepli samtci gi'e se gasnu `tools/build.nim`
##   .i ki'u bo `koch` pilno le jitro samtci pu lo nu le bakfu cu zvati
##
## ni'o `compileJs` fukpi `compileJs` pe `tools/page.nim` pe `ricysoho` to `Article II.9` toi
##   .i ki'u bo ro le re selgu'a cu fanva fi `JavaScript`

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[base64, json, options, os, osproc, strutils, tables]

from ricysoho/style import STYLE_SHARED, STYLE_TREE

import ../dependencies/ricysoho/contributor/bangu/ricysoho/tools/translations
import ./meanings


type Work* = object
  ## pa selfi'i poi le papri cu jarco ke'a ta'i pa batke to `#1382D7` toi
  name*: string  ## le cmene pe le batke
  text*: string  ## le selci'a be le selfi'i
  source*: string  ## le krasi be le selfi'i


const  # lo stodi pe le zbasu be le papri
  USAGE = "Usage: nim r tools/page.nim <page|translations>\n"
    ## le selci'a poi selsku va'o lo nu lo nu pilno cu srera
  PATH_ENTRY_LAYERS = "src" / "browser" / "text_layers.nim"
    ## le krasi datnyvei pe le samtci pe le papri
  PATH_COMPILED_LAYERS = "build" / "page" / "layers.js"  ## le se fanva samtci pe le papri
  PATH_SHELL_EDITOR* = "pages" / "editor.html"
    ## le calku poi le papri pe lo nu ciska cu selzba ne'i ke'a to `#1172` toi
  PATH_PAGE_EDITOR* = "build" / "editor.html"  ## le selzbapapri pe lo nu ciska
  PATH_KOCH = ".." / ".." / ".." / "koch.nim"
    ## le jitro samtci pe `delegations` ge'u zi'e poi le vi samtci cu cpedu lo lertai ke'a
  TOKEN_STYLE = "@STYLE@"
    ## le sinxa poi le tarmi be ro lojbo papri cu basti ke'a to `#1605D4 a` toi
    ##   .i le tarmi cu vasru ro sinxa pe lo lertai
    ##   .i se ki'u bo le sinxa cu se basti pu lo nu lo lertai cu basti
  TOKEN_EMBED = "@EMBED:"
    ## lo krasi be lo sinxa poi pa lertai cu basti ke'a
    ##   .i `@` fanmo le sinxa
  NAMES_WORKS = [("alis", "la .alis.")]
    ## le cmene be ro xe fanva poi le papri cu vasru ke'a ku'o jo'u le cmene pe le batke
  TOKEN_MEANINGS = "@MEANINGS@"  ## le sinxa poi le smuni be ro valsi ta'i `JSON` cu basti ke'a
  TOKEN_WORKS = "@WORKS@"  ## le sinxa poi ro selfi'i ta'i `JSON` cu basti ke'a
  TOKEN_SCRIPT = "@SCRIPT@"
    ## le sinxa poi le samtci cu basti ke'a
    ##   .i le sinxa cu se basti ba ro drata



#[ ni'o ni'o ni'o lo pruce ]#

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


proc digestText*(text: string): string =
  ## dunda lo snina'u pe le selci'a ta'i `SHA-256` sepi'o `sha256sum`
  let (output, code) = execCmdEx("sha256sum", input = text)
  if code != 0: raise newException(OSError, "Digest should be read; got `" & output & "`.")
  output.splitWhitespace[0]



#[ ni'o ni'o ni'o le calku ]#

func fontFacesAsked(shell: string): seq[string] =
  ## liste lo lertai poi lo sinxa pe lo nu punji ne'i le calku cu cmene ke'a ku'o ta'i le porsi be
  ##     lo pamoi nu pilno
  var at = shell.find(TOKEN_EMBED)
  while at >= 0:
    let close = shell.find('@', at + TOKEN_EMBED.len)
    if close < 0: break
    let name = shell[at + TOKEN_EMBED.len ..< close]
    if name notin result: result.add name
    at = shell.find(TOKEN_EMBED, close + 1)


proc shellStyled(): string =
  ## le calku ba lo nu le tarmi be ro lojbo papri cu basti `@STYLE@`
  let shell = readFile(PATH_SHELL_EDITOR)
  if shell.count(TOKEN_STYLE) != 1:
    raise newException(ValueError, "Shell should name shared style once; got `" &
        $shell.count(TOKEN_STYLE) & "` of `" & TOKEN_STYLE & "`.")
  shell.replace(TOKEN_STYLE, STYLE_SHARED & STYLE_TREE)


func mediaType(name: string): string =
  ## dunda `font/woff2` .a `font/ttf` ja'i le fanmo be le cmene be le datnyvei pe le lertai
  if name.endsWith(".woff2"): "font/woff2" else: "font/ttf"



#[ ni'o ni'o ni'o lo nu zbasu ]#

proc fontFaces*(): Table[string, string] =
  ## cpedu ro lertai poi le calku cu punji ke'a ku'o fi `koch fetch-assets` gi'e tcidu lo stuzi pe
  ##     ro le lertai
  ##   .i le cmene cu ckiku le stuzi
  ##   .i le te kancu be lo judri cu se cipra
  ##   .i ki'u bo le minde cu ciska no da va'o lo nu le minde cu na ka'e sabji pa lertai
  ##   .i va'o lo nu le liste cu claxu pa judri kei lo na drastu cu ka'e seljo'e lo dracme
  let
    names = shellStyled().fontFacesAsked
    (output, code) = execCmdEx("nim r --hints:off --warnings:off " & quoteShell(PATH_KOCH) &
      " fetch-assets " & names.quoteShellCommand)
  if code != 0:
    raise newException(OSError, "`koch fetch-assets` should serve every font face; got exit `" &
        $code & "`: " & output.strip)
  var paths: seq[string]
  for line in output.strip.splitLines:
    if line.strip.len > 0 and fileExists(line.strip): paths.add line.strip
  if paths.len != names.len:
    raise newException(OSError, "`koch fetch-assets` should name one path for each of " &
        $names.len & " font faces; got " & $paths.len & ".")
  for k in 0 ..< names.len: result[names[k]] = readFile(paths[k])


proc compiledLayers*(): string =
  ## fanva le samtci pe le papri pe lo nu ciska to `src/browser/text_layers.nim` toi gi'e dunda le
  ##     selci'a pe le samtci
  if compileJs(PATH_ENTRY_LAYERS, PATH_COMPILED_LAYERS) != 0:
    raise newException(OSError, "Script of page should compile; got `" & PATH_ENTRY_LAYERS & "`.")
  readFile(PATH_COMPILED_LAYERS)


proc works*(root: string): seq[Work] =
  ## ro selfi'i poi lo stopapri be ke'a cu zvati `root` gi'e mapti le stosni
  ##   .i ro ju'agri cu se fendi lo kunti linji to `#1277D4` toi
  for (name_translation, name) in NAMES_WORKS:
    for translation in TRANSLATIONS:
      if translation.name != name_translation: continue
      let paragraphs = translation.readTranslation(root)
      if paragraphs.isNone: continue
      result.add Work(
        name: name,
        text: paragraphs.get.join("\n\n"),
        source: translation.title & ", " & translation.url,
      )


proc worksJson(root: string): string =
  ## ro selfi'i poi zvati `root` ta'i `JSON` to `works` toi
  var nodes = newJArray()
  for work in works(root):
    nodes.add %*{"name": work.name, "text": work.text, "source": work.source}
  $nodes


proc builtEditor*(script: string, faces: Table[string, string]): string =
  ## zbasu le papri pe lo nu ciska le calku po'u `pages/editor.html`
  ##   .i punji lo lertai gi'e ba bo punji `script`
  if "</script" in script.toLowerAscii:
    raise newException(ValueError, "Script should never close its element; it would close " &
        "element it stands in.")
  let shell = shellStyled()
  result = shell
  for name in shell.fontFacesAsked:
    result = result.replace(TOKEN_EMBED & name & "@",
        "data:" & mediaType(name) & ";base64," & encode(faces[name]))
  if TOKEN_EMBED in result:
    raise newException(ValueError, "Shell should hold no token build fills no more; got `" &
        TOKEN_EMBED & "`.")
  # le selci'a pe `JSON` cu se ciska ta'i lo lerfu pe `HTML` ne'i pa dacti poi se mipri
  #   .i ki'u bo pa dacti pe `script` cu vasru `@SCRIPT@` po'o to `#1102` toi
  result = result.replace(TOKEN_MEANINGS,
      meaningsJson().multiReplace(("&", "&amp;"), ("<", "&lt;"), (">", "&gt;")))
  result = result.replace(TOKEN_WORKS,
      worksJson(getCurrentDir()).multiReplace(("&", "&amp;"), ("<", "&lt;"), (">", "&gt;")))
  result = result.replace(TOKEN_SCRIPT, script)


proc writePage(): int =
  ## zbasu le papri ne'i `build/` gi'e ciska le judri .e le snina'u .e lo ni le papri cu barda
  let editor = builtEditor(compiledLayers(), fontFaces())
  writeFile(PATH_PAGE_EDITOR, editor)
  echo PATH_PAGE_EDITOR
  echo "sha256 ", editor.digestText, ", bytes ", editor.len


proc writeWorks(): int =
  ## cpacu lo stopapri be ro selfi'i poi le papri cu jarco ke'a gi'e karbi le snina'u le stosni
  ##   .i dunda li 1 va'o lo nu pa snina'u cu frica
  for (name_translation, _) in NAMES_WORKS:
    for translation in TRANSLATIONS:
      if translation.name != name_translation: continue
      let digest = translation.fetchTranslation(getCurrentDir())
      if digest == translation.digest:
        echo translation.name, " ", digest
        continue
      stderr.writeLine "Source moved from its pin in `tools/translations.nim` of `ricysoho`; " &
          "got `" & digest & "` for `" & translation.name & "`."
      result = 1


proc main(): int =
  ## gasnu le minde poi le pamoi sumti cu cmene ke'a
  case (if paramCount() == 1: paramStr(1) else: "")
  of "page": writePage()
  of "translations": writeWorks()
  else:
    stderr.write USAGE
    2


when isMainModule:
  quit main()
