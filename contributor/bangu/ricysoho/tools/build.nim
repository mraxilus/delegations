## spuda ro minde pe le vi selgu'a
##   .i le minde cu selpli sepi'o `nim r tools/build.nim <command>` bu'u le vasru pe le vi selgu'a
##
##   |----------------|----------------------------------------------------------------------|
##   | lo minde       | lo jalge                                                             |
##   |----------------|----------------------------------------------------------------------|
##   | `lists`        | tcidu `gismu.txt` .e `cmavo.txt` vu'o noi `lojban-common` punji ke'a |
##   |                | .i karbi ro snina'u lo stodi pe le snina'u                           |
##   |                | .i ciska le re datnyvei poi ponse lo klesi ku'o ne'i `src/`          |
##   | `head`         | raptcidu `gismu.txt` .e `lujvo.txt` .e `cmavo.txt`                   |
##   |                | .i karbi ro snina'u lo stodi pe le snina'u                           |
##   |                | .i karbi le re datnyvei poi selzba ku'o le selpu'i                   |
##   |                | .i sisti sepi'o li 1 va'o lo nu su'o da frica                        |
##   |                | .i le nu frica cu sinxa lo nu `Debian` pu galfi lo liste             |
##   | `cll`          | tcidu lo papri be `CLL 1.1` noi selra'e ne'i pa vasru                |
##   |                | .i lo cmene be le vasru cu se lidne le minde                         |
##   |                | .i karbi lo snina'u pe le papri lo stodi pe le snina'u               |
##   |                | .i ciska lo mupli .e lo notci ne'i `tests/cll/`                      |
##   | `tatoeba`      | tcidu lo vreji pe `Tatoeba`                                          |
##   |                | .i lo cmene be le vreji cu se lidne le minde                         |
##   |                | .i karbi lo snina'u pe le vreji lo stodi pe le snina'u               |
##   |                | .i ciska le stomupli .e lo notci ne'i `tests/sample_tatoeba/`        |
##   |                | .i kancu lo jufra pe le mulvei ja'i ro seljdi gi'e cusku lo namcu    |
##   | `wikipedia`    | tcidu lo terspu be fi `API` pe `Wikipedia`                           |
##   |                | .i `Wikipedia` selbau la lojban.                                     |
##   |                | .i le terspu cu zvati pa vasru                                       |
##   |                | .i lo cmene be le vasru cu se lidne le minde                         |
##   |                | .i karbi lo snina'u pe le terspu lo stodi pe le snina'u              |
##   |                | .i ciska lo prosa .e lo notci ne'i `tests/articles_wikipedia/`       |
##   | `translations` | cpacu `Alice` .e `Oz`                                                |
##   |                | .i punji le re prosa `build/translations/`                           |
##   |                | .i karbi ro snina'u lo stodi pe le snina'u                           |
##   |                | .i kancu lo pagbu be le re prosa ja'i ro seljdi gi'e cusku lo namcu  |
##   | `javascript`   | fanva le mulno genturfa'i fi `JavaScript`                            |
##   |                | .i `src/javascript/bridge.nim` dunda le genturfa'i lo drata samtci   |
##   |                | .i le xe fanva cu zvati `build/ricysoho.js`                          |
##   |                | .i cusku lo judri .e lo ni le datnyvei cu barda                      |
##   | `page`         | zbasu le papri pe lo tricu to `page.nim` toi                         |
##   |                | .i le papri cu zvati `build/tree.html`                               |
##   |                | .i cusku lo judri .e lo snina'u .e lo ni le papri cu barda           |
##   | `drive`        | zbasu le samtci .e le papri gi'e jitro ro cipra pe `tests/browser/`  |
##   |                | .i ro le cipra cu fasnu ne'i `headless Chromium`                     |
##   |                | .i `tools/browser.nim` gasnu le vi minde                             |
##   | `system`       | cusku lo bakfu poi lo minde .e lo cipra cu nitcu ke'a                |
##   |                | .i ro linji cu cusku pa bakfu                                        |
##   |----------------|----------------------------------------------------------------------|
## ni'o le jitro samtci cu sisti sepi'o li 0 va'o lo nu le minde cu mulno
##   .i le jitro samtci cu sisti sepi'o li 1 va'o lo nu le minde cu fliba .a lo nu lo liste cu
##       frica .a lo nu pa cipra cu fliba
##   .i le jitro samtci cu sisti sepi'o li 2 va'o lo nu lo nu pilno cu srera
##
## ni'o `CONTRIBUTOR.md` cusku lo minde po'u `head` tezu'e lo nu cipra lo barselsitna poi cenba
##   .i lo bakfu cu ka'e bevri lo ninste ca lo nu no da selpu'i vi
##   .i no nu jmina cu denpa lo minde po'u `head`
##   .i lo minde po'u `head` tcidu `lujvo.txt` tezu'e lo sinxa namcu po'o
##   .i ki'u bo lo cipra cu tcidu `lujvo.txt` ta'i lo datselci'a gi'e zbasu no datnyvei fi
##       `lujvo.txt`
##
## ni'o se to'e cuxna fa lo nu tcidu lo liste fi le vasru pe le bakfu ca lo nu fanva kei noi rinka
##     lo nu ro nu zbasu cu nitcu le bakfu
##   .i lo liste poi selpu'i cu sabji ro nu zbasu
##   .i lo minde po'u `head` zgana lo krasi be le liste
##
## ni'o jdima fa lo nu le jitro samtci cu selpli bu'u le vasru pe le vi selgu'a
##   .i ki'u bo ro judri vi cu selkra le vasru

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, options, os, sequtils, tables]

