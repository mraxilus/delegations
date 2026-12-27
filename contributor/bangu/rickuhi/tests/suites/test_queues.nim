## Hold queue of search to queue of standard library, over random items.
##   Weights repeat often, since order of equals is what search of speech rests on.

{.experimental: "strictFuncs".}

import std/[heapqueue, random, unittest]

import ../../src/rickuhi/queues


const  #  Bound random queues.
  SEED = 918
  QUEUES_RANDOM = 300  ## Count random queues.
  STEPS = 200  ## Count steps of each, and each step adds items or takes one.
  WEIGHTS = 6  ## Draw weights among as many, so that most items have equals.


type Item = tuple[weight: float, number: int]  ## Define item that tells itself from its equals.


func `<`(a, b: Item): bool = a.weight < b.weight
  ## Order items by weight alone, as queue does.



randomize(SEED)



suite "Internal: Queue":
  test "Items leave in order of heapqueue, those of equal weight too":
    for _ in 1..QUEUES_RANDOM:
      var
        queue: Queue[Item]
        reference = initHeapQueue[Item]()
        count = 0
      for _ in 1..STEPS:
        let drawn = rand(2)
        if drawn == 0 and queue.len > 0:
          check queue.least == reference[0].weight
          let item = queue[queue.pop]
          check item == reference.pop
        else:
          let item: Item = (float(rand(WEIGHTS)), count)
          queue.push(item, item.weight)
          reference.push item
          inc count
        check queue.len == reference.len
      while queue.len > 0:
        let item = queue[queue.pop]
        check item == reference.pop


  test "Item stays at its place until clear, after it left too":
    var queue: Queue[string]
    for (item, weight) in [("late", 2.0), ("soon", 1.0)]: queue.push(item, weight)
    let place = queue.pop
    queue.push("last", 3)
    check queue[place] == "soon"
    check (queue[queue.pop], queue[queue.pop], queue.len) == ("late", "last", 0)


  test "Cleared queue holds nothing, and takes items again":
    var queue: Queue[int]
    queue.push(1, 1)
    queue.clear
    check queue.len == 0
    queue.push(2, 2)
    check (queue.least, queue[queue.pop]) == (2.0, 2)
