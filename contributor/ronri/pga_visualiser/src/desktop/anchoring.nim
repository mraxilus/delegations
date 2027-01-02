## Hold what reader sees in its place while something above it grows, shrinks, comes or goes.
##
## Browser gives page this under name of scroll anchoring, and Dear ImGui keeps scroll alone.
##   Rule is that of `third_party/blink/renderer/core/layout/scroll_anchor.cc` of Chromium 161,
##     and `NotifyFocusedElementChanged` of `document.cc` there gives row `Focus`:
##
##   | Part   | What browser does                                                             |
##   |--------|-------------------------------------------------------------------------------|
##   | Anchor | First block that shows whole, or first cut one in which no block shows        |
##   | Within | Block that view cuts hands over to first block in it that shows               |
##   | Typed  | Block whose field is typed into goes before every other one                   |
##   | Hold   | Anchor stays same one until reader scrolls, though blocks above it show again |
##   | Focus  | Control inside part that gains or loses keyboard has anchor chosen again      |
##   | Loss   | Block built anew is another one, and next that shows takes its place          |
##   | Top    | Nothing is held while part stands at its very top                             |
##   | Way    | Scroll moves by whole pixels, and never past either end                       |
##   | Edge   | Row that shows whole is held by its edge, and cut one by what is inside it    |
##   | Place  | Place in view is kept once, as anchor is chosen; end of part can keep it off  |
##
##   Browser looks down to one word. Blocks here end at row, parts of open row, and body of section,
##     since nothing in one of them moves against rest of it.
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

const
  BLOCKS_MOST* = 256
    ## Bound blocks of one frame: row takes 60 pixels, and rows of three views in height are told.
    ##   View 5,000 tall fills it; past that, rows under it are held once reader comes near.
  DEPTHS = 5  ## Count how deep blocks stand in each other.

type
  Piece* {.pure.} = enum  ## Define what block is; each one stands in one that is less deep.
    Section,  ## Hold heading of section, and its body where that is open.
    Body,  ## Hold all of section under its heading.
    List,  ## Hold rows of objects.
    Open,  ## Hold row that is open.
    Row,  ## Hold row that is shut.
    Head,  ## Hold name and value of row that is open.
    Form,  ## Hold its fields.

  Block* = object  ## Define one part of drawer that browser would hold in its place.
    piece*: Piece
    rank*: int  ## Say which section or object it is of.
    stamp*: int  ## Say what it shows, since row that shows something else is built anew.
    top*, height*: float  ## Place it in pixels, from top of all that scrolls.
    rule*: float  ## Count rule over it into both; it goes where row above goes.
    is_typed*: bool  ## Tell whether field in it holds keyboard.

  Spot = tuple[place: float, is_edge: bool]
    ## Define where in view anchor is to stand, and whether that is its edge, or what rule parts.
  Kept = tuple[index: int, spot: Spot, moved: float]
    ## Define block of this frame, and how far it went from its spot.

  Blocks = object  ## Define blocks of one frame, in order of page.
    items: array[BLOCKS_MOST, Block]
    count: int
    count_over: int  ## Count those told of past them, which are kept nowhere.

  Anchoring* = object  ## Define what is held, and what stood where in last frame.
    blocks: array[bool, Blocks]  ## Hold blocks of last frame and of this one, in turns.
    is_odd: bool  ## Name which of both this frame fills.
    held: Option[int]  ## Name anchor by its place among blocks of last frame.
    held_next: Option[int]  ## Name it by its place among those of this one.
    spot: Spot  ## Hold where it stood as it was chosen.
    before: Option[Kept]  ## Name block that would be anchor, were that one gone.
    cut: array[DEPTHS, Option[Kept]]  ## Name cut block at each depth, whose inside is looked at.
    cursor: int  ## Look for next block from here, since both frames share one order.
    scroll, height_view: float
    height_last: float  ## Hold height of all that scrolls, as last frame laid it out.
    scroll_due: float  ## Expect part here in next frame, where reader does not scroll.
    is_settled: bool  ## Tell whether anchor was met in this frame, or none is wanted.
    shift*: float  ## Move scroll by so much after this frame.



#[ Blocks ]#

const LUT_DEPTH_BY_PIECE: array[Piece, int] = [
  Piece.Section: 0, Piece.Body: 1, Piece.List: 2, Piece.Open: 3, Piece.Row: 3, Piece.Head: 4,
  Piece.Form: 4,
]
static: doAssert max(LUT_DEPTH_BY_PIECE) < DEPTHS, "Each depth must have place among cut blocks."


