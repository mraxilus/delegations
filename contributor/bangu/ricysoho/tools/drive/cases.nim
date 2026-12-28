## ciska ro se cipra pe le papri pe lo tricu to `tests/browser/suite_tree.nim` toi
##   .i `tools/browser.nim` cu fanva gi'e jitro le vi samtci
##   .i ki'u bo le pixra be le srera cu nitcu `crier`
##   .i ku'i le jitro samtci ka'e cpacu no bakfu to `CONTRIBUTOR.md, Dependencies` toi
##   .i jdima fa lo nu lo nu cipra cu fanva pa samtci za'u re'u

{.experimental: "strictFuncs".}

import std/[os, strutils]

import ../../src/browser/tree
import ../../src/ricysoho/[live, samples, terms]
import ../../tests/suites/corpora


const  # lo stodi pe le se cipra
  DIRECTORY_TREE = "build" / "drive" / "tree"
    ## lo vasru be lo se cipra pe le papri pe lo tricu
    ##   .i ji'a vasru lo pixra poi le jbezba cu dunda ke'a
  TEXTS_TREE = [
    "mi klama le zarci",
    "mi klama le",  # le jufra cu denpa lo sumti
    "mi klama le zarci .i do cu cu klama",  # pa srera be le gerna
    "mi klama le .i do cadzu",  # le gerna cu sisti ba le romoi valsi pe pa jufra
    "mi si do klama zoi gy. a & <b> .gy. .i fa'o blah",  # `CLL 19.13` .e `CLL 19.15`
    "lo mlatu xyzzq cu klama\n\nmi klama\nle zarci",  # pa valsi cu srera
    "li 16 du .i li 5% cu du li $5",  # lo sinxa poi sinxa lo cmavo
    "coi \u{1F600} mi klama",  # pa lerfu poi zmadu `U+FFFF`
  ]
    ## lo cmalu se cipra pe le papri pe lo tricu
  WORDS_BOOK = 10_000
    ## lo ni pa clani se cipra cu vasru su'o valsi
    ##   .i ri selzba lo selci'agri to `corpora.nim` toi ki'u lo nu no selfi'i cu selra'e `git`


proc main() =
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


main()
