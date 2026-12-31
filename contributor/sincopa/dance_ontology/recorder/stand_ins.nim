## Stand in for bands and for radio in page, so recorder can be driven with no board at hand.
##
##   |---------------|------------------------------------------------------------------|
##   | Code          | Meaning                                                          |
##   |---------------|------------------------------------------------------------------|
##   | reading       | what chip of stand-in counts at reading of this number            |
##   | level         | how loud its room is at level of this number                      |
##   | `bands.run`   | let so many seconds go by, for boards and for clock of page       |
##   | `bands.part`  | take band out of reach, or bring it back                          |
##   | `bands.hold`  | let writes to band hang, or let them end                          |
##   | `bands.fail`  | let band break off as page asks what it offers                    |
##   |---------------|------------------------------------------------------------------|
##
##   Boards gather and keep by code that real ones run (`boards/gathering`).
##     So page gets very bytes that board sends, and only radio and chips are made up here.
##   Radio is made as reader of `ArduinoBLE` and of Chromium finds it, and nobody measured it yet.
##     It holds each packet for while, and loses every second one that it holds as link breaks.
##     It takes one write at time, and refuses second one.
##     Each link gives page new things to listen to.
##   Time goes by only as `run` says, so test waits for none (Article IX.12).
##   Whoever reads recording later works same readings out again, and holds file to them.

{.experimental: "strictFuncs".}

import ../boards/gathering


const
  RATE_LEVEL* = 100  ## Take loudness so many times each second.
  MICROS_READING* = 1_000_000 div RATE  ## Take so many microseconds from one reading to next.
  MICROS_AWAKE* = 2_000_000  ## Let board be awake so many microseconds before first reading.


func swing(number, period, most: int): int16 =
  ## Go up and down in straight lines, so any reader finds number again without rounding.
  let along = number mod period
  int16((abs(2 * along - period) * 2 - period) * most div period)


func reading*(band, number: int): Reading =
  ## Say what chip of stand-in counts: arm that swings, faster for some seconds than for others.
  let most = 1_200 * (1 + (number div 500) mod 6)
  for k in 0..2:
    result.turn[k] = swing(number, 220 + 60 * k + 40 * band, most)
    result.pull[k] = swing(number, 160 + 90 * k + 50 * band, 2_600)


func level*(band, number: int): byte =
  ## Say how loud room is: beat of song each half second, over quiet that differs by band.
  let since = number mod (RATE_LEVEL div 2)
  byte(max(70 + 3 * band, 140 - 4 * since))


