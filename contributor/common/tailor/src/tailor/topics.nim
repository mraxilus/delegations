## Keep few topics that sort every action, out of all that their tags allow.
##   Tag is one word that says what action is about, and topic is path of tags, from widest one on.
##   Tags allow each order of each subset of them as path, so thousands stand for ten actions.
##     So worth of tree lies in what it leaves out, and each rule here removes.
##   Developer holds tree; module proposes one, and says what each topic is good for.
##
##   |-------------------------------------------|----------------------------------------|
##   | Topic is left out where                   | Since                                  |
##   |-------------------------------------------|----------------------------------------|
##   | it holds one action                       | it sorts nothing                       |
##   | it holds each action around it, or all    | it tells none of them apart            |
##   | another topic already holds its actions   | person reads two names for one thing   |
##   | it would add one action to its neighbours | rest of it stands elsewhere already    |
##   | it is widest one, and adds none to others | same, and smallest such one goes first |
##   |-------------------------------------------|----------------------------------------|
##
##   Action stands once under each widest topic: at its narrowest one there, or at widest itself.
##   Place depends on tags of that action and on tree alone, so new action moves no old one.
##     Cost: tree never changes by itself, so developer has to look at proposal now and then.
##   Topic is two tags deep at most, which suits tens of actions, and not hundreds (unmeasured).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, sequtils]


type  #  Define topics, and words that lead to their tags.
  Topic* = seq[string]  ## Define topic by its tags, from widest one on.

  Known* = object  ## Define one row of table of words: names of one tag.
    names*: seq[string]  ## Hold words that lead to tag; first one is shown to person.
    tag*: string
    broader*: seq[string]  ## Hold each wider tag that it belongs to; empty for widest.
    is_widest*: bool  ## Tell whether tag can open topic.

  Reason* {.pure.} = enum  ## Define why topic is worth its place, or is not.
    Sorts  ## Mark topic that holds two actions or more which no other topic holds.
    Alone  ## Mark topic of one action.
    Empty  ## Mark topic of no action.
    Whole  ## Mark topic that holds each action around it, or of program.
    Same  ## Mark topic whose actions are those of another topic.
    Held  ## Mark topic whose actions stand in other topics, save one at most.

  Judged* = object  ## Define worth of one topic beside others around it.
    reason*: Reason
    other*: string  ## Name topic that holds same actions.
    actions*: seq[int]  ## Hold index of each action whose tags hold topic.


const ACTIONS_TOPIC = 2  ## Hold fewest actions that make topic worth reading.


func isUnder*(place, topic: Topic): bool =
  ## Tell whether place is topic, or stands inside it.
  place.len >= topic.len and place[0 ..< topic.len] == topic


func holding*(topic: Topic, tags: openArray[seq[string]]): seq[int] =
  ## List actions whose tags hold each tag of topic.
  for i, each in tags:
    if topic.allIt(it in each): result.add i


func countPaths*(tags: openArray[seq[string]]): int =
  ## Count each path that tags allow: each order of each subset of tags of each action.
  for each in tags:
    var count = 1
    for used in 0 ..< each.len:
      count *= each.len - used
      result += count


func places*(tags: seq[string], tree: openArray[Topic]): seq[Topic] =
  ## Give place of action under each widest topic of its tags: narrowest topic, first in tree.
  for widest in tree:
    if widest.len != 1 or widest[0] notin tags: continue
    var best = widest
    for topic in tree:
      if topic.isUnder(widest) and topic.len > best.len and topic.allIt(it in tags): best = topic
    result.add best


func judge*(topic: Topic, tree: openArray[Topic], tags: openArray[seq[string]]): Judged =
  ## Say what topic is good for, beside other topics of tree.
  result.actions = topic.holding(tags)
  let
    count = result.actions.len
    whole = if topic.len == 1: tags.len else: topic[0..0].holding(tags).len
  if count < ACTIONS_TOPIC or count == whole:
    result.reason =
      if count == 0: Reason.Empty
      elif count < ACTIONS_TOPIC: Reason.Alone
      else: Reason.Whole
    return

  # Gather what other topics of same parent hold.
  var others: seq[int]
  for other in tree:
    if other == topic or other.len != topic.len or other[0..^2] != topic[0..^2]: continue
    let held = other.holding(tags)
    if held == result.actions:
      result.reason = Reason.Same
      result.other = other[^1]
      return
    others.add held
  let least = if topic.len > 1: ACTIONS_TOPIC else: 1
  if result.actions.countIt(it notin others) < least: result.reason = Reason.Held


func widest(tags: openArray[seq[string]], words: openArray[Known]): seq[Topic] =
  ## Propose widest topics, largest one first; each holds action that no other one holds.
  let every = tags.toSeq.concat.deduplicate
  var counted: seq[(int, Topic)]
  for known in words:
    if not known.is_widest or known.tag notin every: continue
    let count = @[known.tag].holding(tags).len
    if count in ACTIONS_TOPIC ..< tags.len: counted.add (-count, @[known.tag])
  result = counted.sortedByIt(it[0]).mapIt(it[1])

  # Leave out smallest one whose actions all stand in others, until each one holds its own.
  for i in countdown(result.high, 0):
    var others: seq[int]
    for j, other in result:
      if j != i: others.add other.holding(tags)
    if result[i].holding(tags).allIt(it in others): result.delete i


func propose*(tags: openArray[seq[string]], words: openArray[Known]): seq[Topic] =
  ## Propose tree: each widest topic, and under it few topics that sort its actions.
  ##   Topic that brings most actions comes first; tag that belongs there goes before others.
  let
    every = tags.toSeq.concat.deduplicate
    ordered = (words.mapIt(it.tag).filterIt(it in every) & every).deduplicate
  for widest in tags.widest(words):
    result.add widest
    let whole = widest.holding(tags).len
    var held: seq[int]
    for is_own in [true, false]:
      while true:

        # Take tag that brings most actions which no topic here holds yet.
        var
          best: Topic
          most = ACTIONS_TOPIC - 1
        for tag in ordered:
          if words.anyIt(it.is_widest and it.tag == tag): continue
          if is_own != words.anyIt(it.tag == tag and widest[0] in it.broader): continue
          let
            actions = (widest & tag).holding(tags)
            count = actions.countIt(it notin held)
          if actions.len < whole and count > most: (best, most) = (widest & tag, count)
        if best.len == 0: break
        result.add best
        held.add best.holding(tags)


func candidates*(tree: openArray[Topic], tags: openArray[seq[string]]): seq[Topic] =
  ## List topics of two actions or more that tree leaves out: widest ones, and those under them.
  let every = tags.toSeq.concat.deduplicate
  for tag in every:
    if @[tag] notin tree and @[tag].holding(tags).len >= ACTIONS_TOPIC: result.add @[tag]
  for widest in tree:
    if widest.len != 1: continue
    for tag in every:
      let topic = widest & tag
      if tag != widest[0] and topic notin tree and topic.holding(tags).len >= ACTIONS_TOPIC:
        result.add topic
