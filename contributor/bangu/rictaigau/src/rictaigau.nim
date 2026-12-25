## Name project, as its folder and its package spell it.
##   Name is lujvo, i.e. compound word, of tanru `tricu tarmi gasnu`.
##     It means topiarist, who gives trees their form.
##     Each project of `bangu` takes name of role that tends trees.
##   Name is joined from its rafsi, i.e. short forms of its three words (II.1).
##     So no literal spells it whole, and its suite holds each rafsi to its word.
##     Cost: search for whole name does not find its declaration.
##   Authority is `CLL`, Complete Lojban Language, whose section 4.6 numbers letters of word:
##
##   |--------------|-------|-------|---------|----------------------|
##   | Part         | Word  | Rafsi | Letters | Meaning              |
##   |--------------|-------|-------|---------|----------------------|
##   | `Part.Tree`  | tricu | ric   | 234     | tree                 |
##   | `Part.Form`  | tarmi | tai   | 125     | form of thing        |
##   | `Part.Agent` | gasnu | gau   | 125     | one who brings about |
##   |--------------|-------|-------|---------|----------------------|

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/strutils


type Part* {.pure.} = enum  ## Define each word of tanru that names project, in its order.
  Tree = "tricu"
  Form = "tarmi"
  Agent = "gasnu"


const  #  Spell name from short form of each of its words.
  LUT_RAFSI_BY_PART*: array[Part, string] = [Part.Tree: "ric", Part.Form: "tai", Part.Agent: "gau"]
    ## List rafsi that each word gives name.
  NAME* = LUT_RAFSI_BY_PART.join("")
    ## Name project, with no hyphen between its rafsi.
    ##   `ct` is pair that CLL 3.6 permits, and `tai` needs no test of step 5 of CLL 4.11.
