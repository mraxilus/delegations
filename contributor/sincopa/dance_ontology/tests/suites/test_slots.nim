## Hold change of program to memory of board: power goes after each write, and amid each one.
##   Marks of starts and of proof are torn too, in law of their own.
##   Memory here is that of record alone, and each slot says which program it holds, or that it is
##       half written.

{.experimental: "strictFuncs".}

import std/[random, unittest]

import ../../capture/slots
from ../../capture/updates import BYTES_PAGE


const
  SEED = 2061
  UPDATES = 2000  ## Change program so often: each page of record fills several times.
  TEARS = 300  ## Tear each kind of mark so often.
  WORDS = LINES * 8


type
  Board = object  #  Define memory of board, as far as start of program reads it.
    words: array[WORDS, uint32]
    programs: array[Slot, int]  ## Hold number of program; nought where none is whole.
    is_looking: array[Slot, bool]  ## Say that first words of slot look as those of program do.


proc initBoard(): Board =
  ## Load board by cable: program 1 in first slot, and nothing else.
  for word in result.words.mitems: word = BLANK
  (result.programs[Slot.First], result.is_looking[Slot.First]) = (1, true)


func record(board: Board): Record = cast[Record](board.words)
  ## Read record as board does.


proc make(board: var Board, write: Write) =
  ## Change memory.
  let first = int(write.place - START_RECORD) div 4
  if write.is_erasing:
    for i in 0 ..< int(BYTES_PAGE) div 4: board.words[first+i] = BLANK
  else: board.words[first] = board.words[first] and write.value


proc tear(board: var Board; write: Write; rng: var Rand) =
  ## Change memory only in part, since power goes meanwhile: some words, and some bits of others.
  let first = int(write.place - START_RECORD) div 4
  if not write.is_erasing:
    board.words[first] = board.words[first] and (write.value or uint32(rng.next))
    return
  for i in 0 ..< int(BYTES_PAGE) div 4:
    case rng.rand(3)
    of 0: discard
    of 1: board.words[first+i] = BLANK
    else: board.words[first+i] = board.words[first+i] or (uint32(rng.next) and uint32(rng.next))


proc start(board: var Board): Slot =
  ## Start board, and say from which slot.
  let (slot, mark) = board.record.pick(board.is_looking)
  if mark > 0: board.make Write(place: mark, value: MARK)
  slot


suite "Internal: Slots":
  test "power that goes at any moment leaves band that starts old program or new one, whole":
    var
      rng = initRand(SEED)
      board = initBoard()
      number = 1
      cuts = 0
    for update in 2..UPDATES:
      let slot = board.start
      check board.programs[slot] == number
      for write in board.record.prove(slot): board.make write
      # Write new program to other slot, whose first words soon look right.
      (board.programs[slot.other], board.is_looking[slot.other]) = (0, true)
      var cut = board
      check cut.programs[cut.start] == number
      board.programs[slot.other] = update
      let
        writes = board.record.choose(slot.other)
        lasting = rng.rand(-writes.len..writes.len)  # Half of all updates go through.
      var last = board
      for i in 0..writes.len:
        for _ in 1..3:
          cut = board
          for write in writes[0..<i]: cut.make write
          if i < writes.len: cut.tear writes[i], rng
          var started = cut
          let program = started.programs[started.start]
          check program in [number, update] and (i < writes.len or program == update)
          inc cuts
        if i == lasting or (lasting < 0 and i == writes.len): last = cut
      # Let band live on with what cut left, and see next update through.
      board = last
      cut = board
      number = cut.programs[cut.start]
    check number > UPDATES - 10 and cuts > 9 * UPDATES


  test "program that never proves itself is started three times, and then old one comes back":
    var board = initBoard()
    (board.programs[Slot.Second], board.is_looking[Slot.Second]) = (2, true)
    for write in board.record.choose(Slot.Second): board.make write
    for _ in 1..3: check board.start == Slot.Second
    for _ in 1..5: check board.start == Slot.First
    check board.record.prove(Slot.First).len == 0
    # Next try gets three starts of its own, and stays once it proved itself.
    for write in board.record.choose(Slot.Second): board.make write
    check board.start == Slot.Second
    for write in board.record.prove(Slot.Second): board.make write
    for _ in 1..9: check board.start == Slot.Second
    check board.record.prove(Slot.Second).len == 0


  test "old program is written over only once new one starts from then on, whatever comes":
    # Band erased old program though memory had refused mark that keeps new one.
    #   Found by review of 2026-12-31: three starts later, half of program would have started.
    var board = initBoard()
    check board.record.isKept(Slot.First) and not board.record.isKept(Slot.Second)
    (board.programs[Slot.Second], board.is_looking[Slot.Second]) = (2, true)
    for write in board.record.choose(Slot.Second): board.make write
    for _ in 1..3:
      check not board.record.isKept(Slot.Second) and not board.record.isKept(Slot.First)
      check board.start == Slot.Second
    var refused = board  # Memory refuses mark, so old program is one that starts from here on.
    check not refused.record.isKept(Slot.Second) and refused.record.isKept(Slot.First)
    for write in board.record.prove(Slot.Second): board.make write
    check board.record.isKept(Slot.Second) and not board.record.isKept(Slot.First)


  test "mark that was torn counts as made, so three starts stay three and proof stays proof":
    var rng = initRand(SEED)
    for _ in 1..TEARS:
      var board = initBoard()
      (board.programs[Slot.Second], board.is_looking[Slot.Second]) = (2, true)
      for write in board.record.choose(Slot.Second): board.make write
      var
        torn = board
        starts = 0
      while torn.record.pick(torn.is_looking).slot == Slot.Second and starts < 9:
        torn.tear Write(place: torn.record.pick(torn.is_looking).mark, value: MARK), rng
        inc starts
      check starts == 3
      check board.start == Slot.Second
      for write in board.record.prove(Slot.Second): board.tear write, rng
      check board.record.prove(Slot.Second).len == 0 and board.record.isKept(Slot.Second)
      for _ in 1..9: check board.start == Slot.Second


  test "line is taken for new choice only where each word of it is blank":
    for word in 0..6:  # Last word of line holds nothing.
      var board = initBoard()
      board.words[word] = MARK
      for write in board.record.choose(Slot.Second):
        check not write.is_erasing and write.place >= START_RECORD + 32


  test "line that was torn counts for nothing, so later choice always counts":
    var board = initBoard()
    (board.programs[Slot.Second], board.is_looking[Slot.Second]) = (2, true)
    for write in board.record.choose(Slot.First): board.make write
    # Erase that was cut short gives bits back to number, and can leave highest one there is.
    board.words[0] = BLANK - 1
    check board.record.newest == -1
    for write in board.record.choose(Slot.Second): board.make write
    check board.start == Slot.Second


  test "slot that holds no program is never started where other one does":
    var board = initBoard()
    for write in board.record.choose(Slot.Second): board.make write
    check board.start == Slot.First
    var blank = initBoard()
    (blank.is_looking[Slot.First], blank.is_looking[Slot.Second]) = (false, true)
    check blank.start == Slot.Second


  test "each word is written once between two times that its page is erased, and only blank ones":
    var
      board = initBoard()
      erased = 0
    for update in 1..UPDATES:
      let slot = board.start
      for write in board.record.prove(slot) & board.record.choose(slot.other):
        let first = int(write.place - START_RECORD) div 4
        if write.is_erasing:
          inc erased
          check first div (WORDS div 2) != board.record.newest div LINES_PAGE  # Never line's own.
        else: check board.words[first] == BLANK
        board.make write
    check erased == (UPDATES - 1) div LINES_PAGE - 1
