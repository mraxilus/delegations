discard """
action: run
cmd: "nim c --hints:off -d:testing -d:nimUnittestOutputLevel:PRINT_FAILURES $options $file"
matrix: "-d:nimAllocStats -d:release --gcc.options.speed:-O1"
"""
## pilno ro cipra poi zvati `suites/` ta'i pa samtci
##   .i se ki'u bo le liste .e le fadni samtci pe `Nim` se fanva pa roi
##   .i `nimAllocStats` cu kancu lo nu cpedu lo canlu to `test_nif.nim` toi
##   .i de'i `2026-12-31` lo nu cipra cu nitcu `90 s` va'o lo nu `release` .e `-O1` cu se pilno gi'e
##       nitcu `271 s` secau la'e di'u
##   .i ro nu birti cu stali
##   .i jdima fa lo nu lo cipra poi spofu na cusku lo stuzi pe lo srera
##
## ni'o le vi datnyvei cu seltai lo tarmi be `curator/overseer/tests/test_suites.nim` noi
##     `STYLE.md §6` cusku ke'a ta'i lo mupli
##   .i le tarmi cu rapselci'a vi ki'u lo nu le vi selgu'a cu cpacu no da pe `curator`
##   .i se ki'u bo lo nu cikre pa le re datnyvei cu mulno va'o lo nu cipra fi le drata kei po'o to
##       `Article II.9` toi
##
## ni'o ro cipra cu zvati lo datnyvei pe vo'a gi'e selcpa sepi'o `import` gi'e na selcpa sepi'o
##     `include`
##   .i se ki'u bo lo djufancu pe re cipra cu no roi damba
##   .i ro cipra cu ka'e gunka ji'a ta'i lo nu sepli sepi'o `nim r tests/suites/test_<module>.nim`
##   .i lo liste be lo selcpa cu se tcidu fi `suites/` ca lo nu fanva gi'e no roi selci'a
##   .i se ki'u bo ro cipra poi se jmina cu selpli
##
## ni'o no seljdi ca lo nu fanva cu rinka lo nu le samtci cu sisti ba lo pamoi nu fliba
##   .i se ki'u bo pa nu gunka cu jarco ro cipra poi fliba
##   .i jdima fa lo nu lo srera pe lo nu fanva pa cipra cu fanta lo nu ro cipra cu gunka

{.warning[UnusedImport]: off.}  # lo cipra cu gunka mu'i lo selja'e gi'e benji no da

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, macros, os, strutils]


macro importSuites(): untyped =
  ## cpacu ro `suites/test_*.nim` ta'i lo porsi sepi'o lo muljudri
  ##   .i lo judri poi na mulno cu se tcidu ja'i lo stuzi be `macros.nim` gi'e na se tcidu ja'i lo
  ##       stuzi be le vi datnyvei
  let directory = currentSourcePath().parentDir / "suites"
  var names: seq[string]
  for kind, name in walkDir(directory, relative = true):
    if kind == pcFile and name.startsWith("test_") and name.endsWith(".nim"): names.add name
  names.sort
  result = newStmtList()
  for name in names: result.add nnkImportStmt.newTree(newLit(directory / name))


importSuites()
