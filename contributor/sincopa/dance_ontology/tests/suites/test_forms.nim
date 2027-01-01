## Hold bytes of object to object that they came from, whatever its type holds.

{.experimental: "strictFuncs".}

import std/[options, random, unittest]

import ../../capture/forms


type
  Colour {.pure.} = enum None, Red, Green

  Leaf = object  ## Define object that others hold.
    name: string
    count: int

  Tree = object  ## Define object with field of each form.
    is_alive: bool
    colour: Colour
    small: uint32
    large: uint64
    share: float32
    height: float
    name: string
    packet: seq[byte]
    levels: seq[uint32]
    leaf: Leaf
    leaves: seq[Leaf]

  Older = object  ## Define tree as earlier writer had it.
    is_alive: bool
    colour: Colour
    small: uint32


const
  SEED = 2112
  TREES = 300  ## Draw so many trees.


func drawn(rng: var Rand): Leaf =
  ## Draw leaf, nought at times.
  Leaf(name: ["", "Ä", "two\nlines"][rng.rand(2)], count: rng.rand(0..3) * 70_000)


func drawnTree(rng: var Rand): Tree =
  ## Draw tree whose fields are nought at times, and at ends of their range at others.
  result = Tree(
    is_alive: rng.rand(1.0) < 0.5, colour: Colour(rng.rand(0..2)),
    small: [0'u32, 1, 300, uint32.high][rng.rand(3)],
    large: [0'u64, 127, 128, uint64.high][rng.rand(3)],
    share: [0'f32, -1.5, 3.25e30][rng.rand(2)], height: [0.0, -2.0e-200, 1.7][rng.rand(2)],
    name: ["", "salsa"][rng.rand(1)], leaf: rng.drawn)
  for _ in 0..<rng.rand(0..3):
    result.packet.add byte(rng.rand(255))
    result.levels.add uint32(rng.rand(1000))
    result.leaves.add rng.drawn


suite "Internal: Forms":
  test "object comes back whole from its bytes, and object of nought takes none":
    var rng = initRand(SEED)
    for _ in 0..<TREES:
      let tree = rng.drawnTree
      check tree.toForm.toThing(Tree) == some(tree)
    check Tree().toForm.len == 0 and newSeq[byte]().toThing(Tree) == some(Tree())


  test "reader steps over field that it lacks, and gives nought for one that writer lacked":
    let
      older = Older(is_alive: true, colour: Colour.Green, small: 7)
      tree = Tree(is_alive: true, colour: Colour.Green, small: 7, name: "x", leaves: @[Leaf()])
    check tree.toForm.toThing(Older) == some(older)
    check older.toForm.toThing(Tree) ==
      some(Tree(is_alive: true, colour: Colour.Green, small: 7))


  test "bytes that are cut, or hold value that type lacks, are no object":
    let form = Tree(name: "salsa", leaves: @[Leaf(count: 3)]).toForm
    for cut in [1, 3, form.len - 1]: check form[0..<cut].toThing(Tree).isNone
    check [0x10'u8, 3].toThing(Tree).isNone  # Colour has no third member.
    check [0x08'u8, 2].toThing(Tree).isNone  # Nor has truth.
    check [0x0A'u8, 0].toThing(Tree).isNone  # First field is number, and not text.
