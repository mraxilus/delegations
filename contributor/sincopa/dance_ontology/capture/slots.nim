## Say which of two programs band starts, and how it changes to other one in single write.
##
##   |-----------|---------------------------------------------------------------------|
##   | Code      | Meaning                                                             |
##   |-----------|---------------------------------------------------------------------|
##   | Slot      | one of two places of memory that hold program each                  |
##   | Choice    | one line of record: which slot starts, and whether it proved itself |
##   | Record    | all lines, in two pages of memory                                   |
##   | newest    | line that counts                                                    |
##   | pick      | slot that starts now, and where starter leaves mark before          |
##   | Write     | one change of memory: word that is written, or page that is erased  |
##   | choose    | changes by which other slot starts from next time on                |
##   | prove     | change by which program stays that runs                             |
##   | isKept    | whether program that runs starts each time from now on              |
##   |-----------|---------------------------------------------------------------------|
##
##   Layout of memory, which holds 1 MB:
##
##   |---------|---------|-----------------------------------------------------------|
##   | From    | Bytes   | What                                                      |
##   |---------|---------|-----------------------------------------------------------|
##   | 0x00000 | 65,536  | bootloader of Arduino, which starts whatever stands next  |
##   | 0x10000 | 4,096   | starter (`boards/starter`), which only cable ever changes |
##   | 0x11000 | 8,192   | record                                                    |
##   | 0x13000 | 483,328 | first slot                                                |
##   | 0x89000 | 483,328 | second slot                                               |
##   | 0xFF000 | 4,096   | nothing                                                   |
##   |---------|---------|-----------------------------------------------------------|
##
##   Program that runs is never written over. New one goes to other slot, and is checked there.
##     Then one line joins record, which counts only once its checksum fits words before it.
##       So power that goes at any moment leaves line that counts or one that does not, and band
##           starts one of two whole programs.
##     Cost: each program is built twice, since it runs only where linker laid it.
##   New program starts three times at most before it proved itself, and then old one comes back.
##     Program proves itself once somebody listened to it for ten seconds, or offered it next one.
##       Cost: one that sends well, and takes no update, stays all same, and cable alone helps.
##   Old program is written over only once `isKept` says that board needs it no more.
##   Memory takes bits from one to nought alone, and page of 4,096 bytes gives all of them back.
##     It lets nobody write word more than twice between, by its data sheet.
##       So each mark is word of its own.
##   Pages take turns, so page that is erased never holds line that counts.
##     Erase that is cut short can leave any number there.
##       Without checksum, highest one would count, and no later choice after it.

{.experimental: "strictFuncs".}

import ./[pieces, updates]


type
  Slot* {.pure.} = enum  ## Define places that hold program.
    First, Second

  Choice* = object  ## Define line of record, as memory holds it.
    number*: uint32  ## Count choices, so newest one counts.
    slot*: uint32
    checksum*: uint32  ## Hold CRC-32C of both, so line that was torn counts for nothing.
    tries*: array[3, uint32]  ## Hold mark for each start before program proved itself.
    proof*: uint32  ## Hold mark that it did.
    spare: uint32

  Write* = object  ## Define one change of memory.
    place*: uint32  ## Hold address of word, or of page.
    value*: uint32
    is_erasing*: bool  ## Say that whole page is erased.


const
  START_STARTER* = 0x1_0000'u32  ## Hold where bootloader looks for program.
  START_RECORD* = START_STARTER + BYTES_PAGE
  PAGES_RECORD = 2'u32
  LINES_PAGE* = int(BYTES_PAGE) div sizeof(Choice)
  LINES* = int(PAGES_RECORD) * LINES_PAGE
  ROOM* = 0x7_6000'u32  ## Give each program so many bytes: whole pages, and half of what is left.
  STARTS*: array[Slot, uint32] = [
    Slot.First: START_RECORD + PAGES_RECORD * BYTES_PAGE,
    Slot.Second: START_RECORD + PAGES_RECORD * BYTES_PAGE + ROOM,
  ]
    ## Hold where each slot begins.
  BLANK* = high(uint32)  ## Read so from word that nobody wrote since its page was erased.
  MARK* = 0'u32
  END_MEMORY = 0x10_0000'u32

