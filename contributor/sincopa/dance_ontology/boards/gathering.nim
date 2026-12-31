## Gather readings of band into packets, and keep these until radio takes them.
##
##   |-----------|---------------------------------------------------------------------|
##   | Code      | Meaning                                                             |
##   |-----------|---------------------------------------------------------------------|
##   | Gathering | readings and levels that wait for their packet to be full            |
##   | add       | take one reading, or one level, with tick at which it came           |
##   | Store     | packets that wait for radio, oldest first                           |
##   | keep      | put packet on end, over oldest one where store is full               |
##   | take      | oldest packet, which then counts as sent                            |
##   | rewind    | count last few that were sent as waiting again                      |
##   | close     | next packet of gaps that recorder named                             |
##   |-----------|---------------------------------------------------------------------|
##
##   Module holds all of band that needs no board, so suite drives it on any machine.
##   Radio takes nothing while body stands between, for seconds at times.
##     So store holds half minute, and packet that is lost past that leaves gap in its count.
##   Radio that breaks off loses packets that it took and never sent, and never says which.
##     So band sends last few again once somebody listens anew, and reader drops repeats.
##   Recorder also names gaps that it found, and band closes them from what it still holds.
##     Radio loses packets on steady link too, where it holds more than one of them.
##   Packet tells first and last tick alone, and readings stand evenly between.
##     Chip reads by clock of its own, which holds even within one packet.
##     Reading that comes late, since one before was missed, opens packet anew.
##       How late that is goes by rate of chip.
##     Cost: reading may stand off its place by as much as its interrupt waits for other ones.
##       That of microphone works out loudness, so it may take some tenth of millisecond.
##       Expected, and unmeasured on board.
##   Everything has fixed storage, and nothing here allocates.

{.experimental: "strictFuncs".}

import ../capture/[bands, packets]

export packets


const RATE* = 200  ## Read motion so many times each second.


func toLate(rate: int): uint64 = uint64(1_000_000 * 3 div (2 * rate))
  ## Tell off rate of readings how long after last one says that one between was missed.
  ##   That is midway between one step and two, so tick can come late by half step.


type
  Gathering* = object  ## Define readings and levels that wait for their packet to be full.
    model*: Model
    program*: uint32  ## Hold what each packet says of its maker.
    packet: Packet
    long: int  ## Count bytes that its readings take.
    tick_last: uint64  ## Hold tick of last reading in packet.
    now: uint64  ## Hold latest tick that clock gave, with each turn of its 32 bits counted.

  Store*[N: static int] = object  ## Define packets that wait for radio, oldest first.
    start, count: int
    sent: int  ## Count packets before start that were sent, and that nothing overwrote yet.
    packets: array[N, Bytes]



#[ Gathering ]#

func toTick(gathering: var Gathering, micros: uint32): uint64 =
  ## Read tick off clock of 32 bits, which starts anew each 71 minutes.
  ##   Two instruments ask in turn, so tick may come little behind last one.
  if gathering.now == 0: gathering.now = uint64(micros)  # First tick has none before it.
  let ahead = micros - uint32(gathering.now and 0xFFFF_FFFF'u64)
  if ahead >= 1'u32 shl 31: return gathering.now - uint64(0'u32 - ahead)
  gathering.now += uint64(ahead)
  gathering.now


func close(gathering: var Gathering): Bytes =
  ## Pack what was gathered, and open next packet.
  gathering.packet.span = uint32(gathering.tick_last - gathering.packet.tick)
  (gathering.packet.model, gathering.packet.program) = (gathering.model, gathering.program)
  result = gathering.packet.pack
  gathering.packet = Packet(sequence: gathering.packet.sequence + 1)
  gathering.long = 0


func add*(gathering: var Gathering; reading: Reading; micros: uint32; rate = RATE): Bytes =
  ## Take reading with tick at which chip had it, and give packet where one is full.
  ##   Packet of no bytes says that there is none yet.
  ##   With `rate`, chip reads so many times each second.
  ##   Limb that whips changes by large counts, so packet can be full with fewer readings.
  let tick = gathering.toTick(micros)
  template packet: untyped = gathering.packet
    ## Alias packet that waits, since `let` would copy its storage.
  if packet.count > 0:
    let
      long = gathering.long + reading.size(packet.readings[packet.count-1])
      is_late = tick - gathering.tick_last > rate.toLate
    if is_late or packet.count == READINGS_MOST or long > BYTES_READINGS: result = gathering.close
    else: gathering.long = long
  if packet.count == 0:
    packet.tick = tick
    gathering.long = reading.size(Reading())
  packet.readings[packet.count] = reading
  inc packet.count
  gathering.tick_last = tick


func add*(gathering: var Gathering; level: byte; micros: uint32) =
  ## Take loudness of hundredth of second that ended at tick.
  ##   Level past storage is left out: packet closes each 75 ms, so ten never come.
  let tick = gathering.toTick(micros)
  template packet: untyped = gathering.packet
    ## Alias packet that waits, since `let` would copy its storage.
  if packet.count_levels == LEVELS_MOST: return
  if packet.count_levels == 0: packet.tick_levels = tick
  packet.levels[packet.count_levels] = level
  inc packet.count_levels



#[ Store ]#

func len*(store: Store): int = store.count
  ## Count packets that wait.


func keep*[N](store: var Store[N], packet: Bytes) =
  ## Put packet on end, over oldest one where store is full.
  ##   Gap that this leaves shows in sequence of packets, so nobody counts it here.
  store.packets[(store.start + store.count) mod N] = packet
  if store.count < N: inc store.count
  else: store.start = (store.start + 1) mod N
  store.sent = min(store.sent, N - store.count)


func take*[N](store: var Store[N]): Bytes =
  ## Take oldest packet that waits, or one of no bytes where none does.
  if store.count == 0: return
  result = store.packets[store.start]
  store.start = (store.start + 1) mod N
  dec store.count
  inc store.sent


func rewind*[N](store: var Store[N], count: int) =
  ## Count last packets that were sent as waiting again, as many as store still holds.
  let back = min(count, store.sent)
  store.start = (store.start + N - back) mod N
  store.count += back
  store.sent -= back


func find*[N](store: Store[N], sequence: uint32): Bytes =
  ## Find packet by its number, sent or not, or one of no bytes where store does not hold it.
  ##   Numbers go up by one from packet to packet, so newest one tells place of each.
  let held = store.sent + store.count
  if held == 0: return
  let
    end_store = store.start + store.count + N
    back = store.packets[(end_store - 1) mod N].sequence - sequence
  if back < uint32(held): result = store.packets[(end_store - 1 - int(back)) mod N]


func close*[N](store: Store[N], gaps: var Gaps): Bytes =
  ## Take next packet of gaps that store holds, or one of no bytes once none is left.
  while gaps.mask != 0 and result.len == 0:
    if (gaps.mask and 1) == 1: result = store.find(gaps.first)
    inc gaps.first
    gaps.mask = gaps.mask shr 1
