## Define one entry of each word list of Logical Language Group, as project commits them.
##   `lists/gismu.nim` and `lists/lujvo.nim` hold entries.
##   `tools/lists.nim` writes both from files Debian package `lojban-common` installs.
##   `nim r tools/build.nim head` compares them with those files daily.
##
##   |-------------|-----------------------|----------------------------------------------|
##   | Field       | Source                | Columns, or field of `:`-separated line      |
##   |-------------|-----------------------|----------------------------------------------|
##   | word        | `gismu.txt`           | 2 .. 6                                       |
##   | keyword     | `gismu.txt`           | 21 .. 40                                     |
##   | hint        | `gismu.txt`           | 42 .. 61                                     |
##   | definition  | `gismu.txt`           | 63 .. 158                                    |
##   | word        | `lujvo.txt`           | field 1, before `#` where line has one       |
##   | notation    | `lujvo.txt`           | `English` where field 1 holds `#`            |
##   | parts       | `lujvo.txt`           | field 2, or text after `#`; split at `+`     |
##   | gloss       | `lujvo.txt`           | field 3, or field 2 after `#`                |
##   |-------------|-----------------------|----------------------------------------------|
##
##   Lists are committed as typed Nim, not as text files.
##   Checker reads no `.txt`, and Nim compiler checks each field against these types.
##   JSON would not check them.
##   Fields kept are those tagging and search read, or `read` subcommand shows.
##   Textbook lesson, frequency, notes and place structure of lujvo are left out.
##     Cost: subcommand wanting one of those changes converter and both lists in one commit.
##   Gismu list keeps word and English.
##   Rafsi of each word stand in gismu list of `ricysoho`, which reads them by rules of CLL.
##   English gives meaning, never validity, so it stays here, as Architect ruled.
##   Type takes qualifier `English`.
##   It does so since parser exports its own `EntryGismu` from module of this name.
##   No qualifier tells two modules of one name apart.
##   Word stays beside English, so `english.nim` holds both lists to one order.
##   Fields every line holds take `{.requiresInit.}` (CONTRIBUTOR.md, Data).
##     So constructor lacking one fails compile, naming entry.
##     Fields are word, keyword and definition of gismu; word, notation, parts and gloss of lujvo.
##     Hint is empty by right, so stays unmarked.
##     Notation needs it most: its zero value `Lojban` would read English line as lojban.
##     Cost: `var` of entry needs value, and `mapIt` over entries fails compile.
##     `mapIt` fails since it declares `var it`; suites read fields by loop or `collect`.
##     Seq of entries warns `UnsafeSetLen` and `UnsafeDefault` where it grows.
##     `newSeq` of entries warns `ProveInit`, which Nim says becomes error.
##     So suites build with `newSeqOfCap`.

{.experimental: "strictFuncs".}


type  #  Define one entry of each word list, and how lujvo list writes its tanru.
  EntryGismuEnglish* = object
    ## Define English of one line of gismu list: gismu, or cmavo carrying rafsi.
    word* {.requiresInit.}: string  ## Hold word itself; five letters for gismu, fewer for cmavo.
    keyword* {.requiresInit.}: string  ## Hold English gloss keyword.
    hint*: string  ## Hold second English hint word, often empty.
    definition* {.requiresInit.}: string  ## Hold place structure in English, i.e. `x1 is ... x2`.

  Notation* {.pure.} = enum  ## Define how lujvo list writes tanru of one line.
    Lojban  ## Mark `word:part+part:gloss`, parts gismu or cmavo.
    English  ## Mark `word#keyword+keyword:gloss`, parts English keywords of gismu, or phrases.

  EntryLujvo* = object  ## Define one well-formed line of lujvo list.
    word* {.requiresInit.}: string  ## Hold lujvo as list spells it.
    notation* {.requiresInit.}: Notation  ## Hold language parts are written in.
    parts* {.requiresInit.}: seq[string]
      ## Hold parts of tanru lujvo stands for, as list writes them, in order.
    gloss* {.requiresInit.}: string  ## Hold English gloss.
