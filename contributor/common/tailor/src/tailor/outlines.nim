## Lay menu out as tree in one column: topic, what it holds, and one branch open at time.
##
##   |--------|-----------------------------------------------------------|
##   | Code   | Meaning                                                   |
##   |--------|-----------------------------------------------------------|
##   | Row    | one row of outline: topic, or action in it                |
##   | opened | topic that person went into; those around it are open too |
##   | Placed | action at one of its places                               |
##   | named  | topic that search names, shown one level open             |
##   |--------|-----------------------------------------------------------|
##
##   Action has several places, one under each widest topic, and one branch is open at time.
##     So no action ever shows twice, and closed outline is as long as list of topics.
##     Cost: opening branch closes another one, so rows below move under eyes and finger.
##   Search narrows this same tree, and builds no list of its own.
##     Each action shows once there too, at place that caller found fits query best.
##   Topics stand before actions of their parent, as folders do in list of files.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, sequtils]

import ./topics


type  #  Define rows, and what stands in them.
  Row*[A] = object  ## Define one row of outline.
    topic*: Topic  ## Hold topic itself, or topic that action stands in.
    action*: Option[A]
    is_open*: bool  ## Tell whether topic shows what it holds.

  Placed*[A] = object  ## Define action at one of its places.
    action*: A
    topic*: Topic


func depth*[A](row: Row[A]): int = row.topic.len - ord(row.action.isNone)
  ## Count topics that row stands inside.


func placed*[A](tags: openArray[tuple[action: A, tags: seq[string]]], tree: seq[Topic]):
    seq[Placed[A]] =
  ## List each action at each of its places; action in no topic stands at root.
  for (action, tags) in tags:
    let places = tags.places(tree)
    for topic in (if places.len > 0: places else: @[newSeq[string]()]):
      result.add Placed[A](action: action, topic: topic)


func addRows[A](
  rows: var seq[Row[A]], tree, opened: seq[Topic], placed: seq[Placed[A]], above: Topic
) =
  ## Add each topic in topic above, what open one holds, and then actions of topic itself.
  for topic in tree:
    if topic.len != above.len + 1 or not topic.isUnder(above): continue
    if not placed.anyIt(it.topic.isUnder(topic)): continue
    let is_open = opened.anyIt(it.isUnder(topic))
    rows.add Row[A](topic: topic, is_open: is_open)
    if is_open: rows.addRows(tree, opened, placed, topic)
  for each in placed:
    if each.topic == above: rows.add Row[A](topic: above, action: some(each.action))


func outline*[A](tree: seq[Topic], placed: seq[Placed[A]], opened: Topic): seq[Row[A]] =
  ## Lay whole tree out with one branch open; empty topic opens none.
  result.addRows(tree, @[opened], placed, @[])


func outlineFound*[A](
  tree: seq[Topic], placed, found: seq[Placed[A]], named: seq[Topic]
): seq[Row[A]] =
  ## Lay out only what search found, open, and each topic that it names, open one level.
  var held = found
  for each in placed:
    let is_new = held.allIt(it.action != each.action) and named.anyIt(each.topic.isUnder(it))
    if is_new: held.add each
  result.addRows(tree, found.mapIt(it.topic) & named, held, @[])


func order*[A](tree: seq[Topic], placed: seq[Placed[A]]): seq[A] =
  ## List each action once, at its first place, as wholly open tree would show them.
  var first: seq[Placed[A]]
  for each in placed:
    if first.allIt(it.action != each.action): first.add each
  var rows: seq[Row[A]]
  rows.addRows(tree, tree, first, @[])
  rows.filterIt(it.action.isSome).mapIt(it.action.get)
