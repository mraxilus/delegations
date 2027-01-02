## zbasu le papri pe lo nu ciska le calku poi selra'e ne'i `git` ta'i lo minde po'u `page` ku'o .e
##     lo minde po'u `translations`
##   .i fanva ro datnyvei pe le vi selgu'a ge'u zi'e poi fasnu ta'i `JavaScript` ku'o fi
##       `JavaScript`
##
##   |------------------|-------------------------------------------------------------------------|
##   | lo fancu         | lo smuni                                                                |
##   |------------------|-------------------------------------------------------------------------|
##   | `fontFaces`      | lo stuzi pe ro lertai poi le tarmi cu vasru ke'a ku'o ta'i le sorcu     |
##   | `works`          | ro selfi'i poi lo stopapri be ke'a cu zvati `build/translations/`       |
##   | `compiledLayers` | le se fanva samtci pe le papri                                          |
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
##   .i jdima fa lo nu le papri cu vasru le mulno genturfa'i .e 11 lertai
##   .i so'e lo stuzi pe le papri cu pagbu le genturfa'i .a le lertai
##
## ni'o ti sepli samtci gi'e se gasnu `tools/build.nim`
##   .i ki'u bo `koch` pilno le jitro samtci pu lo nu le bakfu cu zvati
##
## ni'o ti fukpi pa pagbu be `tools/page.nim` pe `ricysoho` to `Article II.9` toi
##   .i le pagbu cu du `digestText` .e `fontFaces` .e `fontFacesAsked` .e `mediaType` .e `works`
##       .e `worksJson`
##   .i ki'u bo pa selgu'a cu cpacu pa drata selgu'a tu'a lo nu tcidu po'o to `#1058D1 a` toi
##   .i ku'i le stopapri be ro selfi'i cu datni le bangu gi'e klama `tools/translations.nim`
##   .i ca lo nu `atlas.lock` cenba kei ti cpacu ro nu cikre le se fukpi

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[base64, json, options, os, osproc, sequtils, strutils, tables]

from ricysoho/samples import TEXT_TALE
from ricysoho/style import STYLE_SHARED, STYLE_SIDE, STYLE_TREE

import ../dependencies/ricysoho/contributor/bangu/ricysoho/tools/translations
from ../src/browser/opening import plain
import ../src/browser/[editor, fonts, settings]
import ./[browser_compile, letters, meanings]


type Work* = object  ## pa selfi'i poi le papri cu jarco ke'a ta'i pa batke
  name*: string  ## le cmene pe le batke
  text*: string  ## le selci'a be le selfi'i
  source*: string  ## le krasi be le selfi'i


