## Hold what page says of band that is behind, over whole night and after band was away.

{.experimental: "strictFuncs".}

import std/[random, unittest]

import ../../recorder/waits


const
  SEED = 2061
  HOURS = 4  ## Take night of salsa to last so long.
  STEP = 71.4  ## Take so many milliseconds from packet to packet: 15 readings, 210 each second.
  PARTINGS = [-1e-4, -15e-6, 0.0, 15e-6, 1e-4]
    ## Let crystals part so far. First band and phone stood 15 millionths apart.


func held(rng: var Rand): float =
  ## Draw how many milliseconds radio holds packet: 24 mostly, and up to 127 at times.
  ##   Those are figures of first recording of real band.
  result = 13.0 + rng.rand(48.0)
  if rng.rand(1.0) < 0.01: result += rng.rand(66.0)


suite "Internal: Waits":
  test "band is live through whole night, however its crystal parts from that of page":
    for parting in PARTINGS:
      var
        rng = initRand(SEED)
        wait: Wait
        (count, live, most) = (0, 0, 0.0)
        came = 0.0
      while came < HOURS * 3_600_000:
        let taken = float(count) * STEP
        came = max(came, taken + rng.held)  # Radio keeps packets in order.
        let tick = 5_000.0 + taken * (1.0 + parting)
        if count == 0: wait = initWait(came, tick) else: wait.add came, tick
        inc count
        if came < 10_000: continue  # Band that is new has no least yet.
        most = max(most, wait.behind(came))
        if wait.isLive(came): inc live
      check count > 200_000
      check most < 200.0
      check live >= count - 150  # Page never waits for it, past its first ten seconds.


  test "band that was away is behind until its heap is through, and live second later":
    for (away, step) in [(5_000.0, 8.0), (28_000.0, 30.0), (28_000.0, 60.0)]:
      var
        rng = initRand(SEED)
        wait = initWait(20.0, 0.0)
        count = 1
      while float(count) * STEP < 60_000:
        let taken = float(count) * STEP
        wait.add taken + rng.held, taken
        inc count
      check wait.isLive(60_050)
      check not wait.isLive(62_000)  # Nothing came for two seconds.

      # Send all that band kept while it was away, one packet each few milliseconds.
      var
        now = 60_000 + away
        ended = 0.0
      while ended == 0.0:
        let taken = float(count) * STEP
        if taken + 13.0 > now: ended = now
        else:
          wait.add now, taken
          if now - taken > 600.0: check not wait.isLive(now)
          inc count
          now += step
      for _ in 0..<30:
        let taken = float(count) * STEP
        wait.add taken + rng.held, taken
        inc count
      check wait.isLive(ended + 2_300)
      check wait.behind(ended + 2_300) < 300.0


  test "band that woke while it still held heap is live only once that is through":
    # Least of all is then none that radio took, but wait of first packet of heap.
    var
      now = 30_000.0
      wait = initWait(now, 0.0)
      count = 1
    while float(count) * STEP + 13.0 < now:
      wait.add now, float(count) * STEP
      check not wait.isLive(now)
      inc count
      now += 55.0
    check not wait.isLive(now + 1_050)  # Nothing came since.
    for _ in 0..<30:
      wait.add float(count) * STEP + 20.0, float(count) * STEP
      inc count
    check wait.isLive(float(count) * STEP)
