## Give items back in order of weight, least first, and move none of them to do so.
##   Heap orders places of items, as whole numbers, and items stay where they were added.
##     So JavaScript copies no item while heap sifts, where `HeapQueue` copies one for each step.
##     `PROVENANCE.md` gives time of search with each of two.
##   Items of equal weight leave as `HeapQueue` of standard library gives them.
##     Search of speech keeps first of equals, so other order would change its words.
##   Cost: item that left holds its room until `clear`, so queue of long life would grow.
##   Cost: routines repeat `std/heapqueue`, whose heap can hold no weight beside its items.

{.experimental: "strictFuncs".}


type Queue*[T] = object  ## Define items that wait, each with its weight.
  items: seq[T]  # Each item added since last `clear`, those that left among them.
  weights: seq[float]
  heap: seq[int]  # Places of items that wait, as binary heap.


func len*(queue: Queue): int = queue.heap.len
  ## Count items that wait.


func least*(queue: Queue): float = queue.weights[queue.heap[0]]
  ## Get weight of item that leaves next.


template `[]`*[T](queue: Queue[T], place: int): T = queue.items[place]
  ## Read item at place that `pop` gave, until `clear`; `let` would copy it on JavaScript.


func siftUp(queue: var Queue, first: int) =
  ## Move place toward root of heap, past each heavier one.
  let place = queue.heap[first]
  var at = first
  while at > 0:
    let parent = (at - 1) shr 1
    if not (queue.weights[place] < queue.weights[queue.heap[parent]]): break
    queue.heap[at] = queue.heap[parent]
    at = parent
  queue.heap[at] = place


func enter(queue: var Queue, weight: float) =
  ## Let last item of queue wait, with its weight.
  queue.weights.add weight
  queue.heap.add queue.items.high
  queue.siftUp queue.heap.high


template push*[T](queue: var Queue[T], item: T, weight: float) =
  ## Add item.
  ##   Template, since constructor passed to routine is copied there on JavaScript.
  ##   Cost: it names `queue` twice, so give it variable, and no call with effect.
  queue.items.add item
  queue.enter weight


func pop*(queue: var Queue): int =
  ## Take lightest item out of heap, and give its place.
  result = queue.heap[0]
  let place = queue.heap.pop
  if queue.heap.len == 0: return

  # Fill root from below, then sift last place up from leaf, since it nearly always belongs there.
  var
    at = 0
    child = 1
  while child < queue.heap.len:
    let right = child + 1
    if right < queue.heap.len and
        not (queue.weights[queue.heap[child]] < queue.weights[queue.heap[right]]): child = right
    queue.heap[at] = queue.heap[child]
    at = child
    child = 2 * at + 1
  queue.heap[at] = place
  queue.siftUp at


func clear*(queue: var Queue) =
  ## Drop each item, and make every place invalid.
  queue.items.setLen 0
  queue.weights.setLen 0
  queue.heap.setLen 0