import ./[browser, browser_compile, cll, lists, page, tatoeba, translations, wikipedia]


const  # lo stodi pe lo minde
  USAGE = "ko pilno su'o le vi minde\n" &
      "  .i `nim r tools/build.nim <lists|head|javascript|page|drive|system|translations>`\n" &
      "  .i `nim r tools/build.nim cll <directory>`\n" &
      "  .i `nim r tools/build.nim tatoeba <export>`\n" &
      "  .i `nim r tools/build.nim wikipedia <directory>`\n"
    ## le selci'a poi selsku va'o lo nu lo nu pilno cu srera
  SYSTEM = [
    ("lojban-common",
      "lo liste be lo valsi be'o pe `Logical Language Group` zi'e noi `lists` .e `head` .e lo " &
      "cipra cu tcidu ke'a"),
    ("coreutils",
      "`sha256sum` noi `lists` .e `head` .e vo minde be lo selci'a .e `koch fetch-assets` pe " &
      "`drive` cu cipra lo snina'u sepi'o ke'a ku'o .e `sleep` .e `head` .e `timeout` vu'o noi " &
      "lo jitfa `Chromium` pe `test_drive.nim` cu pilno ke'a"),
    ("curl",
      "lo samtci poi cpacu lo papri ku'o noi `translations` cu cpacu la .alis. .e la .oz. " &
      "sepi'o ke'a zi'e noi `koch fetch-assets` pe `drive` cu cpacu `Chromium` sepi'o ke'a zi'e " &
      "noi lo jitfa `Chromium` pe `test_drive.nim` cu cpedu fi le samtci pe le nu cipra sepi'o " &
      "ke'a"),
    ("util-linux",
      "`setsid` noi pa jitfa `Chromium` pe `test_drive.nim` cu zbasu pa pruce poi jatna pa " &
      "girzu pe vo'a ku'o sepi'o ke'a"),
    ("unzip",
      "lo samtci poi kargau le vreji pe `Chromium` ku'o noi `drive` cu nitcu ke'a"),
    ("libbrotli1",
      "lo samtci poi kargau lo datnyvei pe `woff2` ku'o noi `koch drive` cu tcidu lo lertai " &
      "sepi'o ke'a"),
  ]
    ## lo bakfu poi lo minde cu nitcu ke'a
    ##   .i ro le bakfu cu kansa lo krinu to `Article II.8` toi
    ##   .i lo minde po'u `system` cusku lo cmene po'o



#[ ni'o ni'o ni'o lo minde ]#

proc refuseDigests(sources: openArray[(string, string, string)], module = "lists.nim"): int =
  ## cusku ro krasi poi lo snina'u pe ke'a cliva lo stodi pe ke'a
  ##   .i ro krasi cu seldu'a ta'i lo cmene .e lo snina'u .e lo stodi
  ##   .i kancu lo selsku
  for (name, digest, pin) in sources:
    if digest == pin: continue
    stderr.writeLine "le snina'u pe `" & name & "` cu bilga lo ka du le stodi pe `tools/" & module &
        "` .i ko tcidu lo frica gi'e ba bo galfi le stodi .i ku'i `" & digest & "`"
    inc result


