## Hold that each change of tags can be taken back and done again, against states kept whole.
##   Reference is list of states of each thing, one after each act that changed it.
##   CLL covers no undo, so suite is `Internal:`, tests named by behaviour (Article IX.10).
##   `tests/browser/suite_page.nim` holds that keys and menu of page reach both steps.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, random, sequtils, unittest]

import ../../app/changes
import ../../src/rictadni/[index, tags]


const  #  Fix walks of random acts, and what they act on.
  SEED = 1935  ## Fix walks, so each run takes same ones.
  COUNT_WALKS = 200  ## Count walks of random acts.
  COUNT_ACTS = 40  ## Count acts of one walk.
  NAMES = ["books/alice.txt", "https://a.org/b?c=d", "zo'e"]
    ## Hold things that acts change; few, so acts of one thing meet each other.
  WORDS = ["cukta", "nixli", "ractu", "selci'a", "datnyvreji"]
    ## Hold tags that acts add and remove.


proc act(index: var Index, generator: var Rand): Change =
  ## Tag random thing with some words, or remove some from it, and give change.
  let
    name = generator.sample(NAMES)
    words = WORDS.toSeq.filterIt(generator.rand(2) == 0)
    sure = if generator.rand(1) == 0: some(generator.rand(100)) else: none(int)
  result.before = index.standing(name)
  if generator.rand(2) > 0:
    index.addTagsKept(name, words.mapIt(TagKept(tag: it.readTag.tag, confidence: sure)))
  else: index.removeTags(name, words.mapIt(it.readTag.tag))
  result.after = index.standing(name)


proc tagged(index: var Index; changes: var Changes; name, word: string) =
  ## Tag thing with word, and record change.
  let before = index.standing(name)
  index.addTags(name, [word.readTag.tag])
  changes.record(Change(before: before, after: index.standing(name)))



suite "Internal: Changes":
  test "steps give each thing as it stood, back and forth, and leave every other thing alone":
    var
      generator = initRand(SEED)
      count_changed = 0
    for _ in 0..<COUNT_WALKS:
      var
        (index, changes) = (Index(), Changes())
        stood = NAMES.mapIt(@[Resource(name: it)])
      for _ in 0..<COUNT_ACTS:
        let change = index.act(generator)
        changes.record(change)
        let at = NAMES.find(change.after.name)
        if change.after != stood[at][^1]:
          stood[at].add change.after
          inc count_changed

      # Walk things in random order, each one whole way back and then forth.
      var order = NAMES.toSeq
      generator.shuffle(order)
      for name in order:
        let
          states = stood[NAMES.find(name)]
          others = NAMES.filterIt(it != name).mapIt(index.standing(it))
        for (direction, expected) in {
          Direction.Back: states[0..^2].toSeq, Direction.Again: states[1..^1].toSeq
        }:
          for k in 0..<expected.len:
            let at = if direction == Direction.Back: expected.high - k else: k
            check changes.isPossible(name, direction)
            check changes.turn(index, name, direction)
            check index.standing(name) == expected[at]
          let whole = index
          check not changes.isPossible(name, direction)
          check not changes.turn(index, name, direction)
          check index == whole
        check NAMES.filterIt(it != name).mapIt(index.standing(it)) == others
    check count_changed > COUNT_WALKS * COUNT_ACTS div 2


  test "step keeps order, gloss and confidence of tags":
    var (index, changes) = (Index(), Changes())
    let
      name = NAMES[0]
      kept = @[
        TagKept(tag: "ractu".readTag.tag, gloss: "rabbit", confidence: some(80)),
        TagKept(tag: "cukta".readTag.tag, confidence: none(int)),
      ]
    index.addTagsKept(name, kept)
    let before = index.standing(name)
    index.removeTags(name, ["ractu".readTag.tag])
    changes.record(Change(before: before, after: index.standing(name)))
    check changes.turn(index, name, Direction.Back)
    check index.standing(name).kept == kept


  test "new change drops those of its thing taken back, and of no other thing":
    var (index, changes) = (Index(), Changes())
    for name in NAMES: index.tagged(changes, name, "cukta")
    for name in NAMES: check changes.turn(index, name, Direction.Back)
    index.tagged(changes, NAMES[1], "ractu")
    check NAMES.mapIt(changes.isPossible(it, Direction.Again)) == @[true, false, true]

    # Tag thing with tag it keeps, which changes nothing and so drops nothing.
    check changes.turn(index, NAMES[1], Direction.Back)
    let still = index.standing(NAMES[1])
    changes.record(Change(before: still, after: still))
    check changes.isPossible(NAMES[1], Direction.Again)


  test "as many changes wait as bound says, and oldest goes first":
    var (index, changes) = (Index(), Changes())
    for k in 0 .. CHANGES_MAX + 1: index.tagged(changes, "thing/" & $k, "cukta")
    for k in 0 .. CHANGES_MAX + 1:
      checkpoint $k
      check changes.turn(index, "thing/" & $k, Direction.Back) == (k >= 2)
    check index.resources.mapIt(it.name) == @["thing/0", "thing/1"]


  test "changes of thing that other tab changed go, and those of each other thing stay":
    for count_back in 0..1:
      var (index, changes) = (Index(), Changes())
      for name in NAMES:
        for word in WORDS[0..1]: index.tagged(changes, name, word)
        for _ in 0..<count_back: check changes.turn(index, name, Direction.Back)
      index.addTags(NAMES[1], ["ractu".readTag.tag])
      changes.forget(index)
      for direction in Direction:
        let has_step = direction == Direction.Back or count_back > 0
        check NAMES.mapIt(changes.isPossible(it, direction)) == @[has_step, false, has_step]


  test "index that other tab left as it was drops no change":
    var
      (index, changes) = (Index(), Changes())
      generator = initRand(SEED)
    for _ in 0..<COUNT_ACTS:
      changes.record(index.act(generator))
      if generator.rand(2) == 0:
        discard changes.turn(index, generator.sample(NAMES), Direction.Back)
      let whole = changes
      changes.forget(index)
      check changes == whole
