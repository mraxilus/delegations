## Gather readings of band into packets, and keep these until radio takes them.
##
##   |-----------|---------------------------------------------------------------------|
##   | Code      | Meaning                                                             |
##   |-----------|---------------------------------------------------------------------|
##   | Gathering | readings and levels that wait for their packet to be full            |
##   | add       | take one reading, or one level, with tick at which it came           |
##   | Store     | packets that wait for radio, oldest first                           |
##   | keep      | put packet on end, over oldest one where store is full               |
##   | take      | oldest packet, which then leaves store                               |
##   |-----------|---------------------------------------------------------------------|
##
##   Module holds all of band that needs no board, so suite drives it on any machine.
##   Radio takes nothing while body stands between, for seconds at times.
##     So store holds half minute, and packet that is lost past that leaves gap in its count.
##   Packet tells first and last tick alone, and readings stand evenly between.
##     Chip reads by clock of its own, which holds even within one packet.
##     Reading that comes late, since one before was missed, opens packet anew.
##     Cost: reading may stand off its place by as much as one interrupt waits: below 0.1 ms.
##       Expected, and unmeasured on board.
##   Everything has fixed storage, and nothing here allocates.

{.experimental: "strictFuncs".}

import ../capture/packets

export packets


const
  RATE* = 200  ## Read motion so many times each second.
  STEP = 1_000_000 div RATE  ## Take so many microseconds from one reading to next.
  LATE = STEP * 3 div 2  ## Take reading as late past so many: one before it was missed.


type
  Gathering* = object  ## Define readings and levels that wait for their packet to be full.
    packet: Packet
    long: int  ## Count bytes that its readings take.
    tick_last: uint64  ## Hold tick of last reading in packet.
    now: uint64  ## Hold latest tick that clock gave, with each turn of its 32 bits counted.

  Store*[N: static int] = object  ## Define packets that wait for radio, oldest first.
    start, count: int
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
  result = gathering.packet.pack
  gathering.packet = Packet(sequence: gathering.packet.sequence + 1)
  gathering.long = 0


func add*(gathering: var Gathering; reading: Reading; micros: uint32): Bytes =
  ## Take reading with tick at which chip had it, and give packet where one is full.
  ##   Packet of no bytes says that there is none yet.
  ##   Limb that whips changes by large counts, so packet can be full with fewer readings.
  let tick = gathering.toTick(micros)
  template packet: untyped = gathering.packet
    ## Alias packet that waits, since `let` would copy its storage.
  if packet.count > 0:
    let
      long = gathering.long + reading.size(packet.readings[packet.count-1])
      is_late = tick - gathering.tick_last > LATE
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


func take*[N](store: var Store[N]): Bytes =
  ## Take oldest packet out, or one of no bytes where none waits.
  if store.count == 0: return
  result = store.packets[store.start]
  store.start = (store.start + 1) mod N
  dec store.count