const  # lo stodi pe le zbasu be le papri
  USAGE = "Usage: nim r tools/page.nim <page|translations>\n"
    ## le selci'a poi selsku va'o lo nu lo nu pilno cu srera
  PATH_ENTRY_LAYERS = "src" / "browser" / "text_layers.nim"
    ## le krasi datnyvei pe le samtci pe le papri
  PATH_COMPILED_LAYERS = "build" / "page" / "layers.js"  ## le se fanva samtci pe le papri
  PATH_ENTRY_OPENING = "src" / "browser" / "opening.nim"
    ## le krasi datnyvei pe le samtci poi jarco le selci'a pu lo nu le papri cu bredi
  PATH_COMPILED_OPENING = "build" / "page" / "opening.js"  ## le se fanva be `PATH_ENTRY_OPENING`
  PATH_SHELL_EDITOR* = "pages" / "editor.html"
    ## le calku poi le papri pe lo nu ciska cu selzba ne'i ke'a to `#1172` toi
  PATH_PAGE_EDITOR* = "build" / "editor.html"  ## le selzbapapri pe lo nu ciska
  TOKEN_STYLE = "@STYLE@"
    ## le sinxa poi le tarmi be ro lojbo papri cu basti ke'a to `#1605D4 a` toi
    ##   .i le tarmi cu vasru ro sinxa pe lo lertai
    ##   .i se ki'u bo le sinxa cu se basti pu lo nu lo lertai cu basti
  RULE_FACE = "@font-face"  ## le krasi be ro javni be pa lertai pe `STYLE_SHARED`
  FILES_STYLE = ["NotoSans-Regular.ttf", "NotoSans-SemiBold.ttf", "NotoSerif-Regular.ttf",
      "NotoSerif-SemiBold.ttf", "commit-mono-latin-400-normal.woff2",
      "commit-mono-latin-700-normal.woff2"]
    ## ro lertai poi `STYLE_SHARED` cu cpedu ke'a
    ##   .i le pamoi cu pixra ro valsi poi na se jarco ta'i lo lerfu pe la zbalermorna
    ##   .i `koch` cu tcidu ro cmene poi se ciska po'o to `coverage.nim` pe `curator` toi
    ##   .i se ki'u bo ti cu cusku ro cmene za'u re'u
  FILES_LETTERS: array[Font, string] = [Font.Balvi: "balvi-regular.otf",
      Font.Crisa: "crisa-regular.otf", Font.Manri: "unicode-manri.otf",
      Font.Dunda: "dunda-regular.otf", Font.Drakono: "unicode-drakono.otf"]
    ## le krasi be ro lertai be lo lerfu pe la zbalermorna to `#2342D1` toi
  TOKEN_DOT = "@DOT:"
    ## le krasi be lo sinxa poi le ni ganra be pa `.` cu basti ke'a to `widthDot` toi
  TOKEN_ROOM = "@ROOM:"
    ## le krasi be lo sinxa poi le canlu be lo latmo lerfu cu basti ke'a to `roomAbove` toi
  TOKEN_FACES = "@FACES@"
    ## le sinxa poi ro javni be pa lertai cu basti ke'a to `#1489` toi
    ##   .i le sinxa cu bavla'i le se ciska
    ##   .i ki'u bo le lertai cu klani `4.0 MB`
    ##   .i le prenu cu tcidu le selci'a ze'a lo nu ri klama
  TOKEN_MENU* = "@MENU@"  ## le sinxa poi lo batke be ro se cuxna cu basti ke'a to `menu` toi
  TOKEN_OPENED = "@OPENED@"  ## le sinxa poi le selci'a be le pamoi mupli cu basti ke'a
  TOKEN_EMBED = "@EMBED:"
    ## lo krasi be lo sinxa poi pa lertai cu basti ke'a
    ##   .i `@` fanmo le sinxa
  NAMES_WORKS = [("alis", "la .alis.")]
    ## le cmene be ro xe fanva poi le papri cu vasru ke'a ku'o jo'u le cmene pe le batke
  PATH_KOCH = ".." / ".." / ".." / "koch.nim"
    ## le jitro samtci pe `delegations` ge'u zi'e poi le vi samtci cu cpedu lo lertai ke'a
  TOKEN_MEANINGS = "@MEANINGS@"  ## le sinxa poi le smuni be ro valsi ta'i `JSON` cu basti ke'a
  TOKEN_WORKS = "@WORKS@"  ## le sinxa poi ro selfi'i ta'i `JSON` cu basti ke'a
  TOKEN_SCRIPT = "@SCRIPT@"
    ## le sinxa poi le samtci cu basti ke'a
    ##   .i le calku cu vasru re sinxa
    ##   .i le se fanva be `PATH_ENTRY_OPENING` cu basti le pamoi
    ##   .i le sinxa cu se basti ba ro drata

static:  # le zbasu cu fliba va'o lo nu `ricysoho` cu basti le cmene be pa xe fanva
  for (name, _) in NAMES_WORKS:
    doAssert TRANSLATIONS.anyIt(it.name == name),
        "Work should be translation of `ricysoho`; got `" & name & "`."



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


