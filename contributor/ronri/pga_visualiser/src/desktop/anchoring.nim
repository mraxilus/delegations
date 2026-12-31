## Hold what reader sees in its place while something above it grows, shrinks, comes or goes.
##
## Browser gives page this under name of scroll anchoring, and Dear ImGui keeps scroll alone.
##   Rule is that of `third_party/blink/renderer/core/layout/scroll_anchor.cc` of Chromium 161:
##
##   | Part   | What browser does                                                             |
##   |--------|-------------------------------------------------------------------------------|
##   | Anchor | First block that shows; one whose field is typed into goes before it          |
##   | Hold   | Anchor stays same one until reader scrolls, though blocks above it show again |
##   | Loss   | Block built anew is another one, and next that shows takes its place          |
##   | Top    | Nothing is held while part stands at its very top                             |
##   | Way    | Scroll moves by whole pixels, and never past either end                       |
##
##   Browser looks into block that edge cuts, down to one word. Blocks here are rows, form of open
##     row and body of section, since nothing in one of them moves against rest of it.
## Drawer is laid out from top each frame, so anchor is met once what stands above it is known.
##   What follows it moves in that frame, and what stands above it in next one.
##   Heading over list is pinned, so frame between shows no gap that reader could see.
## Hot path, once for each block that shows: compares against blocks of last frame, from where last
##     one was met, and allocates nothing.
##
## Pure, so tests hold it with no window; `panel.nim` tells it of each block.

{.experimental: "strictFuncs".}

import std/[math, options]



#[ Types and Constants ]#

const BLOCKS_MOST* = 256
  ## Bound blocks of one frame: row takes 60 pixels, and rows of three views in height are told.
  ##   View 5,000 tall fills it; past that, rows under it are held once reader comes near.

type
  Piece* {.pure.} = enum  ## Define what block is, in order that no list of them follows.
    Body,  ## Hold all of section under its heading.
    Head,  ## Hold name and value of row that is open.
    Form,  ## Hold its fields.
    Row,  ## Hold row that is shut.

  Block* = object  ## Define one part of drawer that browser would hold in its place.
    piece*: Piece
    rank*: int  ## Say which section or object it is of.
    stamp*: int  ## Say what it shows, since row that shows something else is built anew.
    top*, height*: float  ## Place it in pixels, from top of all that scrolls.
    is_typed*: bool  ## Tell whether field in it holds keyboard.

  Blocks = object  ## Define blocks of one frame, in order of page.
    items: array[BLOCKS_MOST, Block]
    count: int

  Anchoring* = object  ## Define what is held, and what stood where in last frame.
    blocks: array[bool, Blocks]  ## Hold blocks of last frame and of this one, in turns.
    is_odd: bool  ## Name which of both this frame fills.
    held: Option[int]  ## Name anchor by its place among blocks of last frame.
    held_next: Option[int]  ## Name it by its place among those of this one.
    moved_before: Option[float]  ## Hold how far first block went that shows before anchor.
    index_before: int  ## Name that block by its place in this frame.
    cursor: int  ## Look for next block from here, since both frames share one order.
    scroll, height_view: float
    height_last: float  ## Hold height of all that scrolls, as last frame laid it out.
    scroll_due: float  ## Expect part here in next frame, where reader does not scroll.
    is_settled: bool  ## Tell whether anchor was met in this frame, or none is wanted.
    shift*: float  ## Move scroll by so much after this frame.



#[ Blocks ]#

template last(anchoring: Anchoring): Blocks = anchoring.blocks[not anchoring.is_odd]
  ## Name blocks of last frame.
template next(anchoring: Anchoring): Blocks = anchoring.blocks[anchoring.is_odd]
  ## Name blocks of this frame.


func isSame(a, b: Block): bool = a.piece == b.piece and a.rank == b.rank and a.stamp == b.stamp
  ## Tell whether two frames mean same block.


func isShown(anchoring: Anchoring, one: Block): bool =
  ## Tell whether block of last frame shows, at scroll of this one.
  one.height > 0 and one.top + one.height > anchoring.scroll and
    one.top < anchoring.scroll + anchoring.height_view


func choose(anchoring: Anchoring): Option[int] =
  ## Choose anchor from blocks as they stood: one that is typed into, or first that shows.
  for index in 0..<anchoring.last.count:
    let one = anchoring.last.items[index]
    if not anchoring.isShown(one): continue
    if one.is_typed: return some(index)
    if result.isNone: result = some(index)



#[ Frame ]#

