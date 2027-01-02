## Keep each patch that was inked, packed with others on few pages, so next frame inks nothing.
##   Internal of glazier: `panes.nim` keeps its patches here, and no user imports it, so its names
##       can change with any version.
##   Key says all that patch shows: same key gives same pixels, so nobody inks it twice.
##   Patch is cut into tiles, and those that show nothing are left out.
##     So thin line across whole window takes room of its own pixels alone.
##   Tiles stand on shelves of page, each as high as first one on it.
##     Letters of one size share few heights, so little room is lost between them.
##     Each shelf fills from its left, so card gets what is new as one box for each shelf.
##   Store that has no room opens one more page, so frame never lacks any.
##     Frame that began with empty store tells how many pages one frame needs. Once more of them are
##         in use, `clean` forgets all, and what still shows is inked again.
##     At least half page of new patches lies between two such frames, so none follows other one.
##     Cost: each of them takes as long as first frame did, and up to one page more is kept than
##         frame needs, with all that next one adds.
##   Copy of each page stays here, since tiles are written to it before card takes them.
##     Cost: 4 MB for each page, and as much on card.

{.experimental: "strictFuncs".}

import std/[hashes, tables]

import ./areas


const  #  Fix how large pages and tiles are.
  SIDE_PAGE* = 2048  ## Set pixels of page each way; each card of OpenGL 3.3 takes as many here.
  SIDE_TILE* = 128
    ## Set pixels of tile each way, so most letters are one.
    ##   Smaller one leaves more of empty ground out, and asks for more boxes to be drawn.
  SHARE_HIGHER = 4  ## Let shelf be higher than its tile by one part of so many at most.

type  #  Define patches that are kept, and where each one stands.
  Kind* {.pure.} = enum  ## Define what patch shows.
    Letter, Halo, Shade, Box, Border, Ring, Under, Over, Shadow, Line, Inside,

  Key* = object  ## Define all that tells patch from others; part that kind has no use for is zero.
    kind*: Kind
    quarter*, level*: uint8
    glyph*: uint16
    face*: uint64  ## Name font face by digest of its file.
    size*: float32  ## Set size of letter in pixels of screen.
    amount*: float32  ## Set thickness, reach of halo, or blur.
    radius*: float32
    width*, height*: int32  ## Set sides of box, or which block of line it is, across and down.
    path*: uint64
      ## Hold digest of points of line, of all that shadow is made by, of turn of letter, or of
      ##     where box stands between two pixels.

  Tile* = object  ## Define part of patch that shows something, and where it stands.
    page*: int
    x*, y*: int  ## Set its first pixel on page; full one has that of corner, which is full too.
    step_x*, step_y*: int  ## Count pixels that it goes on by on page for each one of screen.
    second*: int  ## Set how far right its other coverage stands, or zero.
    patch*: Patch  ## Set pixels of screen that it shows, as patch counted them.

  Shelf = object  ## Define row of page that tiles stand on.
    y, height: int
    used: int  ## Count its columns that are taken, from left.
    sent: int  ## Count those that card has.

  Page = object  ## Define one picture that tiles stand on.
    pixels: seq[uint8]  ## Hold it in rows from top.
    shelves: seq[Shelf]

  Store* = object  ## Define patches that are kept.
    pages: seq[Page]
    count: int  ## Count pages that are in use; others keep their room for later.
    most: int  ## Bound pages that are kept past end of frame; zero until frame told what it needs.
    tiles: seq[Tile]
    kept: Table[Key, Slice[int]]  ## Hold which tiles each patch has.


func hash(key: Key): Hash =
  ## Mix parts of key, for table that finds its patch.
  result = hash((ord(key.kind), key.quarter, key.level, key.glyph, key.face))
  result = result !& hash((key.size, key.amount, key.radius))
  result = !$(result !& hash((key.width, key.height, key.path)))

func count*(store: Store): int = store.count
  ## Count pages that are in use.

func pixels*(store: Store, page: int): lent seq[uint8] = store.pages[page].pixels
  ## Read one page, in rows from top.

func tile*(store: Store, rank: int): Tile = store.tiles[rank]
  ## Read one tile.