static:  # `FILES_STYLE` cu mintu le cpedu be `STYLE_SHARED`
  doAssert STYLE_SHARED.fontFacesAsked == FILES_STYLE,
      "Font faces of shared style should be `FILES_STYLE`; got `" &
      STYLE_SHARED.fontFacesAsked.join("`, `") & "`."


func facesParted(style: string): tuple[faces, rest: string] =
  ## fendi `style` ro javni be pa lertai .e ro drata javni
  ##   .i ro javni be pa lertai cu fanmo bu'u le pamoi `}`
  result.rest = style
  while (let a = result.rest.find(RULE_FACE); a >= 0):
    let b = result.rest.find('}', start = a)
    result.faces.add result.rest[a..b] & "\n"
    result.rest = result.rest[0..<a] & result.rest[b+1..^1]


func captioned(caption: Caption): string =
  ## pa cmene poi le samtci cu ka'e fanva ke'a
  "<span data-caption=\"" & $caption & "\">" & CAPTIONS[caption][Language.English] & "</span>"


func menu*(): string =
  ## lo batke be ro se cuxna ne'i le liste be lo se zukte ta'i `HTML` to `#1935` toi
  ##   .i le krasi be ro batke cu du le liste po'u `settings.nim`
  ##   .i se ki'u bo pa cnino se cuxna cu ponse lo batke secau lo nu galfi le calku
  ##   .i pa se cuxna poi mipri ja jarco cu ponse pa batke ne'i le pamoi girzu
  ##   .i ro drata cu ponse pa girzu poi vasru lo batke
  ##   .i le batke cu cfari ta'i le pamoi se cuxna gi'e binxo le se cuxna be le prenu
  func group(name: string, caption: Caption, chips: string): string =
    ## pa girzu be lo batke .e le cmene be ri
    "<span class=\"label\" id=\"label-" & name & "\" data-caption=\"" & $caption & "\">" &
        CAPTIONS[caption][Language.English] & "</span>\n<div class=\"chips\" role=\"group\" " &
        "aria-labelledby=\"label-" & name & "\" data-keyed=\"" & name & "\">\n" & chips & "</div>\n"
  func hint(action: Action): string = "<kbd data-shortcut=\"" & $action & "\"></kbd>"
    ## le stuzi be le cmene be le batke be le skami

  var switches, others: string
  for action in Action:
    if action notin ACTIONS_MENU: continue
    let
      name = $action
      value_first = CHOICES_FIRST.values[action]
      tied = " data-setting=\"" & name & "\" data-keys=\"" & name & "\""
    if action in ACTIONS_SWITCH:
      switches.add "<label class=\"chip\"><input type=\"checkbox\" id=\"set-" & name & "\"" & tied &
          (if value_first == ON: " checked" else: "") & ">" & action.caption.captioned &
          action.hint & "</label>\n"
      continue
    var chips: string
    for value in action.names:
      # le cmene be pa bangu cu mintu ne'i ro bangu be le papri
      let
        is_language = action == Action.Speech
        shown = action.shownValue(value, Language.English)
      chips.add "<button type=\"button\" class=\"chip\"" & tied & " data-value=\"" & value &
          "\" aria-pressed=\"" & $(value == value_first) & "\"" & (if is_language: " lang=\"" &
          value & "\">" & shown else: ">" & action.values.filterIt(it.name == value)[0]
          .caption.captioned) & "</button>\n"
    others.add group(name, action.caption, chips & action.hint & "\n")
  group("show", Caption.Show, switches) & others


func letters(): string =
  ## ro javni be lo lertai be lo lerfu pe la zbalermorna to `#2342D1` toi
  ##   .i le calku cu cuxna pa lertai ta'i lo klesi be pa pagbu to `looked` pe `text_layers.nim` toi
  for font, file in FILES_LETTERS:
    result.add "@font-face { font-family: \"Zbalermorna " & ($font).capitalizeAscii &
        "\"; font-weight: 400;\n  src: url(" & TOKEN_EMBED & file &
        "@) format(\"opentype\"); }\n.editor ." & font.classed & " { --letters-dot: " &
        TOKEN_DOT & file & "@em; --letters-room: " & TOKEN_ROOM & file & "@em; }\n"