template last(anchoring: Anchoring): Blocks = anchoring.blocks[not anchoring.is_odd]
  ## Name blocks of last frame.
template next(anchoring: Anchoring): Blocks = anchoring.blocks[anchoring.is_odd]
  ## Name blocks of this frame.


func depth(one: Block): int = LUT_DEPTH_BY_PIECE[one.piece]
  ## Say how many blocks it stands in.


func isSame(a, b: Block): bool = a.piece == b.piece and a.rank == b.rank and a.stamp == b.stamp
  ## Tell whether two frames mean same block.


func isShown(anchoring: Anchoring, one: Block): bool =
  ## Tell whether block of last frame shows, at scroll of this one.
  one.height > 0 and one.top + one.height > anchoring.scroll and
    one.top < anchoring.scroll + anchoring.height_view


func isWhole(anchoring: Anchoring, one: Block): bool =
  ## Tell whether all of block of last frame shows, at scroll of this one.
  one.top >= anchoring.scroll and
    one.top + one.height <= anchoring.scroll + anchoring.height_view


func isLookedInto(anchoring: Anchoring, one: Block): bool =
  ## Tell whether view cuts block that holds others, so first of those that shows is taken.
  one.piece in {Piece.Section, Piece.Body, Piece.List, Piece.Open} and not anchoring.isWhole(one)


func choose(anchoring: Anchoring, is_typing: bool): Option[int] =
  ## Choose anchor from blocks as they stood: one that is typed into, or first by rule above.
  ##   `is_typing` says whether field still takes text, since block tells of frame before.
  var cut = none(int)
  for index in 0..<anchoring.last.count:
    let one = anchoring.last.items[index]
    if is_typing and one.is_typed and anchoring.isShown(one): return some(index)
    if result.isSome: continue
    if cut.isSome and one.depth <= anchoring.last.items[cut.get].depth: result = cut
    elif not anchoring.isShown(one): continue
    elif anchoring.isLookedInto(one): cut = some(index)
    else: result = some(index)
  if result.isNone: result = cut



func place(anchoring: Anchoring, one: Block): Spot =
  ## Find where block of last frame stands in view, at scroll of this one.
  let is_edge = anchoring.isWhole(one)
  (one.top - anchoring.scroll + (if is_edge: 0.0 else: one.rule), is_edge)



#[ Frame ]#

func begin*(
  anchoring: var Anchoring; scroll, height_view: float; is_free: bool;
  is_anew = false; is_typing = false,
) =
  ## Begin frame at scroll that part has now; `is_free` holds nothing in it.
  ##   Reader who scrolled, or `is_anew`, has anchor chosen again; see `choose` for `is_typing`.
  ##   Part whose rows went stands nearer its top without reader, and keeps its anchor.
  ##     Its end came nearer then. Reader who leaves end by one pixel, as glide does, moves no end.
  let
    end_last = max(0.0, anchoring.height_last - height_view)
    is_cut = scroll < anchoring.scroll_due and round(end_last) < anchoring.scroll_due and
      abs(scroll - end_last) < 1.5
    is_scrolled = abs(scroll - anchoring.scroll_due) >= 0.5 and not is_cut
  anchoring.is_odd = not anchoring.is_odd  # Blocks change places, and none is copied.
  anchoring.held = anchoring.held_next
  (anchoring.next.count, anchoring.next.count_over) = (0, 0)
  (anchoring.scroll, anchoring.height_view) = (scroll, height_view)
  (anchoring.cursor, anchoring.shift) = (0, 0.0)
  anchoring.before = none(Kept)
  for cut in anchoring.cut.mitems: cut = none(Kept)
  anchoring.held_next = none(int)
  anchoring.is_settled = is_free or scroll <= 0
  if anchoring.is_settled: return
  if is_scrolled or is_anew or anchoring.held.isNone:
    anchoring.held = anchoring.choose(is_typing)
    if anchoring.held.isSome:
      anchoring.spot = anchoring.place(anchoring.last.items[anchoring.held.get])
  if anchoring.held.isNone: anchoring.is_settled = true