static:
  doAssert STARTS[Slot.Second] + ROOM <= END_MEMORY, "Both slots fit into memory."
  doAssert sizeof(Choice) == 32, "Line of record holds eight words."


type Record* = array[LINES, Choice]  ## Define all lines.


func other*(slot: Slot): Slot = (if slot == Slot.First: Slot.Second else: Slot.First)
  ## Get slot that new program goes to while this one runs.


func sum(number, slot: uint32): uint32 =
  ## Get checksum of line.
  var bytes: array[8, uint8]
  for i, word in [number, slot]:
    for k in 0..3: bytes[4*i+k] = uint8((word shr (8 * k)) and 0xFF)
  bytes.checksum


func isValid(choice: Choice): bool =
  ## Say whether line was written whole.
  choice.number != BLANK and choice.slot <= uint32(ord(Slot.high)) and
    choice.checksum == sum(choice.number, choice.slot)


func isBlank(choice: Choice): bool =
  ## Say whether nobody wrote line since its page was erased.
  result = choice.number == BLANK and choice.slot == BLANK and choice.checksum == BLANK and
    choice.proof == BLANK
  for mark in choice.tries: result = result and mark == BLANK


func newest*(record: Record): int =
  ## Find line that counts, or -1 where band never changed its program.
  result = -1
  for i, choice in record:
    if choice.isValid and (result < 0 or choice.number > record[result].number): result = i


func place(line, word: int): uint32 = START_RECORD + uint32(32 * line + 4 * word)
  ## Get address of word of line.


func pick*(record: Record; is_bootable: array[Slot, bool]): tuple[slot: Slot, mark: uint32] =
  ## Say which slot starts now, and at which address starter leaves mark before, or nought.
  ##   Band that came by cable has no line yet, and its program stands in first slot.
  ##   Starter has no memory to grow, so nothing here takes any.
  let line = record.newest
  if line >= 0:
    let chosen = Slot(record[line].slot)
    result.slot = chosen
    if record[line].proof == BLANK:
      result.slot = chosen.other  # It had its starts, and never proved itself.
      for i, mark in record[line].tries:
        if mark != BLANK: continue
        result = (chosen, place(line, 3 + i))
        break
  if not is_bootable[result.slot] and is_bootable[result.slot.other]:
    result = (result.slot.other, 0'u32)


func choose*(record: Record, slot: Slot): seq[Write] =
  ## Say what to write, in this order, so that this slot starts from next time on.
  let
    line = record.newest
    number = if line < 0: 1'u32 else: record[line].number + 1
  # Take next blank line of same page, or of other one, and erase that one where it has none.
  var
    next = -1
    page = if line < 0: 0 else: line div LINES_PAGE
    first = if line < 0: 0 else: line + 1
  for _ in 0..1:
    for i in first ..< (page + 1) * LINES_PAGE:
      if next < 0 and record[i].isBlank: next = i
    if next >= 0: break
    page = 1 - page
    first = page * LINES_PAGE
  if next < 0:
    page = if line < 0: 0 else: 1 - line div LINES_PAGE
    next = page * LINES_PAGE
    result.add Write(place: place(next, 0), is_erasing: true)
  let slot = uint32(ord(slot))
  for word, value in [number, slot, sum(number, slot)]:
    result.add Write(place: place(next, word), value: value)


func prove*(record: Record, slot: Slot): seq[Write] =
  ## Say what to write, so that program stays that runs from this slot.
  let line = record.newest
  if line < 0 or record[line].slot != uint32(ord(slot)) or record[line].proof != BLANK: return
  result.add Write(place: place(line, 6), value: MARK)


func isKept*(record: Record, slot: Slot): bool =
  ## Say whether board starts this slot each time from now on, so other one may be written over.
  ##   Slot that is half written soon looks like program, so both count as such here.
  record.pick([Slot.First: true, Slot.Second: true]) == (slot, 0'u32)
