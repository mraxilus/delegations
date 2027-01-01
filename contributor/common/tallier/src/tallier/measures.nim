## Define what tallier measures, how far each count reaches, and figures of one stretch of work.
##   Figure that tallier cannot take is absent, and never 0, so each read gives `Option` (IV.4).
##     Zero says that work was looked for and none was found.
##   Coverage belongs to program that runs, and not to one figure: target, build and engine decide
##       it. So `Instrument` states it once, at each start.
##     Counter must rise once under control of its own before its zero is believed.
##       Cost: control copies, fills and allocates once at each start.
##   Names here are identifiers and no shown words: importer maps each to its own table (XIII).
##   Figures are floats, since JS holds no integer past 2^53 and time needs fraction anyway.
##     Cost: count past 2^53 loses its last digit.

{.experimental: "strictFuncs".}

import std/options


type  #  Define measures, their coverage, and figures.
  Measure* {.pure.} = enum  ## Define each quantity that Watch takes.
    Time,  ## Measure milliseconds of clock.
    TimeProcessor,
      ## Measure milliseconds that processor spent on threads of program, where start asks for it.
      ##   Over `Time`, it gives cores at work: 0 where stage waits, 3 where three threads run.
      ##     It adds up all threads, so stage that waits reads 1 while another thread works.
    Copies,  ## Count values copied, each with all that it holds as one.
    BytesCopied,
    Fills,  ## Count stretches of memory filled with one byte, as default value is.
    BytesFilled,
    Allocations,  ## Count blocks that allocator gave; on page, typed arrays alone.
    BytesAllocated,
    BytesHeld,  ## Give growth of memory that thread holds; below 0 where it gave more back.
    Elements,  ## Count elements of page made, attached or not.
    SizesRead,
      ## Count reads of size or place on page, each of which can force layout.
      ##   Call that needs layout by itself counts too, as `focus` or scroll does.
    TimeLayoutForced  ## Measure milliseconds that those reads took, nearly all of it layout.
      ##   Handler that such call runs stands outside it.

  Coverage* {.pure.} = enum  ## Define how far figures of one measure reach.
    Absent,  ## Say that no figure can be taken here.
    Least,  ## Say that some escape, so figure means at least so many.
    Whole  ## Say that each one that Nim makes for program is counted.

  Gap* {.pure.} = enum  ## Define why coverage is not whole.
    Target,  ## Say that target has no such thing, or no way to count it is known there.
    Build,  ## Say that flag of build decides it, as `-d:nimAllocStats` does for allocations.
    Compiler,  ## Say that compiler writes some inline, where no call exists to count.
    Engine,  ## Say that engine of page makes some by ways that no script can see.
    Threads,  ## Say that other threads hold some, which thread that asks cannot see.
    Choice  ## Say that reader did not ask for it at start.

  Unseen* {.pure.} = enum  ## Define work that no figure of tallier shows on its target.
    Painting,  ## Name work of graphics processor, and of process that paints page.
    Collection,  ## Name collection of memory, which lands in stage that it interrupts.
    Literals,  ## Name objects and lists of page that code writes as literals.
    Host,  ## Name script of window around page, where it runs under 50 ms.
    Tasks,  ## Name long tasks of page, where engine reports none.
    Scripts  ## Name scripts of page by name, where engine names none.

  Amounts* = array[Measure, float]  ## Define raw amount of each measure, absent ones too.

  Coverages* = array[Measure, Coverage]  ## Define coverage of each measure.

  Instrument* = object  ## Define what tallier can take in this program, read at each start.
    coverage*: Coverages
    gaps*: array[Measure, set[Gap]]
    unseen*: set[Unseen]  ## List what stays hidden, so silence is never read as health.
    ms_step*: Option[float]  ## Give smallest step of clock, none where no start saw it move.
    ms_stage*: Option[float]
      ## Give time that one stage costs tallier itself, none if unread.
      ##   On page, first start of tally that takes same things gives it, and later ones keep it.

  Figures* = object  ## Define figures of one stretch of work, read by measure alone.
    values: Amounts
    is_taken: array[Measure, bool]



#[ Figures ]#

func initFigures*(values: Amounts, coverage: Coverages): Figures =
  ## Make figures of raw amounts, absent where coverage of measure is.
  for measure in Measure:
    result.is_taken[measure] = coverage[measure] != Coverage.Absent
    if result.is_taken[measure]: result.values[measure] = values[measure]


func `[]`*(figures: Figures, measure: Measure): Option[float] =
  ## Get figure of measure, none where it could not be taken.
  if figures.is_taken[measure]: some(figures.values[measure]) else: none(float)