when defined(js):
  import ../capture/bands

  const
    COUNT = 4  ## Stand in for so many bands.
    KEPT = 400  ## Keep so many packets, as board does.
    MS_STEP = 5  ## Let time go by in steps of one reading.
    STEPS_AIR = 40  ## Let radio hold each packet for so many steps: 0.2 s.
    HELD_MOST = 4  ## Let radio hold so many at once, as that of board does.

  type Band = object  #  Define stand-in as its board and its link stand.
    gathering: Gathering
    store: Store[KEPT]
    number: int  ## Count readings so far.
    is_near, is_linked, is_heard: bool
    air: seq[tuple[number: int, packet: Bytes]]  ## Hold packets that radio took and did not send.
    tell: proc(bytes: seq[byte])

  #  Hold boards and clock, which browser's stand-ins and test both reach.
  var
    BANDS: array[COUNT, Band]
    MS_NOW = 0.0


  proc step(band: int) =
    ## Let one reading go by on board, and radio take what waits.
    template board: untyped = BANDS[band]
      ## Alias board, since `let` of object copies it.
    let micros = uint32(MICROS_AWAKE + board.number * MICROS_READING)
    if board.number mod (RATE div RATE_LEVEL) == 0:
      board.gathering.add(level(band, board.number div (RATE div RATE_LEVEL)), micros)
    let packet = board.gathering.add(reading(band, board.number), micros)
    if packet.len > 0: board.store.keep packet
    inc board.number
    if not (board.is_near and board.is_linked and board.is_heard): return
    if board.air.len > 0 and board.number - board.air[0].number >= STEPS_AIR:
      let sent = board.air[0].packet
      board.air.delete 0
      board.tell(@(sent.data.toOpenArray(0, sent.len - 1)))
    if board.air.len < HELD_MOST and board.store.len > 0:
      board.air.add (board.number, board.store.take)


  proc run(seconds: float) =
    ## Let time go by, for each board and for clock of page.
    for _ in 0 ..< int(seconds * 1000.0) div MS_STEP:
      MS_NOW += MS_STEP
      for band in 0..<COUNT: band.step


  proc expose(
    run: proc(seconds: float); now: proc(): float; hear: proc(band: int; tell: proc(b: seq[byte]));
    link: proc(band: int; is_linked: bool); near: proc(band: int): bool;
    part: proc(band: int; is_near: bool); service, packets, limb: cstring; count: int
  ) {.importjs: """
((run, now, hear, link, isNear, part, SERVICE, PACKETS, LIMB, count) => {
  const limbs = new Array(count).fill(0);
  const linked = new Array(count).fill(false);
  const busy = new Array(count).fill(false);
  const waits = new Array(count).fill(null);
  let [chosen, failing, locks] = [null, null, 0];
  const turn = () => new Promise((resolve) => { setTimeout(resolve, 0); });
  const connect = (band, is) => { linked[band] = is; link(band, is); };
  const devices = limbs.map((_, band) => {
    const device = new EventTarget();
    const characteristic = (name) => {
      const it = new EventTarget();
      it.startNotifications = async () => {
        await turn();
        hear(band, (bytes) => {
          const event = new Event('characteristicvaluechanged');
          Object.defineProperty(event, 'target',
            { value: { value: new DataView(Uint8Array.from(bytes).buffer) } });
          it.dispatchEvent(event);
        });
        return it;
      };
      it.writeValueWithResponse = async (bytes) => {
        if (busy[band]) throw new DOMException('GATT operation already in progress.');
        busy[band] = true;
        await turn();
        while (waits[band] !== null) await waits[band].promise;
        busy[band] = false;
        if (!linked[band]) throw new DOMException('GATT Server is disconnected.', 'NetworkError');
        if (name === LIMB) limbs[band] = bytes[0];
      };
      return it;
    };
    device.id = 'stand-in ' + band;
    device.name = 'Dance band 00' + band + 'A';
    device.gatt = {
      connect: async () => {
        await turn();
        if (!isNear(band)) throw new DOMException('Out of reach.', 'NetworkError');
        connect(band, true);
        return {
          getPrimaryService: async (name) => {
            while (waits[band] !== null) await waits[band].promise;
            if (name !== SERVICE || failing === band) {
              throw new DOMException('No such service.', 'NotFoundError');
            }
            return { getCharacteristic: async (name) => characteristic(name) };
          },
        };
      },
      disconnect: () => connect(band, false),
    };
    return device;
  });
  Object.defineProperty(navigator, 'bluetooth', { value: {
    getAvailability: async () => true,
    requestDevice: async () => {
      if (chosen === null) throw new DOMException('Nobody chose.', 'NotFoundError');
      return devices[chosen];
    },
  } });
  Object.defineProperty(navigator, 'wakeLock', { value: { request: async () => {
    locks += 1;
    return { release: () => { locks -= 1; } };
  } } });
  performance.now = now;
  window.bands = {
    run,
    limbs,
    linked,
    locks: () => locks,
    choose: (band) => { chosen = band; },
    fail: (band) => { failing = band; },
    hold: (band, isHeld) => {
      if (isHeld) {
        let end = null;
        waits[band] = { promise: new Promise((resolve) => { end = resolve; }), end };
        waits[band].end = end;
      } else {
        const { end } = waits[band];
        waits[band] = null;
        end();
      }
    },
    part: (band, isGone) => {
      part(band, !isGone);
      if (!isGone) return;
      linked[band] = false;
      devices[band].dispatchEvent(new Event('gattserverdisconnected'));
    },
  };
})(#, #, #, #, #, #, #, #, #, #)""".}
    ## Put stand-ins where page looks for Bluetooth and for its clock, and give test its handles.


  when isMainModule:
    for band in BANDS.mitems: band.is_near = true
    expose(
      run, proc(): float = MS_NOW,
      proc(band: int; tell: proc(b: seq[byte])) =
        BANDS[band].tell = tell
        BANDS[band].is_heard = true
        BANDS[band].store.rewind(REWIND),
      proc(band: int; is_linked: bool) = BANDS[band].is_linked = is_linked,
      proc(band: int): bool = BANDS[band].is_near,
      proc(band: int; is_near: bool) =
        BANDS[band].is_near = is_near
        # Lose every second packet that radio holds, as real one did while band caught up.
        for i, held in BANDS[band].air:
          let sent = held.packet
          if i mod 2 == 1: BANDS[band].tell(@(sent.data.toOpenArray(0, sent.len - 1)))
        BANDS[band].air = @[]
        if not is_near:
          BANDS[band].is_linked = false
          BANDS[band].is_heard = false,
      NAME_SERVICE, NAME_PACKETS, NAME_LIMB, COUNT)