func moved(anchoring: Anchoring; before, now: Block; spot: Spot): float =
  ## Find how far scroll has to go so that block stands on its spot, within both ends of part.
  ##   Both places are rounded apart, as browser draws them.
  ##   Lower end is whole pixel, as Dear ImGui rounds it.
  let
    top = now.top - anchoring.scroll + (if spot.is_edge: 0.0 else: now.rule)
    gone = round(top) - round(spot.place)
    grown = now.top + now.rule - before.top - before.rule
    end_now = max(0.0, round(anchoring.height_last + grown - anchoring.height_view))
  clamp(gone, -anchoring.scroll, max(0.0, end_now - anchoring.scroll))


func cutDeepest(anchoring: Anchoring): int =
  ## Find depth of cut block that is looked into, or -1 where none is.
  for depth in countdown(DEPTHS - 1, 0):
    if anchoring.cut[depth].isSome: return depth
  -1


func settle(anchoring: var Anchoring, kept: Kept): float =
  ## Hold that block from here on, and say how much further all after it has to move.
  result = kept.moved - anchoring.shift  # Block that was taken back can have moved it already.
  anchoring.is_settled = true
  anchoring.spot = kept.spot
  anchoring.held_next = some(kept.index)
  anchoring.shift = kept.moved


func hold*(anchoring: var Anchoring, one: Block): float =
  ## Take block that is about to be laid out, and say how far up it and all after it have to move.
  ##   Place of block is where it would stand if nothing had moved it.
  if anchoring.next.count == BLOCKS_MOST:
    inc anchoring.next.count_over
    return
  let index_next = anchoring.next.count
  anchoring.next.items[index_next] = one
  inc anchoring.next.count
  if anchoring.is_settled: return

  # Find it among those of last frame.
  var index = anchoring.cursor
  while index < anchoring.last.count and not anchoring.last.items[index].isSame(one): inc index
  if index == anchoring.last.count: return
  anchoring.cursor = index + 1
  let
    before = anchoring.last.items[index]
    spot = if index == anchoring.held.get: anchoring.spot else: anchoring.place(before)
    kept: Kept = (index_next, spot, anchoring.moved(before, one, spot))
  if index == anchoring.held.get: return anchoring.settle(kept)

  # Choose again by same rule among blocks that still stand, in case anchor is gone.
  if anchoring.before.isNone:
    let deepest = anchoring.cutDeepest
    if before.depth <= deepest: anchoring.before = anchoring.cut[deepest]
    elif anchoring.isShown(before):
      if anchoring.isLookedInto(before): anchoring.cut[before.depth] = some(kept)
      else: anchoring.before = some(kept)
  if index > anchoring.held.get and anchoring.before.isSome:
    return anchoring.settle(anchoring.before.get)


func note*(anchoring: var Anchoring; piece: Piece; rank: int; height: float; is_typed = false) =
  ## Say how tall block came out that `hold` took, and whether field in it is typed into.
  for index in countdown(anchoring.next.count - 1, 0):
    template one: untyped = anchoring.next.items[index]
    if one.piece != piece or one.rank != rank: continue
    (one.height, one.is_typed) = (height, is_typed)
    return


func forget*(anchoring: var Anchoring) =
  ## Take back block that `hold` took last, since press on it shut it as it was laid out.
  ##   Whatever follows has moved up already, so next block that shows is held where it stood.
  if anchoring.next.count_over > 0:
    dec anchoring.next.count_over
    return
  if anchoring.next.count == 0: return
  dec anchoring.next.count
  let index = anchoring.next.count
  if anchoring.held_next == some(index):
    anchoring.held_next = none(int)
    anchoring.is_settled = false
  if anchoring.before.isSome and anchoring.before.get.index == index: anchoring.before = none(Kept)
  for cut in anchoring.cut.mitems:
    if cut.isSome and cut.get.index == index: cut = none(Kept)


func release*(anchoring: var Anchoring) =
  ## Hold nothing in this frame, as where list is searched anew.
  anchoring.is_settled = true
  anchoring.held_next = none(int)


func finish*(anchoring: var Anchoring, height: float) =
  ## End frame with height of all that scrolls.
  ##   Anchor that went with nothing after it leaves hold to block that rule gives before it.
  if not anchoring.is_settled:
    let deepest = anchoring.cutDeepest
    if anchoring.before.isNone and deepest >= 0: anchoring.before = anchoring.cut[deepest]
    if anchoring.before.isSome: discard anchoring.settle(anchoring.before.get)
  anchoring.height_last = height
  anchoring.scroll_due = anchoring.scroll + anchoring.shift
