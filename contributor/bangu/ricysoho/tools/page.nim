## zbasu le papri pe lo tricu le calku poi selra'e ne'i `git` ta'i lo minde po'u `page`
##
##   |----------------|---------------------------------------------------------------------------|
##   | lo fancu       | lo smuni                                                                  |
##   |----------------|---------------------------------------------------------------------------|
##   | `fontFaces`    | lo stuzi pe ro lertai poi le tarmi cu vasru ke'a ku'o ta'i le sorcu       |
##   | `compiledPage` | le se fanva samtci pe le papri                                            |
##   | `placePage`    | le cmene be le papri be'o .e le judri linji poi `koch name-pages` cusku   |
##   | `works`        | ro selfi'i poi lo stopapri be ke'a cu zvati `build/translations/`         |
##   | `builtPage`    | le papri poi selzba fi le calku .e le se dunda samtci                     |
##   | `writePage`    | zbasu ne'i `build/` gi'e ciska le judri .e le snina'u .e le ni barda      |
##   |----------------|---------------------------------------------------------------------------|
##
## ni'o le papri cu du le calku po'u `pages/tree.html`
##   .i ro sinxa pe le calku cu se basti to `CONTRIBUTOR.md, Pages and assets` toi
##   .i le tarmi be ro lojbo papri cu basti `@STYLE@` pu lo nu ro lertai cu basti lo sinxa
##
## ni'o `koch name-pages` cu cusku le cmene be le papri .e le linji poi gapru le stedu
##   .i le liste be lo papri be'o pe `README.md` cu krasi ri
##   .i se ki'u bo no prenu cu ciska ri
##   .i jdima fa lo nu pa drata minde cu gunka ca ro nu zbasu
##
## ni'o ro lertai poi le tarmi cu punji ke'a basti pa sinxa
##   .i `koch fetch-assets` sabji le lertai ba lo nu cipra lo du'u lo snina'u cu mintu le sorcu pe
##       `delegations` to `curator/overseer/src/assets.nim` toi
##   .i le lertai cu selpu'i ne'i le papri ta'i pa `data:`
##   .i se ki'u bo le papri cu cusku no cmene be lo lertai poi lo viska ka'e claxu ke'a to
##       `Article X.8` toi
##
## ni'o le papri cu vasru le selfi'i pe `Alice` va'o lo nu le stopapri cu zvati
##   .i le selfi'i na selra'e `delegations` to `D3 a` pe `#819` toi
##   .i se ki'u bo pa papri poi selzba ne'i le cipskami cu vasru no selfi'i
##
## ni'o le selzbapapri cu du pa clali'i ne'i `build/` noi `git` na jundi ke'a
##   .i jdima fa lo nu le papri cu vasru le mulno genturfa'i .e xa lertai
##
## ni'o `rictaigau` cu ponse lo fukpi be `fontFaces` .e `builtPage` ne'i `tools/page.nim` pe vo'a to
##     `Article II.9` toi

{.experimental: "strictFuncs".}

import std/[base64, json, options, os, osproc, sequtils, strutils, tables]

import ../src/browser/[captions, markup]
import ../src/ricysoho/[style, terms]
import ./[browser_compile, lines, translations]


type  # le se dunda be le calku
  Work* = object  ## pa selfi'i poi le papri cu jarco ke'a ta'i pa batke
    name*: string  ## le cmene pe le batke
    text*: string  ## le selci'a be le selfi'i
    source*: string  ## le krasi be le selfi'i

  Place* = object  ## le stuzi be le papri be'o ne'i ro papri pe `delegations`
    title*: string  ## le mulno cmene poi le liste be lo papri cu jarco ke'a
    path*: string  ## le judri linji poi gapru le stedu ku'o ta'i `HTML`


