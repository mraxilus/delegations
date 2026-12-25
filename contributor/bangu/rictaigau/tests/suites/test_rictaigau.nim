## cipra lo du'u le cmene be le vi selgu'a cu mapti le javni pe `CLL` ge'u .e le cmene be le vasru
##     .e le cmene be le bakfu
##   .i le genturfa'i cu fendi le cmene fi lo rafsi ja'i le gimste
##   .i se ki'u bo le cipra cu fliba va'o lo nu pa rafsi cu sinxa pa drata valsi

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[os, sequtils, strutils, unittest]

import ricysoho/tanru

import ../../src/rictaigau


suite "Chapter 4":
  test "Section 4.11":
    let reading = NAME.readWord
    check reading.is_word
    check reading.tanru.parts.mapIt($it) == rictaigau.Part.toSeq.mapIt($it)  # 4.11


  test "Section 4.12":
    check $readWord("tricytarmygasnu").tanru == NAME  # 4.12
    check $readWord("rictamgau").tanru == NAME  # 4.12



suite "Internal: Name":
  test "folder and package of project carry its name":
    let folder = currentSourcePath().parentDir.parentDir.parentDir
    check folder.lastPathPart == NAME
    check fileExists(folder / NAME & ".nimble")
