## Hold store of inked patches to laws that any patches keep.

{.experimental: "strictFuncs".}

import std/[math, random, sequtils, unittest]

import ../../src/glazier/[areas, stores]
import ./fixtures

const PATCHES = 3_000  ## Count random patches.

func key(i: int): Key = Key(kind: Kind.Letter, path: uint64(i), size: 16)
  ## Give key of its own to each number.


func shown(store: Store, tiles: Slice[int], patch: Patch): seq[uint8] =
  ## Draw tiles over patch that shows nothing, as card does.
  result = newSeq[uint8](patch.width * patch.height)
  for rank in tiles:
    let tile = store.tile(rank)
    for row in 0..<tile.patch.height:
      for column in 0..<tile.patch.width:
        let
          at = (tile.y + tile.step_y * row) * SIDE_PAGE + tile.x + tile.step_x * column
          place = (tile.patch.top - patch.top + row) * patch.width + tile.patch.left - patch.left
        result[place+column] = store.pixels(tile.page)[at]


proc draw(size_most = 30): (Patch, seq[uint8]) =
  ## Draw lots for patch.
  let patch = Patch(
    left: rand(-9..9), top: rand(-9..9), width: rand(1..size_most), height: rand(1..size_most)
  )
  (patch, newSeqWith(patch.width * patch.height, uint8(rand(255))))


randomize(0)



