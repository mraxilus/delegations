## Name song that phone heard, and place in it, by notes that stand out.
##
##   |-----------|--------------------------------------------------------------------------|
##   | Code      | Meaning                                                                  |
##   |-----------|--------------------------------------------------------------------------|
##   | Note      | tone that is louder than all round about it: its moment and its pitch    |
##   | noted     | notes of sound                                                           |
##   | Songs     | songs that can be named, as pairs of their notes                         |
##   | initSongs | songs of notes of each                                                   |
##   | Playing   | song that was heard, from when until when, and at which place in it      |
##   | named     | songs that sound held, one after other; nothing where song is in doubt   |
##   |-----------|--------------------------------------------------------------------------|
##
##   Phone lies in pocket, so cloth rubs over music and takes its high tones off.
##     Loudness then tells rubs alone, and `sounds` finds no place in song.
##     Rub is wide in pitch, and note is narrow, so loudest notes stand out of it.
##   Pair of notes names place in song: both pitches, and time from one to other.
##     One pair may stand in many songs. Many pairs that all give one start stand in one alone.
##     Way is that of Shazam (Wang, Industrial-Strength Audio Search Algorithm, 2003).
##       It keeps pair, start and count of pairs that agree; numbers below are of this project.
##   Song that is played faster or slower has other pitches, and pairs no longer meet.
##     Cost: song is named up to hundredth off its speed, and further off no more for sure.
##   Pairs of all songs lie in one array, sorted, so search is bisection and nothing is chained.
##     Cost: 12 bytes for each pair, some 1 MB for song of four minutes.

{.experimental: "strictFuncs".}

import std/[algorithm, bitops, math, strformat]

import ./clocks

export clocks


type  #  Define notes, songs that they name, and what was heard.
  Note* = object  ## Define tone that is louder than all round about it.
    step*: int32  ## Count hundredths of second from start of sound to middle of tone.
    pitch*: int16  ## Count steps of 7.8 Hz.

  Pair = object  ## Define two notes of one song.
    key: uint32  ## Hold both pitches, and time from one to other.
    song: int32
    step: int32  ## Hold moment of first note.

  Songs* = object  ## Define songs that can be named, as pairs of their notes in order of key.
    pairs: seq[Pair]

  Pin* = object  ## Define one moment, on clock of sound and in song.
    heard*, song*: Tick

  Playing* = object  ## Define song that sound held.
    song*: int  ## Hold its place among songs.
    pins*: array[2, Pin]  ## Hold first and last moment at which it was heard.
    count*: int  ## Count pairs that agree on them.

  Meeting = object  ## Define pair that sound and song share.
    heard: int32  ## Hold moment of its first note in sound.
    song: int32
    ahead: int32  ## Hold how much later that note comes in song.

  Run = object  ## Define windows on end that name one song.
    song: int32
    first, last: int  ## Hold places of first and last meeting.
    heard, ahead: array[2, float]  ## Hold middle of first and last window, and start there.


const  #  Set how notes are found.
  RATE = 8_000  ## Take so many samples each second: pocket lets no higher tones through.
  STEPS = 100  ## Look at tones so many times each second.
  STEP = RATE div STEPS
  LONG = 1024  ## Look at so many samples at once: eighth of second tells tones 8 Hz apart.
  PITCH_LEAST = 8  ## Leave out tones under 62 Hz, where steps and cloth are loud.
  PITCHES = LONG div 2
  REACH_STEP = 10  ## Ask note to be loudest within tenth of second to either side.
  REACH_PITCH = 4  ## Ask it to be loudest within so many steps of pitch to either side.
  LOUD_LEAST = 6.0'f32  ## Ask note to stand so many decibels over middle of its moment.
  NOTES_SECOND = 30  ## Keep so many notes of each second, those that stand out most.
  RING = 128  ## Keep so many moments at once: second, and reach to either side of it.

const  #  Set how pairs are made, and when they name song.
  APART_LEAST = 8  ## Pair no notes closer than this, in hundredths of second.
  APART_MOST = 200  ## Pair no notes further apart than two seconds.
  FAN = 12  ## Pair each note with so many after it.
  GRAIN = 2  ## Tell time between notes to so many hundredths of second.
  WINDOW = 10 * STEPS  ## Name song from so much sound at once.
  STRIDE = 5 * STEPS  ## Name it anew each so often.
  SPREAD = 4  ## Let starts that agree lie within so many hundredths of second.
  COUNT_LEAST = 12
    ## Ask so many pairs to agree.
    ##   Of song that is not known, 9 at most agreed by chance, in 750 windows.
  LEAD_LEAST = 2.0
    ## Ask best place to have so many times as many pairs as next one.
    ##   More songs give more pairs by chance, and song that repeats itself gives two places.
  NEAR = 10  ## Take places within so many hundredths of second as one.


