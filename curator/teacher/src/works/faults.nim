## Name four works, and each fault of speed that person can plant in their frames.
##   Each fault is one kind of lists on #1698, and takes reading of its own to find.
##   So rule on profilers can point at fault here for each reading that it asks for.
##     Record maps each row of those lists to its fault (`PROVENANCE.md`, Planted faults).
##   Fault changes what frame costs, and never what it draws; `tests/suites_works.nim` holds that.
##     Cost: fault whose picture differs, as fill spread over many frames, has no place here.
##   Frame takes any set of faults, and empty set is lean frame.
##     Faults of one loop meet in one walk, so they compound: copy in walk that goes too far.
##     Each loop has two versions: lean one, and one that asks for each fault as it runs.
##       Rejected: version for each set, which makes 128 of each loop, and doubles with each fault.
##       Cost: fault in second version pays for those questions too (`PROVENANCE.md`, Figures).

{.experimental: "strictFuncs".}

import std/sequtils


type  #  Define works, and faults of their frames.
  Work* {.pure.} = enum  ## Define works, in order that page and terminal show them.
    Attractor  ## Draw list of points that all move in each frame.
    Julia  ## Draw picture whose each cell comes from one long sum.
    Lace  ## Draw one grid that seldom changes, and fades between two steps.
    Texts  ## Search list of short texts, as program in terminal does.

  Fault* {.pure.} = enum  ## Define faults that person can plant; each doc ends with its reading.
    Copied  ## Copy value whole, where code can read it in place: copies, and their bytes.
    Built  ## Build new storage for each item, where one can serve all: allocations.
    Grown  ## Gather items in list that grows from empty: bytes copied, each time it moves.
    Filled  ## Fill storage with zeros, then write it again: bytes written.
    Called  ## Take light step by call, where compiler can put it inline: calls, instructions.
    Overrun  ## Walk past last item that anybody needs: steps beside live items.
    Repeated  ## Derive one answer again for each item: derivations in frame.
    Unchanged  ## Derive again what did not change since last frame: steps of stage that can rest.
    Searched  ## Search whole list for each item, where index gives answer: comparisons.
    Unread  ## Derive result that nobody reads: runs of stage whose reader is closed.
    Clocked  ## Read clock for each item, where one reading times all: runs of stage.
    Bursting  ## Answer each act at once, where last one alone shows: runs beside acts.
    Hoarded  ## Keep past states that nobody reads: live memory, and time of collections.
    LaidOut  ## Read size of element after each write, so browser lays page out: layouts.
    Rebuilt  ## Build element of page again, where one that stands can stay: elements made.
    Blurred  ## Blur picture behind panel: time that browser takes to paint.
    ReadBack  ## Read canvas back in each frame: time that code waits for browser.

  Faults* = set[Fault]  ## Define faults of one frame; none makes it lean.


const  #  Group works and faults by where they stand.
  WORKS_DRAWN* = {Work.Attractor, Work.Julia, Work.Lace}
    ## Hold works that draw picture, so that page shows them.
  FAULTS_BROWSER* = {Fault.LaidOut, Fault.Rebuilt, Fault.Blurred, Fault.ReadBack}
    ## Hold faults that stand in page, and not in work.
  FAULTS_WORK* = {Fault.low..Fault.high} - FAULTS_BROWSER  ## Hold faults that stand in work.
  FAULTS_ITEM* = {Fault.Copied, Fault.Built, Fault.Grown, Fault.Filled, Fault.Called,
      Fault.Overrun, Fault.Repeated}
    ## Hold faults that stand in walk over items of work, where they compound.
    ##   Search stands in shading, but in texts, whose items it compares.


func named*(faults: Faults): string =
  ## Name faults of frame in one word of column: `Lean`, one fault, or count of them.
  case faults.card
  of 0: "Lean"
  of 1: faults.toSeq.mapIt($it)[0]
  else: $faults.card & " faults"