suite "Internal: Stores":
  test "each patch is found by its key, whatever came after it":
    var
      store: Store
      tiles: Slice[int]
      patches: seq[(Patch, seq[uint8])]
      is_same = true
    for i in 0..<PATCHES:
      let (patch, pixels) = draw(if i mod 10 == 0: 300 else: 30)
      is_same = is_same and not store.find(key(i), tiles)
      store.keepPatch(key(i), patch, pixels)
      patches.add (patch, pixels)
    check is_same
    for i, (patch, pixels) in patches:
      is_same = is_same and store.find(key(i), tiles) and store.shown(tiles, patch) == pixels
    check is_same and store.count > 1  # Some stand on second page.


  test "a tile that shows nothing takes no room, and one that is full takes none on a page":
    let patch = Patch(left: -5, top: 7, width: 3 * SIDE_TILE, height: 2 * SIDE_TILE)
    var
      store: Store
      pixels = newSeq[uint8](patch.width * patch.height)
    check store.keepPatch(key(0), patch, pixels).len == 0
    # Fill second tile of upper row, and one pixel of last tile.
    for row in 0..<SIDE_TILE:
      for column in SIDE_TILE ..< 2 * SIDE_TILE: pixels[row*patch.width+column] = 255
    pixels[^1] = 1
    let tiles = store.keepPatch(key(1), patch, pixels)
    check tiles.mapIt(store.tile(it).step_x) == [0, 1]  # First one stands on corner of page.
    check tiles.mapIt((store.tile(it).patch.left, store.tile(it).patch.top)) ==
        [(SIDE_TILE - 5, 7), (2 * SIDE_TILE - 5, SIDE_TILE + 7)]
    check store.shown(tiles, patch) == pixels
    var sent = 0
    for fresh in store.fresh(0): sent += fresh.width * fresh.height
    check sent == 2 + SIDE_TILE * SIDE_TILE
    # Patch that shows nothing is found all same, so nobody inks it again.
    var found: Slice[int]
    check store.find(key(0), found) and found.len == 0 and not store.find(key(2), found)


  test "a piece of one pixel shows a whole side":
    var store: Store
    let
      begun = store.rank
      (wide, high) = (@[3'u8, 9, 255, 0, 7], @[8'u8, 200, 1])
      (across, down) = (Patch(left: 4, width: 90, height: 5), Patch(top: 2, width: 3, height: 70))
    store.addStretched(across, 1, 5, wide)
    store.addStretched(down, 3, 1, high)
    store.addStretched(Patch(width: 3, height: 1), 3, 1, @[1'u8, 2, 3])
    let tiles = store.keep(key(0), begun)
    check tiles.len == 3
    check store.shown(tiles.a..tiles.a, across) == wide.mapIt(newSeqWith(90, it)).concat
    check store.shown(tiles.a + 1 .. tiles.a + 1, down) == newSeqWith(70, high).concat
    check store.shown(tiles.b..tiles.b, Patch(width: 3, height: 1)) == [1'u8, 2, 3]
    for (shown, width, height, count) in [
      (Patch(width: 9, height: 1), 2, 1, 2), (Patch(width: 9, height: 4), 9, 3, 27),
      (Patch(width: 3, height: 1), 3, 1, 2),
    ]:
      expectStop "Piece must be as large as what it shows, or one pixel.":
        store.addStretched(shown, width, height, newSeq[uint8](count))
    expectStop "Piece must fit page of `2048` pixels each way; got `2048` by `1`.":
      store.addStretched(Patch(width: SIDE_PAGE, height: 1), SIDE_PAGE, 1, newSeq[uint8](SIDE_PAGE))


  test "a piece with two coverages is there while the first one shows anything":
    var store: Store
    store.addStretched(Patch(width: 2, height: 1), 2, 1, @[0'u8, 0, 5, 6], has_second = true)
    check store.rank == 0
    store.addStretched(Patch(width: 2, height: 1), 2, 1, @[255'u8, 255, 255, 0], has_second = true)
    let
      tile = store.tile(0)
      at = tile.y * SIDE_PAGE + tile.x
    check tile.second == 2 and tile.step_x == 1
    check store.pixels(0)[at..at+3] == [255'u8, 255, 255, 0]
    store.addStretched(Patch(width: 2, height: 1), 2, 1, newSeqWith(4, 255'u8), has_second = true)
    # Both full, so two pixels in corner of page stand for them.
    check (store.tile(1).x, store.tile(1).step_x, store.tile(1).second) == (0, 0, 1)
    check store.pixels(0)[0..1] == [255'u8, 255]


  test "tiles fill most of a page before one more opens":
    for size_most in [12, 30, 60]:
      var
        store: Store
        filled, i = 0
      while store.count < 2:
        let (patch, pixels) = draw(size_most)
        store.keepPatch(key(i), patch, pixels)
        filled += pixels.len
        inc i
      checkpoint $size_most & ": " & $(filled * 100 div (SIDE_PAGE * SIDE_PAGE)) & "%"
      check filled * 100 div (SIDE_PAGE * SIDE_PAGE) > 65


  test "the card gets each new pixel once, and each page whole":
    var
      store: Store
      card: array[2, seq[uint8]]
      sent = 0
    for i in 0..<PATCHES:
      let (patch, pixels) = draw(50)
      store.keepPatch(key(i), patch, pixels)
      if i mod 100 < 99: continue
      for page in 0..<store.count:
        if card[page].len == 0: card[page] = newSeq[uint8](SIDE_PAGE * SIDE_PAGE)
        for fresh in store.fresh(page):
          sent += fresh.width * fresh.height
          for row in fresh.top ..< fresh.top + fresh.height:
            for column in fresh.left ..< fresh.left + fresh.width:
              card[page][row*SIDE_PAGE+column] = store.pixels(page)[row*SIDE_PAGE+column]
    for page in 0..<store.count:
      let is_same = card[page] == store.pixels(page)
      check is_same
    check sent <= store.count * SIDE_PAGE * SIDE_PAGE
    for page in 0..<store.count:
      for _ in store.fresh(page): fail()


  test "what one frame needs stays, however many pages that takes":
    let crowded = newSeqWith(SIDE_TILE * SIDE_TILE, 9'u8)
    for (count, pages) in {10: 1, 300: 2, 800: 4}:
      var
        store: Store
        tiles: Slice[int]
        inked: seq[int]  # Count patches that each frame had to ink.
      for frame in 1..5:
        store.clean  # Frame that shows nothing can stand between.
        inked.add 0
        for i in 0..<count:
          if store.find(key(i), tiles): continue
          inc inked[^1]
          store.keepPatch(key(i), Patch(width: SIDE_TILE, height: SIDE_TILE), crowded)
        check store.count == pages
        store.clean
      check inked == [count, 0, 0, 0, 0]


  test "a store forgets what no frame shows, and never in each frame":
    # Frame shows patches that stay, and as many new ones each time, as curve that somebody drags.
    let crowded = newSeqWith(SIDE_TILE * SIDE_TILE, 9'u8)
    for (staying, moving) in {20: 10, 250: 4, 260: 30, 500: 100}:
      var
        store: Store
        tiles: Slice[int]
        again, most = 0
      const frames = 200
      for frame in 0..<frames:
        let begun = store.rank
        for i in 0 ..< staying + moving:
          let rank = if i < staying: i else: frame * moving + i
          if store.find(key(rank), tiles): continue
          if i == 0: inc again
          store.keepPatch(key(rank), Patch(width: SIDE_TILE, height: SIDE_TILE), crowded)
        check begun <= store.rank
        most = max(most, store.count)
        store.clean
      let
        pages = (staying + moving) / 240  # Each holds so many of these, under row of its corner.
        room = 100 / moving  # Half page lies between two beginnings at least.
      checkpoint $staying & " and " & $moving & ": " & $again & " times, " & $most & " pages"
      check float(again) <= frames / room + 1
      check float(most) <= ceil(pages) + 2


  test "a store that began anew inks right over what it held, and card gets that":
    var
      store: Store
      tiles: Slice[int]
      i = 1
    let
      patch = Patch(left: 2, top: 3, width: 9, height: 11)
      pixels = newSeqWith(99, uint8(rand(1..254)))
    store.keepPatch(key(0), patch, pixels)
    store.clean
    check store.find(key(0), tiles) and store.count == 1
    while store.count > 0:
      inc i
      let (patch, pixels) = draw(SIDE_TILE)
      store.keepPatch(key(i), patch, pixels)
      store.clean
    check not store.find(key(0), tiles) and not store.find(key(i), tiles)
    tiles = store.keepPatch(key(0), patch, pixels)
    check store.shown(tiles, patch) == pixels and store.count == 1
    var sent: seq[Patch]
    for fresh in store.fresh(0): sent.add fresh
    check sent.len == 2  # Corner of page goes to card again too.


  test "a patch of other size than its pixels is refused":
    var store: Store
    expectStop "Patch must hold one number for each of its pixels; got `3`.":
      store.keepPatch(key(0), Patch(width: 2, height: 2), [1'u8, 2, 3])