func constructPlaces(): array[LONG, int16] {.compileTime.} =
  ## Compute where each sample goes before transform: its place with bits in other order.
  for i in 0..<LONG:
    var (rest, place) = (i, 0)
    for _ in 0..<fastLog2(LONG):
      place = place * 2 + rest mod 2
      rest = rest div 2
    result[i] = int16(place)


func constructTurns(): array[LONG div 2, tuple[x, y: float32]] {.compileTime.} =
  ## Compute each turn of transform, clockwise.
  for i in 0 ..< LONG div 2:
    let angle = 2.0 * PI * float(i) / LONG
    result[i] = (float32(cos(angle)), float32(-sin(angle)))


func constructWindow(): array[LONG, float32] {.compileTime.} =
  ## Compute weight of each sample, which fades to nought at both ends (Hann).
  for i in 0..<LONG: result[i] = float32(0.5 - 0.5 * cos(2.0 * PI * float(i) / LONG))


const
  LUT_PLACE_BY_SAMPLE = constructPlaces()  ## Hold place of each sample.
  LUT_TURN_BY_PART = constructTurns()  ## Hold turn of each part of circle.
  LUT_WEIGHT_BY_SAMPLE = constructWindow()  ## Hold weight of each sample.


type
  Levels = object  ## Define how loud each pitch is at one moment, in decibels.
    mean: float32
    levels: array[PITCHES, float32]
  Waves = array[LONG, tuple[x, y: float32]]  ## Define samples, or tones, as numbers of plane.



#[ Tones ]#

func gathered(samples: openArray[int16], rate: int): seq[float32] =
  ## Take samples together until `RATE` of them are left each second.
  let count = int(int64(samples.len) * RATE div int64(rate))
  result = newSeq[float32](count)
  for i in 0..<count:
    let (first, last) = (
      int(int64(i) * rate div RATE), int(int64(i + 1) * rate div RATE))
    var sum = 0'i64
    for at in first..<last: sum += int64(samples[at])
    result[i] = float32(sum) / float32(last - first)


func transform(waves: var Waves) =
  ## Turn samples, each in its place already, into tones (Cooley and Tukey, 1965).
  ##   Hot path: runs 50 times for each second of sound, over 5,120 pairs of numbers.
  var half = 1
  while half < LONG:
    let stride = LONG div (2 * half)
    for first in countup(0, LONG - 1, 2 * half):
      for k in 0..<half:
        let
          turn = LUT_TURN_BY_PART[k*stride]
          (a, b) = (waves[first+k], waves[first+half+k])
          x = b.x * turn.x - b.y * turn.y
          y = b.x * turn.y + b.y * turn.x
        waves[first+k] = (a.x + x, a.y + y)
        waves[first+half+k] = (a.x - x, a.y - y)
    half *= 2


func level(x, y: float32): float32 = 10'f32 * log10(x * x + y * y + 1'f32)
  ## Measure how loud tone is, in decibels; silence gives nought.