proc shellStyled(): string =
  ## le calku ba lo nu le tarmi be ro lojbo papri cu basti `@STYLE@` .e `@FACES@`
  result = readFile(PATH_SHELL_EDITOR)
  for (token, count) in [(TOKEN_STYLE, 1), (TOKEN_FACES, 1), (TOKEN_MENU, 1), (TOKEN_OPENED, 1),
      (TOKEN_SCRIPT, 2)]:
    if result.count(token) != count:
      raise newException(ValueError, "Shell should name token `" & token & "` " & $count &
          " times; got `" & $result.count(token) & "`.")
  let (faces, rest) = facesParted(STYLE_SHARED)
  result = result.multiReplace((TOKEN_STYLE, rest & STYLE_TREE & STYLE_SIDE),
      (TOKEN_FACES, faces & letters()), (TOKEN_MENU, menu()))


func mediaType(name: string): string =
  ## dunda le klesi be pa lertai ja'i le fanmo be le cmene be le datnyvei
  "font/" & name.splitFile.ext[1..^1]


proc digestText*(text: string): string =
  ## dunda lo snina'u pe le selci'a ta'i `SHA-256` sepi'o `sha256sum`
  let (output, code) = execCmdEx("sha256sum", input = text)
  if code != 0:
    raise newException(OSError, "Digest of text should be read; got `" & output & "`.")
  output.splitWhitespace[0]



#[ ni'o ni'o ni'o lo nu zbasu ]#

proc fontFaces*(): Table[string, string] =
  ## cpedu ro lertai poi le tarmi cu punji ke'a ku'o fi `koch fetch-assets` gi'e tcidu lo stuzi pe
  ##     ro le lertai
  ##   .i le cmene cu ckiku le stuzi
  ##   .i le te kancu be lo judri cu se cipra
  ##   .i ki'u bo le minde cu ciska no da va'o lo nu le minde cu na ka'e sabji pa lertai
  let
    names = fontFacesAsked(STYLE_SHARED & letters())
    (output, code) = execCmdEx("nim r --hints:off --warnings:off " & quoteShell(PATH_KOCH) &
      " fetch-assets " & names.quoteShellCommand)
  if code != 0:
    raise newException(OSError, "`koch fetch-assets` should fetch each font face; it exits `" &
        $code & "`, and says `" & output.strip & "`.")
  let paths = output.strip.splitLines.mapIt(it.strip).filterIt(it.len > 0 and it.fileExists)
  if paths.len != names.len:
    raise newException(OSError, "`koch fetch-assets` should name " & $names.len &
        " paths; got `" & $paths.len & "`.")
  for k in 0..<names.len: result[names[k]] = readFile(paths[k])
  for file in FILES_LETTERS: result[file] = result[file].lettered(result[FILES_STYLE[0]])


proc compiled(entry, output: string): string =
  ## fanva le datnyvei `entry` gi'e dunda le selci'a be le se fanva
  if compileJs(entry, output) != 0:
    raise newException(OSError, "Script of page should compile; got `" & entry & "`.")
  readFile(output)


proc compiledLayers*(): string = compiled(PATH_ENTRY_LAYERS, PATH_COMPILED_LAYERS)
  ## le se fanva samtci pe le papri pe lo nu ciska to `src/browser/text_layers.nim` toi


proc compiledOpening*(): string =
  ## le se fanva samtci poi jarco le selci'a pu lo nu le papri cu bredi
  ##   .i ri gunka ne'i pa fancu
  ##   .i ki'u bo re samtci poi `Nim` cu fanva ke'a cu cmene so'i fancu ta'i le mintu cmene
  "(function() {\n" & compiled(PATH_ENTRY_OPENING, PATH_COMPILED_OPENING) & "\n})();"