func open(store: var Store) =
  ## Take one more page, whose first two pixels are full and stand for each tile that is.
  if store.count == store.pages.len: store.pages.add Page(
    pixels: newSeq[uint8](SIDE_PAGE * SIDE_PAGE)
  )
  store.pages[store.count].pixels[0..1] = [255'u8, 255]
  store.pages[store.count].shelves.setLen(0)
  store.pages[store.count].shelves.add Shelf(height: 1, used: 2)
  inc store.count


func begin*(store: var Store) =
  ## Take first page, unless one is in use.
  if store.count == 0: store.open


func findRoom(page: var Page; width, height: int; at: var tuple[x, y: int]): bool =
  ## Find room on lowest shelf that fits, or on new one under all others; tell whether any is left.
  var (best, foot) = (-1, 0)
  for i, shelf in page.shelves:
    foot = shelf.y + shelf.height
    if shelf.used + width > SIDE_PAGE or shelf.height < height: continue
    if shelf.height > height + height div SHARE_HIGHER + 1: continue
    if best < 0 or shelf.height < page.shelves[best].height: best = i
  if best < 0:
    if foot + height > SIDE_PAGE: return false
    page.shelves.add Shelf(y: foot, height: height)
    best = page.shelves.high
  at = (page.shelves[best].used, page.shelves[best].y)
  page.shelves[best].used += width
  true


func find*(store: Store, key: Key, tiles: var Slice[int]): bool =
  ## Find tiles of patch; tell whether it is kept.
  const none = -1 .. -2
  tiles = store.kept.getOrDefault(key, none)
  tiles != none


func put(
  store: var Store;
  shown: Patch;
  width, height, first, row_width: int;
  pixels: openArray[uint8];
  second = 0
) =
  ## Keep so many pixels as one tile that shows these of screen, unless it shows nothing.
  ##   Tile that is one pixel wide or high, and shows more, is stretched.
  let wide = if second > 0: 2 * width else: width
  var (least, most) = (255'u8, 0'u8)
  for row in 0..<height:
    for column in 0..<wide:
      let share = pixels[first+row*row_width+column]
      if column < width: most = max(most, share)
      least = min(least, share)
  if most == 0: return
  store.begin
  var tile = Tile(page: store.count - 1, patch: shown, second: min(second, 1))
  if least == 255:
    store.tiles.add tile
    return

  # Copy it to last page that is in use, since others have no room left.
  var at: tuple[x, y: int]
  if not store.pages[store.count-1].findRoom(wide, height, at):
    store.open
    discard store.pages[store.count-1].findRoom(wide, height, at)

  template page: untyped = store.pages[store.count-1]
    ## Name page that is in use last.

  # Write pixels into rows of page.
  for row in 0..<height:
    for column in 0..<wide:
      page.pixels[(at.y+row)*SIDE_PAGE+at.x+column] = pixels[first+row*row_width+column]
  (tile.page, tile.x, tile.y, tile.second) = (store.count - 1, at.x, at.y, second)
  (tile.step_x, tile.step_y) = (ord(width == shown.width), ord(height == shown.height))
  store.tiles.add tile

func rank*(store: Store): int = store.tiles.len
  ## Read rank that next tile gets, for `keep`.


func keep*(store: var Store, key: Key, begun: int): Slice[int] {.discardable.} =
  ## Keep each tile since that one under key, and give them; none is patch that shows nothing.
  result = begun..store.tiles.high
  store.kept[key] = result


func add(store: var Store; patch, whole: Patch; pixels: openArray[uint8]) =
  ## Add part of whole patch that these pixels show, cut into tiles.
  doAssert pixels.len == whole.width * whole.height,
    "Patch must hold one number for each of its pixels; got `" & $pixels.len & "`."
  for top in countup(0, patch.height - 1, SIDE_TILE):
    for left in countup(0, patch.width - 1, SIDE_TILE):
      let (width, height) = (min(SIDE_TILE, patch.width - left), min(SIDE_TILE, patch.height - top))
      store.put(
        Patch(left: patch.left + left, top: patch.top + top, width: width, height: height),
        width,
        height,
        first = (patch.top + top - whole.top) * whole.width + patch.left + left - whole.left,
        row_width = whole.width,
        pixels,
      )


func keepPart*(store: var Store; key: Key; patch, whole: Patch; pixels: openArray[uint8]) =
  ## Add part of whole patch that these pixels show, and keep its tiles under key.
  let begun = store.rank
  store.add(patch, whole, pixels)
  store.keep(key, begun)


func keepPatch*(
  store: var Store, key: Key, patch: Patch, pixels: openArray[uint8]
): Slice[int] {.discardable.} =
  ## Add patch, and keep its tiles under key.
  let begun = store.rank
  store.add(patch, patch, pixels)
  store.keep(key, begun)


func addStretched*(
  store: var Store;
  shown: Patch;
  width, height: int;
  pixels: openArray[uint8];
  has_second = false;
) =
  ## Add piece of so many pixels that shows these of screen, each side as it is or from one pixel.
  ##   `has_second` says that two coverages stand beside each other, each so wide.
  let wide = if has_second: 2 * width else: width
  doAssert (width in [1, shown.width]) and (height in [1, shown.height]) and
      pixels.len == wide * height,
    "Piece must be as large as what it shows, or one pixel."
  doAssert max(wide, height) < SIDE_PAGE,
    "Piece must fit page of `" & $SIDE_PAGE & "` pixels each way; got `" & $wide & "` by `" &
    $height & "`."
  store.put(shown, width, height, 0, wide, pixels, second = (if has_second: width else: 0))


iterator fresh*(store: var Store, page: int): Patch =
  ## Walk boxes of page that card lacks, and take note that it has them then.
  for shelf in store.pages[page].shelves.mitems:
    if shelf.sent == shelf.used: continue
    yield Patch(
      left: shelf.sent, top: shelf.y, width: shelf.used - shelf.sent, height: shelf.height
    )
    shelf.sent = shelf.used


func clean*(store: var Store) =
  ## Forget every patch where more pages are in use than frames need; call it between two frames.
  if store.count == 0: return
  if store.most == 0:
    # Learn from frame that began empty, and give what moves half page of room at least.
    let shelf = store.pages[store.count-1].shelves[^1]
    store.most = store.count + ord(shelf.y + shelf.height > SIDE_PAGE div 2)
  if store.count <= store.most: return
  (store.count, store.most) = (0, 0)
  store.tiles.setLen(0)
  store.kept.clear
