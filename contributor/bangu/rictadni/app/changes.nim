## Hold each change of tags that person made, so each one can be taken back and done again.
##   Each thing has changes of its own, as each file of editor has, so step goes by thing in front.
##     So person sees what step changes, and text written for that thing stays.
##     Rejected: one order over all things, where step can change thing that stands nowhere on page.
##   Change holds one thing before and after, so step back costs less than act itself.
##     Rejected: copy of index for each step, as `tailor` keeps state of few values.
##       Two hundred copies of 10,000 things would hold two million things.
##   Change that other tab made to thing drops those held of it, and of no other thing.
##   New change drops those of its thing taken back, as person expects of any editor.
##   Cost: nothing keeps them, so each goes once page closes.
##   Module touches no element of page, so suite holds it with no browser.
##
##   |--------------|-------------------------------------------------------------------------|
##   | Routine      | Effect                                                                  |
##   |--------------|-------------------------------------------------------------------------|
##   | `standing`   | read thing as index holds it, with no tag where index holds none        |
##   | `record`     | hold change as last one of its thing, and drop those taken back         |
##   | `isPossible` | tell whether thing has change that step can go to                       |
##   | `turn`       | take last change of thing back in index, or do last one taken back      |
##   | `forget`     | drop changes of each thing that index no longer holds as step left it   |
##   |--------------|-------------------------------------------------------------------------|

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, sequtils]

import ../src/rictadni/index


type  #  Define one change, and those that person can take back or do again.
  Direction* {.pure.} = enum  ## Define way that step goes through changes.
    Back  ## Mark step that takes last change back.
    Again  ## Mark step that does change taken back once more.

  Change* = object  ## Define one thing before act and after it.
    before*, after*: Resource  ## Hold thing with its tags; none where index held no such thing.

  Changes* = object  ## Define changes that person made since page loaded.
    lut_changes_by_direction: array[Direction, seq[Change]]
      ## Hold changes that each step goes to, of every thing, next one of each thing last.

const CHANGES_MAX* = 200
  ## Bound changes that wait in each direction; oldest goes first.
  ##   Chosen by hand: more acts than person takes back one by one, and little to hold.


func standing*(index: Index, name: string): Resource =
  ## Read thing of name as index holds it, with no tag where index holds no such thing.
  index.resource(name).get(Resource(name: name))


func put(index: var Index, resource: Resource) =
  ## Make index hold thing as it is given, tags in its order, or not at all where it has no tag.
  index.removeTags(resource.name, index.standing(resource.name).tags)
  index.addTagsKept(resource.name, resource.kept)


func position(changes: Changes, name: string, direction: Direction): Option[int] =
  ## Find place of change of thing that step goes to next; `none` where there is none.
  for k in countdown(changes.lut_changes_by_direction[direction].high, 0):
    if changes.lut_changes_by_direction[direction][k].before.name == name: return some(k)


func isPossible*(changes: Changes, name: string, direction: Direction): bool =
  ## Tell whether thing of name has change that step can go to.
  changes.position(name, direction).isSome


func hold(changes: var Changes, direction: Direction, change: Change) =
  ## Hold change as next one of its thing, and drop oldest one past bound.
  changes.lut_changes_by_direction[direction].add change
  if changes.lut_changes_by_direction[direction].len > CHANGES_MAX:
    changes.lut_changes_by_direction[direction].delete 0


func record*(changes: var Changes, change: Change) =
  ## Hold change as last one of its thing, and drop those of that thing taken back.
  ##   Act that changed nothing is no change, so it drops none.
  if change.before == change.after: return
  changes.lut_changes_by_direction[Direction.Again].keepItIf(it.before.name != change.before.name)
  changes.hold(Direction.Back, change)


func turn*(changes: var Changes; index: var Index; name: string; direction: Direction): bool =
  ## Take last change of thing back in index, or do last one taken back again.
  ##   Tell whether there was one; else nothing changes.
  let at = changes.position(name, direction)
  if at.isNone: return false
  let change = changes.lut_changes_by_direction[direction][at.get]
  changes.lut_changes_by_direction[direction].delete at.get
  changes.hold(if direction == Direction.Back: Direction.Again else: Direction.Back, change)
  index.put(if direction == Direction.Back: change.before else: change.after)
  true


func forget*(changes: var Changes, index: Index) =
  ## Drop changes of each thing that index no longer holds as last step left it.
  ##   Other tab changed such thing since, and step would write over what person did there.
  ##   Next change of thing, in either direction, says how last step left it.
  var seen, stale: seq[string]
  for direction in Direction:
    for k in countdown(changes.lut_changes_by_direction[direction].high, 0):
      let
        change = changes.lut_changes_by_direction[direction][k]
        left = if direction == Direction.Back: change.after else: change.before
      if left.name in seen: continue
      seen.add left.name
      if index.standing(left.name) != left: stale.add left.name
  for held in changes.lut_changes_by_direction.mitems: held.keepItIf(it.before.name notin stale)