const  # lo stodi pe le zbasu be le papri
  PATH_ENTRY = "src" / "browser" / "tree_page.nim"  ## le krasi datnyvei pe le samtci pe le papri
  PATH_COMPILED = "build" / "page" / "tree.js"  ## le se fanva samtci pe le papri
  DEFINE_TIMED* = "ricysoho.timed"
    ## lo cuxna poi rinka lo nu le genturfa'i cu ka'e merli lo temci to `timings.nim` toi
  PATH_SHELL* = "pages" / "tree.html"  ## le calku poi le papri cu selzba ne'i ke'a
  PATH_PAGE* = "build" / "tree.html"  ## le selzbapapri
  PATH_KOCH = ".." / ".." / ".." / "koch.nim"
    ## le jitro samtci pe `delegations` ge'u zi'e poi le vi samtci cu cpedu lo lertai ke'a
  TOKEN_EMBED = "@EMBED:"
    ## lo krasi be lo sinxa poi pa lertai cu basti ke'a
    ##   .i `@` fanmo le sinxa
  NAMES_WORKS = [("alis", "la .alis.")]
    ## le cmene be ro xe fanva poi le papri cu vasru ke'a ku'o jo'u le cmene pe le batke
  TOKEN_WORD = "@WORD:"
    ## lo krasi be lo sinxa poi pa se cusku pe `captions.nim` cu basti ke'a
    ##   .i `@` fanmo le sinxa
  TOKEN_TITLE = "@TITLE@"  ## le sinxa poi le cmene be le papri cu basti ke'a to `Place` toi
  TOKEN_PATH = "@PATH@"  ## le sinxa poi le judri linji cu basti ke'a to `Place` toi
  TOKEN_STYLE = "@STYLE@"  ## le sinxa poi le tarmi be ro lojbo papri cu basti ke'a
  TOKEN_WORKS = "@WORKS@"  ## le sinxa poi ro selfi'i ta'i `JSON` cu basti ke'a
  TOKEN_SCRIPT = "@SCRIPT@"
    ## le sinxa poi le samtci cu basti ke'a
    ##   .i le sinxa cu se basti ba ro drata



#[ ni'o ni'o ni'o le calku ]#

func fontFacesAsked(shell: string): seq[string] =
  ## liste lo lertai poi lo sinxa pe lo nu punji ne'i `shell` cu cmene ke'a ku'o ta'i le porsi be
  ##     lo pamoi nu pilno
  var at = shell.find(TOKEN_EMBED)
  while at >= 0:
    let close = shell.find('@', at + TOKEN_EMBED.len)
    if close < 0: break
    let name = shell[at + TOKEN_EMBED.len ..< close]
    if name notin result: result.add name
    at = shell.find(TOKEN_EMBED, close + 1)


func mediaType(name: string): string =
  ## dunda `font/woff2` .a `font/ttf` ja'i le fanmo be le cmene be le datnyvei pe le lertai
  if name.endsWith(".woff2"): "font/woff2" else: "font/ttf"


proc digestText*(text: string): string =
  ## dunda lo snina'u pe le selci'a ta'i `SHA-256` sepi'o `sha256sum`
  let (output, code) = execCmdEx("sha256sum", input = text)
  if code != 0: raise newException(OSError, "le snina'u cu bilga lo ka ka'e se tcidu .i ku'i `" &
      output & "`")
  output.splitWhitespace[0]



#[ ni'o ni'o ni'o lo nu zbasu ]#

proc fontFaces*(): Table[string, string] =
  ## cpedu ro lertai poi le tarmi cu punji ke'a ku'o fi `koch fetch-assets` gi'e tcidu lo stuzi pe
  ##     ro le lertai
  ##   .i le cmene cu ckiku le stuzi
  ##   .i le te kancu be lo judri cu se cipra
  ##   .i ki'u bo le minde cu ciska no da va'o lo nu le minde cu na ka'e sabji pa lertai
  let
    names = STYLE_SHARED.fontFacesAsked
    (output, code) = execCmdEx("nim r --hints:off --warnings:off " & quoteShell(PATH_KOCH) &
      " fetch-assets " & names.quoteShellCommand)
  if code != 0:
    raise newException(OSError, "`koch fetch-assets` cu bilga lo ka sabji ro lertai .i ku'i le " &
        "famna'u cu du `" & $code & "` .i le samtci cu cusku `" & output.strip & "`")
  var paths: seq[string]
  for line in output.strip.splitLines:
    if line.strip.len > 0 and fileExists(line.strip): paths.add line.strip
  if paths.len != names.len:
    raise newException(OSError, "`koch fetch-assets` cu bilga lo ka cusku " & $names.len &
        " judri be lo lertai .i ku'i cusku `" & $paths.len & "`")
  for k in 0 ..< names.len: result[names[k]] = readFile(paths[k])


