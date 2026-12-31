## Hold what reader sees in its place while things above it change (`src/desktop/anchoring.nim`).
##
## Authority is `scroll_anchor.cc` of Chromium 161, whose rule header of that module gives.
##   Walks of `tools/alike.nim` hold same rule against browser itself, over real drawer.

{.experimental: "strictFuncs".}

import std/[math, options, random, sequtils, unittest]

when not defined(js):
  import ../../src/desktop/anchoring


  const
    VIEW = 800.0  ## Show so many pixels of list at once.
    ROWS = 40
    SAMPLES = 2_000
    SAMPLES_LEAST = 500  ## Expect so many that no end of list cut short.

  type
    Item = tuple[rank, stamp: int, height: float]  ## Define one row, from top.

    Drawer = object  ## Define what panel and Dear ImGui keep between frames.
      anchoring: Anchoring
      scroll: float


  func height(items: seq[Item]): float = items.mapIt(it.height).foldl(a + b, 0.0)
    ## Add heights up.


  func place(items: seq[Item], rank: int): Option[float] =
    ## Find where row starts, from top of list.
    var top = 0.0
    for item in items:
      if item.rank == rank: return some(top)
      top += item.height


  func ending(items: seq[Item]): float = max(0.0, round(items.height - VIEW))
    ## Find where scroll ends, which is whole pixel.


  func lay(drawer: var Drawer, items: seq[Item], typed = -1, is_free = false) =
    ## Lay list out for one frame, and scroll as panel does after it.
    ##   Row of rank `typed` holds field that keyboard is in.
    drawer.anchoring.begin(drawer.scroll, VIEW, is_free)
    var y = -drawer.scroll
    for item in items:
      let top = y + drawer.scroll + drawer.anchoring.shift
      y -= drawer.anchoring.hold(
        Block(piece: Piece.Row, rank: item.rank, stamp: item.stamp, top: top)
      )
      drawer.anchoring.note(item.height, is_typed = item.rank == typed)
      y += item.height
    drawer.anchoring.finish(items.height)
    doAssert drawer.anchoring.shift >= -drawer.scroll, "Rows must not leave gap over first one."
    # Drop part of pixel and cut scroll at end of list, as Dear ImGui does before next frame.
    drawer.scroll = clamp(floor(drawer.scroll + drawer.anchoring.shift), 0.0, items.ending)


  func shown(drawer: Drawer, items: seq[Item], rank: int): float =
    ## Find where row stands in view.
    items.place(rank).get - drawer.scroll


  func rows(count: int): seq[Item] =
    ## Build list of equal rows.
    for rank in 0..<count: result.add (rank, 0, 60.0)


  func scrolled(items: seq[Item], scroll: float, typed = -1): Drawer =
    ## Build drawer that stood there for frame before.
    result.scroll = scroll
    result.lay(items, typed)
    result.lay(items, typed)



suite "Anchoring":
  when defined(js):
    test "drawer of window":
      skip()  # Browser holds its page itself.
  else:
    test "a row that shows stays in its place while rows above it come, go and grow":
      var
        generator = initRand(20)
        count_free = 0
      for sample in 1..SAMPLES:
        var
          items = rows(ROWS)
          drawer = items.scrolled(float(generator.rand(61..1500)))
        let
          first = int(drawer.scroll) div 60
          before = drawer.shown(items, first)
          rank = generator.rand(first - 1)
        case generator.rand(2)
        of 0: items.delete(rank)
        of 1: items.insert((ROWS + sample, 0, 61.0), rank)
        else: items[rank].height += float(generator.rand(-40..300))
        let is_cut = items.place(first).get - before notin 1.0..items.height - VIEW - 1.0
        drawer.lay(items)
        drawer.lay(items)
        if is_cut: continue
        inc count_free
        check drawer.shown(items, first) == before
      check count_free >= SAMPLES_LEAST


    test "a row that goes, or is built anew, leaves hold to the next one that shows":
      for is_gone in [false, true]:
        var
          items = rows(ROWS)
          drawer = items.scrolled(610)  # Cuts row 10.
        let before = drawer.shown(items, 11)
        if is_gone: items.delete(10)
        else: items[10] = (10, 1, 660.0)
        drawer.lay(items)
        drawer.lay(items)
        check drawer.shown(items, 11) == before


    test "the anchor stays the same one until the reader scrolls":
      var
        items = rows(ROWS)
        drawer = items.scrolled(610)
      let before = drawer.shown(items, 11)
      # Build row 10 anew and shorter, so row 11 is held and row 9 shows again.
      items[10] = (10, 1, 20.0)
      drawer.lay(items)
      drawer.lay(items)
      check drawer.shown(items, 9) > -60.0
      # Grow row between them: it goes up, since row 11 is held still.
      items[10].height = 320.0
      drawer.lay(items)
      drawer.lay(items)
      check drawer.shown(items, 11) == before
      # Let reader scroll by one pixel: first row that shows is held from then on.
      drawer.scroll -= 1.0
      drawer.lay(items)
      let place = drawer.shown(items, 10)
      items[10].height += 100.0
      drawer.lay(items)
      drawer.lay(items)
      check drawer.shown(items, 10) == place


    test "a row that is typed into goes before the first one":
      var
        items = rows(ROWS)
        drawer = items.scrolled(610, typed = 15)
      let before = drawer.shown(items, 15)
      items[13].height += 45.0
      drawer.lay(items, typed = 15)
      drawer.lay(items, typed = 15)
      check drawer.shown(items, 15) == before


    test "nothing is held at the very top, nor where a search or a reveal moves the list":
      var
        items = rows(ROWS)
        drawer = items.scrolled(0)
      items.insert((ROWS, 0, 60.0), 0)
      drawer.lay(items)
      check drawer.scroll == 0.0
      drawer = rows(ROWS).scrolled(610)
      drawer.lay(items, is_free = true)
      check drawer.scroll == 610.0


    test "a list that ends sooner is cut at its end, and never past it":
      var
        items = rows(ROWS)
        drawer = items.scrolled(60.0 * ROWS - VIEW)
      items.setLen(14)
      drawer.lay(items)
      drawer.lay(items)
      check drawer.scroll == 60.0 * 14 - VIEW
      items.setLen(5)
      drawer.lay(items)
      check drawer.scroll == 0.0


    test "a list that ends at part of a pixel holds its rows from its very end":
      for part in 0..9:
        var items = rows(ROWS)
        items[^1].height += 0.1 * float(part)
        var drawer = items.scrolled(items.ending)
        let before = drawer.shown(items, ROWS - 5)
        items.insert((ROWS, 0, 61.0), 3)
        drawer.lay(items)
        drawer.lay(items)
        check drawer.shown(items, ROWS - 5) == before


    test "a scroll that the end of the list cuts keeps its anchor":
      var
        items = rows(ROWS)
        drawer = items.scrolled(610)
      items[10] = (10, 1, 20.0)  # Row 11 is held from here, and row 9 shows over it.
      drawer.lay(items)
      items.setLen(22)
      drawer.lay(items)
      drawer.lay(items)
      check drawer.scroll == items.height - VIEW
      let before = drawer.shown(items, 11)
      items[10].height = 320.0
      drawer.lay(items)
      drawer.lay(items)
      check drawer.shown(items, 11) == before


    test "more rows than are kept hold nothing, and break nothing":
      let items = rows(BLOCKS_MOST + 50)
      var drawer = items.scrolled(60.0 * float(BLOCKS_MOST + 20))
      drawer.lay(items)
      check drawer.scroll == 60.0 * float(BLOCKS_MOST + 20)