proc works*(root: string): seq[Work] =
  ## ro selfi'i poi lo stopapri be ke'a cu zvati `root` gi'e mapti le stosni
  ##   .i pa kunti linji cu sepli re ju'agri
  for (name_translation, name) in NAMES_WORKS:
    for translation in TRANSLATIONS:
      if translation.name != name_translation: continue
      let paragraphs = translation.readTranslation(root)
      if paragraphs.isNone: continue
      result.add Work(name: name, text: paragraphs.get.join("\n\n"),
          source: translation.title & ", " & translation.url)


proc worksJson(root: string): string =
  ## ro selfi'i poi zvati `root` ta'i `JSON` to `works` toi
  var nodes = newJArray()
  for work in works(root):
    nodes.add %*{"name": work.name, "text": work.text, "source": work.source}
  $nodes


proc builtEditor*(script, opening: string, faces: Table[string, string]): string =
  ## zbasu le papri pe lo nu ciska le calku po'u `pages/editor.html`
  ##   .i punji lo lertai gi'e ba bo punji `script`
  ##   .i le porsi be ro pagbu cu du le porsi poi le prenu cu nitcu ke'a to `opening.nim` toi
  ##   .i le selci'a cu pamoi
  ##   .i le lertai cu remoi
  ##   .i `script` cu romoi
  for part in [script, opening]:
    if "</script" in part.toLowerAscii:
      raise newException(ValueError, "Script should never close its element; it would close " &
          "element it stands in.")
  result = shellStyled().replace(TOKEN_OPENED, plain(TEXT_TALE))
  for file in FILES_LETTERS:
    result = result.multiReplace((TOKEN_DOT & file & "@", $faces[file].widthDot),
        (TOKEN_ROOM & file & "@", faces[file].roomAbove.formatFloat(ffDecimal, 3)))
  for name, face in faces:
    result = result.replace(TOKEN_EMBED & name & "@",
        "data:" & mediaType(name) & ";base64," & encode(face))
  if TOKEN_EMBED in result:
    raise newException(ValueError, "Shell should hold no token build fills no more; got `" &
        TOKEN_EMBED & "`.")
  # le selci'a pe `JSON` cu se ciska ta'i lo lerfu pe `HTML` ne'i pa dacti poi se mipri
  #   .i ki'u bo pa dacti pe `script` cu vasru `@SCRIPT@` po'o to `#1102` toi
  result = result.replace(TOKEN_MEANINGS,
      meaningsJson().multiReplace(("&", "&amp;"), ("<", "&lt;"), (">", "&gt;")))
  result = result.replace(TOKEN_WORKS,
      worksJson(getCurrentDir()).multiReplace(("&", "&amp;"), ("<", "&lt;"), (">", "&gt;")))
  # le pamoi samtci cu jarco le selci'a
  #   .i le remoi samtci cu jitro le papri
  let at = result.find(TOKEN_SCRIPT)
  result = result[0..<at] & opening & result[at+TOKEN_SCRIPT.len..^1]
  result = result.replace(TOKEN_SCRIPT, script)


proc writePage(): int =
  ## zbasu le papri ne'i `build/` gi'e ciska le judri .e le snina'u .e lo ni le papri cu barda
  let editor = builtEditor(compiledLayers(), compiledOpening(), fontFaces())
  writeFile(PATH_PAGE_EDITOR, editor)
  echo PATH_PAGE_EDITOR
  echo "sha256 ", editor.digestText, ", bytes ", editor.len


proc writeWorks(): int =
  ## cpacu lo stopapri be ro selfi'i poi le papri cu jarco ke'a gi'e karbi le snina'u le stosni
  ##   .i dunda li 1 va'o lo nu pa snina'u cu frica
  for translation in TRANSLATIONS:
    if NAMES_WORKS.allIt(it[0] != translation.name): continue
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