proc writeLists(): int =
  ## ciska le re datnyvei va'o lo nu ro le re snina'u cu mapti lo stodi pe vo'a
  let
    gismu = readSource("gismu.txt")
    cmavo = readSource("cmavo.txt")
  if refuseDigests([
    ("gismu.txt", gismu.digest, DIGEST_GISMU),
    ("cmavo.txt", cmavo.digest, DIGEST_CMAVO),
  ]) > 0:
    return 1
  createDir(PATH_GISMU.parentDir)
  writeFile(PATH_GISMU, toModuleGismu(gismu.text.toEntriesGismu, gismu.digest))
  writeFile(PATH_CMAVO, toModuleCmavo(cmavo.text.toEntriesCmavo, cmavo.digest))
  echo PATH_GISMU
  echo PATH_CMAVO


proc compareLists(): int =
  ## karbi ro snina'u lo stodi pe le snina'u
  ##   .i karbi le re datnyvei poi selzba ku'o le re datnyvei poi selpu'i
  ##   .i jarco li 1 va'o lo nu su'o da frica
  let
    gismu = readSource("gismu.txt")
    lujvo = readSource("lujvo.txt")
    cmavo = readSource("cmavo.txt")
    rendered = [
      (PATH_GISMU, toModuleGismu(gismu.text.toEntriesGismu, gismu.digest)),
      (PATH_CMAVO, toModuleCmavo(cmavo.text.toEntriesCmavo, cmavo.digest)),
    ]
  var count_differing = refuseDigests([
    ("gismu.txt", gismu.digest, DIGEST_GISMU),
    ("lujvo.txt", lujvo.digest, DIGEST_LUJVO),
    ("cmavo.txt", cmavo.digest, DIGEST_CMAVO),
  ])
  for (path, text) in rendered:
    if fileExists(path) and readFile(path) == text: continue
    stderr.writeLine "le liste pe `" & path & "` cu bilga lo ka mintu le liste poi ca se zbasu " &
        ".i ko pilno `lists`"
    inc count_differing
  if count_differing > 0: 1 else: 0


proc writeCll(directory: string): int =
  ## ciska lo mupli .e lo notci vu'o pe `CLL 1.1` va'o lo nu lo snina'u pe le papri poi se tcidu cu
  ##     mapti lo stodi pe vo'a
  let book = readBook(directory)
  if refuseDigests([("CLL 1.1", book.digest, DIGEST_CLL)], "cll.nim") > 0: return 1
  createDir(PATH_EXAMPLES.parentDir)
  writeFile(PATH_EXAMPLES, book.toModuleExamples)
  writeFile(PATH_NOTICE, book.toNotice)
  echo PATH_EXAMPLES
  echo PATH_NOTICE


proc writeTatoeba(path: string): int =
  ## ciska le stomupli pe `Tatoeba` ge'u .e lo notci pe le mupli va'o lo nu lo snina'u pe le vreji
  ##     cu mapti lo stodi pe vo'a
  ##   .i kancu lo jufra pe le mulvei ja'i ro seljdi gi'e cusku lo namcu
  let (sentences, digest) = readSentences(path)
  if refuseDigests([("Tatoeba", digest, DIGEST_TATOEBA)], "tatoeba.nim") > 0: return 1
  let sample = sentences.toSample(digest)
  createDir(PATH_SENTENCES.parentDir)
  writeFile(PATH_SENTENCES, sample.toModuleSentences)
  writeFile(PATH_NOTICE_TATOEBA, sample.toNotice)
  echo PATH_SENTENCES
  echo PATH_NOTICE_TATOEBA
  echo "le mulvei cu vasru ", $sample.count_sentences, " jufra .i le mupli cu vasru ",
      $sample.sentences.len, " jufra .i le mupli cu jarco ", $sample.count_features, " tcila"
  var verdicts: seq[(int, string)]
  for verdict, count in sample.counts: verdicts.add (-count, verdict)
  for (count, verdict) in verdicts.sorted:
    echo $(-count), "\t", (if verdict.len == 0: "se tcidu" else: verdict)