proc placePage*(): Place =
  ## cpedu le cmene be le papri be'o .e le judri linji fi `koch name-pages`
  ##   .i `koch` cu cusku ci linji be ro papri be'o noi du le cmene .e le judri .e le judri linji
  ##   .i le vi selgu'a cu ponse pa papri po'o
  let
    root = PATH_KOCH.parentDir
    (output, code) = execCmdEx("nim r --hints:off --warnings:off " & quoteShell(PATH_KOCH) &
      " name-pages " & quoteShell(getCurrentDir().relativePath(root.absolutePath)) & " " &
      quoteShell("--root:" & root))
    lines = output.strip.splitLines.mapIt(it.strip)
  if code != 0 or lines.len != 3 or lines.anyIt(it.len == 0):
    raise newException(OSError, "`koch name-pages` cu bilga lo ka cusku ci linji .i ku'i cusku `" &
        output.strip & "`")
  Place(title: lines[0], path: lines[2])


proc compiledPage*(): string =
  ## fanva le samtci pe le papri to `src/browser/tree_page.nim` toi gi'e dunda le selci'a pe ri
  if compileJs(PATH_ENTRY, PATH_COMPILED, [DEFINE_TIMED]) != 0:
    raise newException(OSError, "le fanva cu bilga lo ka fanva le samtci pe le papri .i ku'i `" &
      PATH_ENTRY & "`")
  readFile(PATH_COMPILED)


proc works*(root: string): seq[Work] =
  ## ro selfi'i poi lo stopapri be ke'a cu zvati `root` gi'e mapti le stosni
  ##   .i `toText` cu punji lo ju'agri lo linji
  for (name_translation, name) in NAMES_WORKS:
    for translation in TRANSLATIONS:
      if translation.name != name_translation: continue
      let paragraphs = translation.readTranslation(root)
      if paragraphs.isNone: continue
      result.add Work(
        name: name,
        text: paragraphs.get.toText,
        source: translation.title & ", " & translation.url,
      )


proc worksJson(root: string): string =
  ## ro selfi'i poi zvati `root` ta'i `JSON` to `works` toi
  var nodes = newJArray()
  for work in works(root):
    nodes.add %*{"name": work.name, "text": work.text, "source": work.source}
  $nodes


proc builtPage*(script: string, faces: Table[string, string], place: Place): string =
  ## zbasu le papri le calku po'u `pages/tree.html`
  ##   .i punji `place` .e le tarmi .e lo lertai gi'e ba bo punji `script`
  if "</script" in script.toLowerAscii:
    raise newException(ValueError, "le samtci cu bilga lo ka vasru no famvla be le pagbu be le " &
        "papri be'o poi vasru le samtci")
  result = readFile(PATH_SHELL)
  for token in [TOKEN_TITLE, TOKEN_PATH, TOKEN_STYLE, TOKEN_WORKS, TOKEN_SCRIPT]:
    if result.count(token) != 1:
      raise newException(ValueError, "le calku cu bilga lo ka vasru `" & token & "` pa roi .i " &
          "ku'i vasru " & $result.count(token) & " roi")
  result = result.multiReplace(
    (TOKEN_TITLE, place.title.escaped), (TOKEN_PATH, place.path),
    (TOKEN_STYLE, STYLE_SHARED & STYLE_TREE)
  )
  for name in result.fontFacesAsked:
    result = result.replace(TOKEN_EMBED & name & "@",
        "data:" & mediaType(name) & ";base64," & encode(faces[name]))
  if TOKEN_EMBED in result:
    raise newException(ValueError, "le calku cu bilga lo ka vasru no sinxa poi no da basti ke'a " &
        ".i ku'i `" & TOKEN_EMBED & "`")
  for message in Message:
    result = result.replace(TOKEN_WORD & $message & "@",
        MESSAGES[message][Language.English].escaped)
  if TOKEN_WORD in result:
    raise newException(ValueError, "le calku cu bilga lo ka sinxa lo notci pe le liste po'o .i " &
        "ku'i `" & TOKEN_WORD & "`")
  result = result.replace(TOKEN_WORKS, worksJson(getCurrentDir()).escaped)
  result = result.replace(TOKEN_SCRIPT, script)


proc writePage*(): int =
  ## zbasu le papri ne'i `build/` gi'e ciska le judri .e le snina'u .e lo ni le papri cu barda
  let page = builtPage(compiledPage(), fontFaces(), placePage())
  writeFile(PATH_PAGE, page)
  echo PATH_PAGE
  echo "le snina'u cu du `", page.digestText, "` .i le papri cu vasru ", $page.len, " me `byte`"
