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
      tops: seq[float]  ## Keep where last frame drew each row, from top of view.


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


  func lay(drawer: var Drawer, items: seq[Item], typed = -1, is_free = false, is_anew = false) =
    ## Lay list out for one frame, and scroll as panel does after it.
    ##   Row of rank `typed` holds field that keyboard is in.
    drawer.anchoring.begin(drawer.scroll, VIEW, is_free, is_anew, is_typing = typed >= 0)
    drawer.tops.setLen(0)
    var y = -drawer.scroll
    for item in items:
      let top = y + drawer.scroll + drawer.anchoring.shift
      y -= drawer.anchoring.hold(
        Block(piece: Piece.Row, rank: item.rank, stamp: item.stamp, top: top)
      )
      drawer.anchoring.note(
        Piece.Row, item.rank, item.height, is_typed = item.rank == typed
      )
      drawer.tops.add y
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
        check drawer.tops[if is_gone: 10 else: 11] == before  # Stands there in this frame already.
        drawer.lay(items)
        check drawer.shown(items, 11) == before


    test "a row that goes with nothing known after it leaves hold to the one before it":
      var
        items = rows(ROWS)
        drawer = items.scrolled(610)
      items[10] = (10, 1, 20.0)  # Row 11 is held from here, and row 9 shows over it.
      drawer.lay(items)
      drawer.lay(items)
      let before = drawer.shown(items, 9)
      items.setLen(10)
      items[5].height += 45.0
      items.add (ROWS, 0, 2_000.0)
      drawer.lay(items)
      drawer.lay(items)
      check drawer.shown(items, 9) == before


    test "a row moves by whole pixels, where rows end between two of them":
      var items = rows(ROWS)
      for item in items.mitems: item.height = 60.4
      var drawer = items.scrolled(610)  # Cuts row 10, whose top lies at 604.
      items.delete(3)
      drawer.lay(items)
      check drawer.scroll == 550.0  # It lies at 543.6 now, so at pixel 544.


    test "a row that shows whole is held by its edge, and one that is cut by what its rule parts":
      # Row above goes, and rule of one pixel over next row goes with it.
      for (scroll, gone) in [(160.0, -60.0), (161.0, -61.0)]:
        var anchoring = Anchoring()
        for is_gone in [false, false, true]:
          anchoring.begin(scroll, VIEW, is_free = false)
          discard anchoring.hold(Block(piece: Piece.Section))
          anchoring.note(Piece.Section, 0, 100.0)
          var top = 100.0
          for rank in ord(is_gone)..30:
            let rule = if rank == ord(is_gone): 0.0 else: 1.0
            discard anchoring.hold(
              Block(piece: Piece.Row, rank: rank, top: top + anchoring.shift, rule: rule)
            )
            let height = rule + (if rank == 0: 60.2 else: 60.0)
            anchoring.note(Piece.Row, rank, height)
            top += height
          anchoring.finish(top)
        check anchoring.shift == gone


    test "a section that is shut, or a list that shows whole, is held, and no row in the list":
      # Lay section that is shut, and one whose list holds `count` rows, newest one first.
      func lay(anchoring: var Anchoring; scroll: float; count: int) =
        anchoring.begin(scroll, VIEW, is_free = false)
        var top = 0.0
        template tell(kind: Piece; index: int; tall: float) =
          ## Tell block of its height at once, since nothing moves it here.
          discard anchoring.hold(Block(piece: kind, rank: index, top: top + anchoring.shift))
          anchoring.note(kind, index, tall)
        tell(Piece.Section, 0, 48.0)
        top = 48.0
        let height_list = 60.0 * float(count)
        tell(Piece.Section, 1, 96.0 + height_list)
        top = 86.0
        tell(Piece.Body, 1, 48.0 + height_list)
        top = 134.0
        tell(Piece.List, 0, height_list)
        for rank in countdown(count - 1, 0):
          tell(Piece.Row, rank, 60.0)
          top += 60.0
        tell(Piece.Section, 2, 200.0)
        top += 200.0
        tell(Piece.Section, 3, 2_000.0)
        anchoring.finish(top + 2_000.0)

      # View cuts shut section, then shows list whole, then cuts list: then row in it is held.
      for (scroll, count, gone) in [(40.0, 3, 0.0), (100.0, 3, 0.0), (140.0, 3, 60.0)]:
        var anchoring = Anchoring()
        for count_laid in [count, count, count + 1]: anchoring.lay(scroll, count_laid)
        check anchoring.shift == gone
      # No row is left that shows, so list holds its own place, and not section after it.
      var anchoring = Anchoring()
      for count in [1, 1, 0]: anchoring.lay(140.0, count)
      check anchoring.shift == 0.0


    test "a body that the view cuts is held itself, where it says no part that shows":
      var anchoring = Anchoring()
      for height_body in [300.0, 300.0, 400.0]:
        anchoring.begin(100.0, VIEW, is_free = false)
        for (piece, rank, top, height) in [
          (Piece.Section, 0, 0.0, 48.0 + height_body), (Piece.Body, 0, 48.0, height_body),
          (Piece.Section, 1, 48.0 + height_body, 200.0),
          (Piece.Section, 2, 248.0 + height_body, 2_000.0),
        ]:
          discard anchoring.hold(Block(piece: piece, rank: rank, top: top + anchoring.shift))
          anchoring.note(piece, rank, height)
        anchoring.finish(2_248.0 + height_body)
      check anchoring.shift == 0.0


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
      # Keyboard leaves it, and block of last frame says so one frame late.
      let first = drawer.shown(items, 12)
      items[13].height += 45.0
      drawer.lay(items, is_anew = true)
      drawer.lay(items)
      check drawer.shown(items, 12) == first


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


    test "a list whose first rows go leaves no gap over the one that is held":
      var
        items = rows(ROWS)
        drawer = items.scrolled(620)
      items.delete(0..10)  # Row 11 stood 40 below top of view, and is first one now.
      drawer.lay(items)
      check drawer.tops[0] == 0.0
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
      # Row under first one goes from 60.1 to 120.5, which is pixel more than list grows by.
      var items = rows(ROWS)
      items[0].height = 60.1
      items[^1].height = 59.9
      var drawer = items.scrolled(items.ending)
      items.insert((ROWS, 0, 60.4), 1)
      let ending = items.ending
      drawer.lay(items)
      check drawer.anchoring.shift == ending - (60.0 * ROWS - VIEW)


    test "a row that the end of the list kept off its place goes there once it can":
      var
        items = rows(ROWS)
        drawer = items.scrolled(items.ending)
      let before = drawer.shown(items, ROWS - 5)
      items.delete(items.high)
      for _ in 1..2: drawer.lay(items)
      check drawer.shown(items, ROWS - 5) == before + 60.0
      var refocused = drawer
      items.add (ROWS, 0, 60.0)
      for _ in 1..2: drawer.lay(items)
      check drawer.shown(items, ROWS - 5) == before
      # Control that gained keyboard since has row held where it stands by then.
      refocused.lay(items[0..^2], is_anew = true)
      for _ in 1..2: refocused.lay(items)
      check refocused.shown(items, ROWS - 5) == before + 60.0


    test "a reader who leaves the end by a pixel is followed, and not pushed back":
      for height in [60.0, 60.25, 60.5, 60.75]:  # End falls on whole pixel, or between two.
        var items = rows(ROWS)
        items[0].height = height
        for pixels in 1..3:
          var drawer = items.scrolled(items.ending)
          check drawer.scroll == items.ending
          drawer.scroll -= float(pixels)
          drawer.lay(items)
          check drawer.scroll == items.ending - float(pixels)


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


    test "a block that is taken back past the bound takes back none that is kept":
      var anchoring = Anchoring()
      for count_gone in [0, 0, 1]:
        anchoring.begin(60.0 * float(BLOCKS_MOST - 1), VIEW, is_free = false)
        var top = 0.0
        for rank in count_gone..BLOCKS_MOST:
          discard anchoring.hold(Block(piece: Piece.Row, rank: rank, top: top + anchoring.shift))
          anchoring.note(Piece.Row, rank, 60.0)
          top += 60.0
        anchoring.forget()
        anchoring.finish(top + 2_000.0)
      check anchoring.shift == -60.0