proc writeWikipedia(directory: string): int =
  ## ciska lo prosa pe `Wikipedia` ge'u .e lo notci pe le prosa va'o lo nu lo snina'u pe le terspu
  ##     cu mapti lo stodi pe vo'a
  let
    articles = readArticles(directory)
    digests = [("Wikipedia", articles.digest, DIGEST_WIKIPEDIA)]
  if refuseDigests(digests, "wikipedia.nim") > 0: return 1
  createDir(PATH_ARTICLES.parentDir)
  writeFile(PATH_ARTICLES, articles.toModuleArticles)
  writeFile(PATH_NOTICE_WIKIPEDIA, articles.toNotice)
  echo PATH_ARTICLES
  echo PATH_NOTICE_WIKIPEDIA
  for article in articles.articles:
    echo "`", article.title, "` cu vasru ", $article.paragraphs.len, " ju'agri .i ",
        $article.paragraphs.countIt(it.verdict.len == 0), " ju'agri cu se tcidu"


proc writeTranslations(): int =
  ## cpacu ro xe fanva gi'e karbi lo snina'u pe le xe fanva lo stodi pe le snina'u
  ##   .i kancu lo pagbu be le xe fanva ja'i ro seljdi gi'e cusku lo namcu
  let root = getCurrentDir()
  for translation in TRANSLATIONS:
    let digest = translation.fetchTranslation(root)
    if refuseDigests([(translation.name, digest, translation.digest)], "translations.nim") > 0:
      result = 1
      continue
    let paragraphs = translation.readTranslation(root).get
    var counts: CountTable[string]
    for paragraph in paragraphs: counts.inc paragraph.reading.verdict
    echo "`", translation.name, "` cu vasru ", $paragraphs.len, " ju'agri .i ", $counts[""],
        " ju'agri cu se tcidu"
    var verdicts: seq[(int, string)]
    for verdict, count in counts:
      if verdict.len > 0: verdicts.add (-count, verdict)
    for (count, verdict) in verdicts.sorted: echo $(-count), "\t", verdict


proc writeJavascript(): int =
  ## fanva `PATH_BRIDGE` jo'u le mulno genturfa'i fu `PATH_SCRIPT` gi'e cusku lo judri .e lo ni le
  ##     datnyvei cu barda
  ##   .i le fanva cu du le fanva poi pu fanva le vi jitro samtci
  ##   .i le jitro samtci no roi pilno lo datfanva po'u `nim` poi `PATH` vasru ke'a
  ##
  ## ni'o `-d:release` ralte ro cipra gi'e vimcu lo vreji be lo nu pilno lo fancu be'o .e lo vreji
  ##     be lo linji to `config/nim.cfg` pe le selstofanva toi
  ##   .i lo cipra pe `tests/browser/` se fanva sepi'o `-d:release` ji'a
  ##   .i se ki'u bo le cipra cu cipra le selzba poi selbe'i lo pilno
  ##   .i se to'e cuxna fa `-d:danger` noi vimcu ro cipra be lo korbi .e lo selku'e le selzba poi lo
  ##       pilno cu pilno ke'a
  if compileJs(PATH_BRIDGE, PATH_SCRIPT) != 0: return 1
  echo PATH_SCRIPT
  echo "le datnyvei cu vasru ", $getFileSize(PATH_SCRIPT), " me `byte`"


proc main(): int =
  ## gasnu le minde poi le pamoi sumti cu cmene ke'a
  ##   .i lo minde po'u `cll` .e `tatoeba` .e `wikipedia` cpacu lo judri ta'i le remoi sumti
  ##   .i le pagbu poi cuxna lo minde cu selkra `case paramStr(1)` ta'i lo nu `koch` tcidu le pagbu
  ##   .i `koch` cpacu `drive` .e `head` .e `system` le pagbu po'o to `test_build_script.nim` toi
  if paramCount() == 2 and paramStr(1) == "cll": return writeCll(paramStr(2))
  if paramCount() == 2 and paramStr(1) == "tatoeba": return writeTatoeba(paramStr(2))
  if paramCount() == 2 and paramStr(1) == "wikipedia": return writeWikipedia(paramStr(2))
  if paramCount() != 1:
    stderr.write USAGE
    return 2
  case paramStr(1)
  of "lists": writeLists()
  of "head": compareLists()
  of "translations": writeTranslations()
  of "javascript": writeJavascript()
  of "page": writePage()
  of "drive": runDrive()
  of "system":
    for (name, _) in SYSTEM: echo name
    0
  else:
    stderr.write USAGE
    2


when isMainModule:
  quit main()