func measure(samples: openArray[float32]; step: int; ring: var array[RING, Levels]) =
  ## Measure how loud each pitch is at step and at next one.
  ##   Samples are real, so one transform takes two moments, one on each axis of plane.
  ##     Tones of real samples mirror each other, and that parts two moments again.
  var waves {.noinit.}: Waves  # Every element written, by place.
  for i in 0..<LONG:
    let
      (here, next) = (step * STEP + i, (step + 1) * STEP + i)
      weight = LUT_WEIGHT_BY_SAMPLE[i]
    waves[LUT_PLACE_BY_SAMPLE[i]] = (
      samples[here] * weight, if next < samples.len: samples[next] * weight else: 0'f32)
  waves.transform
  template first: untyped = ring[step mod RING]
    ## Alias levels of step, since `let` would copy them.
  template second: untyped = ring[(step + 1) mod RING]
    ## Alias levels of next step.
  (first.mean, second.mean) = (0'f32, 0'f32)
  for k in PITCH_LEAST..<PITCHES:
    let (a, b) = (waves[k], waves[LONG-k])
    first.levels[k] = level(0.5'f32 * (a.x + b.x), 0.5'f32 * (a.y - b.y))
    second.levels[k] = level(0.5'f32 * (a.y + b.y), 0.5'f32 * (b.x - a.x))
    first.mean += first.levels[k] / float32(PITCHES - PITCH_LEAST)
    second.mean += second.levels[k] / float32(PITCHES - PITCH_LEAST)



#[ Notes ]#

func isNote(ring: array[RING, Levels]; step, count, pitch: int): bool =
  ## Say whether tone is louder than each one round about it.
  ##   Its own moment comes first, since most tones fail there already.
  ##   Of moments that are as loud, first one alone counts, or tone that lasts would fill second.
  ##   Levels are compared as they are, and never less mean of their moment.
  ##     That mean falls as other tones fade, and would put note some 30 ms late.
  let
    level = ring[step mod RING].levels[pitch]
    pitches = max(PITCH_LEAST, pitch - REACH_PITCH)..min(PITCHES - 1, pitch + REACH_PITCH)
  for k in pitches:
    if ring[step mod RING].levels[k] > level: return false
  for other in max(0, step - REACH_STEP)..min(count - 1, step + REACH_STEP):
    for k in pitches:
      let beside = ring[other mod RING].levels[k]
      if beside > level or (other < step and beside == level): return false
  true


func noted*(samples: openArray[int16], rate: int): seq[Note] =
  ## Find notes of sound, in order of time: those that stand out most in each second.
  ##   Samples are of one channel, `rate` of them each second.
  doAssert rate >= RATE, &"Sound must have `{RATE}` samples each second or more; got `{rate}`."
  let
    sound = samples.gathered(rate)
    count = if sound.len < LONG: 0 else: (sound.len - LONG) div STEP + 1
  var
    ring = newSeq[array[RING, Levels]](1)  # Too large for stack of thread.
    measured = 0
  for first in countup(0, count - 1, STEPS):
    let last = min(count, first + STEPS)
    while measured < min(count, last + REACH_STEP):
      sound.measure(measured, ring[0])
      measured += 2

    # Keep notes of this second that stand out most.
    var found: seq[tuple[over: float32, note: Note]]
    for step in first..<last:
      for pitch in PITCH_LEAST..<PITCHES:
        let over = ring[0][step mod RING].levels[pitch] - ring[0][step mod RING].mean
        if over > LOUD_LEAST and ring[0].isNote(step, count, pitch):
          found.add (over, Note(step: int32(step), pitch: int16(pitch)))
    found.sort(proc(a, b: auto): int = cmp(b.over, a.over))
    found.setLen min(found.len, NOTES_SECOND)
    let start = result.len
    for (_, note) in found: result.add note
    result.toOpenArray(start, result.high).sort(proc(a, b: Note): int =
      cmp((a.step, a.pitch), (b.step, b.pitch)))



#[ Songs ]#

iterator paired(notes: openArray[Note]): tuple[key: uint32, step: int32] =
  ## Walk pairs of notes that lie close enough, each under key of its own.
  for i, note in notes:
    var fan = 0
    for at in i + 1 .. notes.high:
      let apart = notes[at].step - note.step
      if apart < APART_LEAST: continue
      if apart > APART_MOST or fan == FAN: break
      inc fan
      yield (
        uint32(note.pitch) shl 16 or uint32(notes[at].pitch) shl 7 or uint32(apart div GRAIN),
        note.step)


func initSongs*(songs: openArray[seq[Note]]): Songs =
  ## Lay notes of songs out so that they can be named; song goes by its place among them.
  for song, notes in songs:
    for key, step in notes.paired: result.pairs.add Pair(key: key, song: int32(song), step: step)
  result.pairs.sort(proc(a, b: Pair): int = cmp((a.key, a.song, a.step), (b.key, b.song, b.step)))


func meetings(songs: Songs, notes: openArray[Note]): seq[Meeting] =
  ## Find each pair that sound shares with some song, in order of time in sound.
  for key, step in notes.paired:
    var at = songs.pairs.lowerBound(key, proc(pair: Pair, key: uint32): int = cmp(pair.key, key))
    while at < songs.pairs.len and songs.pairs[at].key == key:
      let pair = songs.pairs[at]
      result.add Meeting(heard: step, song: pair.song, ahead: pair.step - step)
      inc at



#[ Naming ]#

func best(meetings: openArray[Meeting]): tuple[song, ahead: int32; count, next: int] =
  ## Find start that most pairs agree on, and how many agree on next best one.
  ##   Starts lie in order, so pairs that agree stand side by side.
  let starts = meetings.sorted(proc(a, b: Meeting): int = cmp((a.song, a.ahead), (b.song, b.ahead)))
  var
    counts = newSeq[int](starts.len)  # Hold how many agree, from this one on.
    last = 0
  for first in 0..starts.high:
    last = max(last, first)
    while last < starts.len and starts[last].song == starts[first].song and
        starts[last].ahead - starts[first].ahead <= SPREAD: inc last
    counts[first] = last - first
    if counts[first] > result.count:
      let middle = starts[(first+last-1)div 2]
      result = (middle.song, middle.ahead, counts[first], 0)
  for i, start in starts:
    if start.song != result.song or abs(start.ahead - result.ahead) > NEAR:
      result.next = max(result.next, counts[i])


func toTick(step: float): Tick = Tick(0) + toSpan((step * STEP + LONG / 2) / RATE)
  ## Read moment of step on clock that starts with sound.


func pinned(meetings: openArray[Meeting], run: Run): Playing =
  ## Lay line through starts of pairs that agree, and pin both ends of it.
  ##   Each pair is off by hundredth of second or so, and hundreds of them by far less.
  ##   First and last window give line that pairs have to agree with.
  ##     So song that is played little faster than its file keeps its pairs, and tells its rate.
  let lean =
    if run.heard[1] > run.heard[0]: (run.ahead[1] - run.ahead[0]) / (run.heard[1] - run.heard[0])
    else: 0.0
  func miss(meeting: Meeting): float =
    ## Measure how far pair stands off line through first and last window.
    float(meeting.ahead) - run.ahead[0] - lean * (float(meeting.heard) - run.heard[0])

  # Find middle of pairs that agree, so that sums stay small.
  var
    agreed: seq[Meeting]
    heard, off, together, alone = 0.0
  for meeting in meetings.toOpenArray(run.first, run.last):
    if meeting.song == run.song and abs(meeting.miss) <= SPREAD: agreed.add meeting
  for meeting in agreed:
    heard += float(meeting.heard) / float(agreed.len)
    off += meeting.miss / float(agreed.len)

  # Turn line about that middle until it misses pairs least, in squares.
  for meeting in agreed:
    together += (float(meeting.heard) - heard) * (meeting.miss - off)
    alone += (float(meeting.heard) - heard) * (float(meeting.heard) - heard)
  let
    slope = lean + (if alone > 0.0: together / alone else: 0.0)
    ahead = run.ahead[0] + lean * (heard - run.heard[0]) + off
  result = Playing(song: int(run.song), count: agreed.len)
  for i, step in [float(agreed[0].heard), float(agreed[^1].heard)]:
    result.pins[i] = Pin(
      heard: step.toTick, song: toTick(step + ahead + slope * (step - heard)))


func named*(songs: Songs, notes: openArray[Note]): seq[Playing] =
  ## Name each song that sound held, and pin it at both ends of what was heard of it.
  ##   Moments are those of sound from its first sample, and of song from its first one.
  if notes.len == 0: return
  let meetings = songs.meetings(notes)
  var
    runs: seq[Run]
    (first, last) = (0, 0)
  for start in countup(0'i32, max(0'i32, notes[^1].step - WINDOW + STRIDE), STRIDE):
    while first < meetings.len and meetings[first].heard < start: inc first
    last = max(first, last)
    while last < meetings.len and meetings[last].heard < start + WINDOW: inc last
    let best = meetings.toOpenArray(first, last - 1).best
    if best.count < COUNT_LEAST or float(best.count) < LEAD_LEAST * float(best.next): continue

    # Join window to one before where song goes on.
    let (middle, ahead) = (float(start + WINDOW div 2), float(best.ahead))
    if runs.len == 0 or runs[^1].song != best.song or abs(runs[^1].ahead[1] - ahead) > NEAR:
      runs.add Run(song: best.song, first: first, heard: [middle, middle], ahead: [ahead, ahead])
    runs[^1].last = last - 1
    (runs[^1].heard[1], runs[^1].ahead[1]) = (middle, ahead)
  for run in runs: result.add meetings.pinned(run)


func marks*(playing: Playing, clock: Clock): array[2, Mark] =
  ## Read pins as marks for clock of song, by clock of what heard it.
  for i, pin in playing.pins:
    result[i] = Mark(device: pin.song, session: clock.toSession(pin.heard))
