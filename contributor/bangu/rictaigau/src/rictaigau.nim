## ciska le cmene be le vi selgu'a ta'i lo nu jorne ci rafsi
##   .i zo rictaigau noi lujvo fo lu tricu tarmi gasnu li'u cu sinxa lo gunka poi dunda lo tarmi lo
##       tricu
##   .i ro selgu'a pe `bangu` cu se cmene lo gunka poi kurji lo tricu to `#920` toi
##   .i no lerpoi pe le samtci cu vasru le mulno cmene to `Article II.1` toi
##   .i `suites/test_rictaigau.nim` cipra lo du'u le genturfa'i cu fendi le cmene fi le ci valsi
##
##   |--------------|----------|------------------|
##   | lo cmene     | lo valsi | lo rafsi         |
##   |--------------|----------|------------------|
##   | `Part.Tree`  | zo tricu | zoi gy. ric .gy. |
##   | `Part.Form`  | zo tarmi | zoi gy. tai .gy. |
##   | `Part.Agent` | zo gasnu | zoi gy. gau .gy. |
##   |--------------|----------|------------------|

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/strutils


type Part* {.pure.} = enum  ## le ci valsi be le tanru poi cmene le vi selgu'a ku'o ta'i le porsi
  Tree = "tricu"
  Form = "tarmi"
  Agent = "gasnu"


const  # le pagbu be le cmene
  LUT_RAFSI_BY_PART*: array[Part, string] = [Part.Tree: "ric", Part.Form: "tai", Part.Agent: "gau"]
    ## le rafsi poi ro valsi cu dunda ke'a le cmene
  NAME* = LUT_RAFSI_BY_PART.join("")
    ## le cmene be le vi selgu'a
    ##   .i no lerjo'e cu zvati lo jbini be le rafsi to `CLL 4.11` toi