func begin*(anchoring: var Anchoring; scroll, height_view: float; is_free: bool) =
  ## Begin frame at scroll that part has now; reader who scrolled, or `is_free`, drops anchor.
  ##   Part whose rows went stands nearer its top without reader, and keeps its anchor.
  let
    end_last = max(0.0, anchoring.height_last - height_view)
    is_cut = scroll < anchoring.scroll_due and abs(scroll - end_last) < 1.5
    is_scrolled = abs(scroll - anchoring.scroll_due) >= 0.5 and not is_cut
  anchoring.is_odd = not anchoring.is_odd  # Blocks change places, and none is copied.
  anchoring.held = anchoring.held_next
  anchoring.next.count = 0
  (anchoring.scroll, anchoring.height_view) = (scroll, height_view)
  (anchoring.cursor, anchoring.shift) = (0, 0.0)
  anchoring.moved_before = none(float)
  anchoring.held_next = none(int)
  anchoring.is_settled = is_free or scroll <= 0
  if anchoring.is_settled: return
  if is_scrolled or anchoring.held.isNone: anchoring.held = anchoring.choose
  if anchoring.held.isNone: anchoring.is_settled = true


func moved(anchoring: Anchoring; before, now: Block): float =
  ## Find how far scroll has to go so that block stays where it stood, within both ends of part.
  ##   Lower end is whole pixel, as Dear ImGui rounds it.
  let
    grown = now.top - before.top
    end_now = max(0.0, round(anchoring.height_last + grown - anchoring.height_view))
  clamp(round(now.top) - round(before.top), -anchoring.scroll,
    max(0.0, end_now - anchoring.scroll))


func hold*(anchoring: var Anchoring, one: Block): float =
  ## Take block that is about to be laid out, and say how far up it and all after it have to move.
  ##   Place of block is where it would stand if nothing had moved it.
  if anchoring.next.count == BLOCKS_MOST: return
  let index_next = anchoring.next.count
  anchoring.next.items[index_next] = one
  inc anchoring.next.count
  if anchoring.is_settled: return

  # Find it among those of last frame.
  var index = anchoring.cursor
  while index < anchoring.last.count and not anchoring.last.items[index].isSame(one): inc index
  if index == anchoring.last.count: return
  anchoring.cursor = index + 1
  let before = anchoring.last.items[index]

  # Take block after anchor only where anchor went and none before it shows.
  let index_held = anchoring.held.get
  if index < index_held:
    if anchoring.moved_before.isNone and anchoring.isShown(before):
      anchoring.moved_before = some(anchoring.moved(before, one))
      anchoring.index_before = index_next
    return
  anchoring.is_settled = true
  if index > index_held and anchoring.moved_before.isSome:
    anchoring.held_next = some(anchoring.index_before)
    anchoring.shift = anchoring.moved_before.get
  elif index == index_held or anchoring.isShown(before):
    anchoring.held_next = some(index_next)
    anchoring.shift = anchoring.moved(before, one)
  anchoring.shift


func note*(anchoring: var Anchoring; height: float; is_typed = false) =
  ## Say how tall block came out that `hold` took last, and whether field in it is typed into.
  if anchoring.next.count == 0: return
  anchoring.next.items[anchoring.next.count-1].height = height
  anchoring.next.items[anchoring.next.count-1].is_typed = is_typed


func forget*(anchoring: var Anchoring) =
  ## Take back block that `hold` took last, since press on it shut it as it was laid out.
  ##   Whatever follows has moved up already, so next block that shows is held where it stood.
  if anchoring.next.count == 0: return
  dec anchoring.next.count
  if anchoring.held_next == some(anchoring.next.count):
    anchoring.held_next = none(int)
    anchoring.is_settled = false
  if anchoring.moved_before.isSome and anchoring.index_before == anchoring.next.count:
    anchoring.moved_before = none(float)


func release*(anchoring: var Anchoring) =
  ## Hold nothing in this frame, as where list is searched anew.
  anchoring.is_settled = true
  anchoring.held_next = none(int)
  anchoring.moved_before = none(float)


func finish*(anchoring: var Anchoring, height: float) =
  ## End frame with height of all that scrolls.
  ##   Anchor that went with nothing after it leaves hold to first block that shows before it.
  if not anchoring.is_settled and anchoring.moved_before.isSome:
    anchoring.held_next = some(anchoring.index_before)
    anchoring.shift = anchoring.moved_before.get
  anchoring.height_last = height
  anchoring.scroll_due = anchoring.scroll + anchoring.shift
