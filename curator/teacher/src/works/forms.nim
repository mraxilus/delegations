## Name four works, and each form that frame of work can take: lean, or with one fault planted.
##   Each fault is one kind of lists on #1698, and takes reading of its own to find.
##   So rule on profilers can point at fault here for each reading that it asks for.
##     Record maps each row of those lists to its fault (`PROVENANCE.md`, Planted faults).
##   Fault changes what frame costs, and never what it draws; `tests/suites_works.nim` holds that.
##     Cost: fault whose picture differs, as fill spread over many frames, has no form here.
##   Frame takes one form at time, so reading of profiler has one cause to name.
##     Cost: two faults that hide each other stay unshown.

{.experimental: "strictFuncs".}


type  #  Define works, and forms of their frames.
  Work* {.pure.} = enum  ## Define works, in order that page and terminal show them.
    Attractor  ## Draw list of points that all move in each frame.
    Julia  ## Draw picture whose each cell comes from one long sum.
    Lace  ## Draw one grid that seldom changes, and fades between two steps.
    Texts  ## Search list of short texts, as program in terminal does.

  Form* {.pure.} = enum  ## Define forms of frame; each doc after first ends with its reading.
    Lean  ## Hold no fault.
    Copied  ## Copy value whole, where code can read it in place: copies, and their bytes.
    Built  ## Build new storage for each item, where one can serve all: allocations.
    Filled  ## Fill storage with zeros, then write it again: bytes written.
    Called  ## Take light step by call, where compiler can put it inline: calls, instructions.
    Overrun  ## Walk past last live item, up to bound of storage: steps beside live items.
    Repeated  ## Derive one answer again for each item: derivations in frame.
    Searched  ## Search whole list for each item, where index gives answer: comparisons.
    Unread  ## Derive result that nobody reads: runs of stage whose reader is closed.
    Bursting  ## Answer each act at once, where last one alone shows: runs beside acts.
    Hoarded  ## Keep past states that nobody reads: live memory, and time of collections.
    LaidOut  ## Read size of element after each write, so browser lays page out: layouts.
    Rebuilt  ## Build element of page again, where one that stands can stay: elements made.
    Blurred  ## Blur picture behind panel: time that browser takes to paint.
    ReadBack  ## Read canvas back in each frame: time that code waits for browser.

const  #  Group works and forms by where they run.
  WORKS_DRAWN* = {Work.Attractor, Work.Julia, Work.Lace}
    ## Hold works that draw picture, so that page shows them.
  FORMS_BROWSER* = {Form.LaidOut, Form.Rebuilt, Form.Blurred, Form.ReadBack}
    ## Hold forms whose fault stands in page, and not in work.
