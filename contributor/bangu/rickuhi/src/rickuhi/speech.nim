## Guess words that speaker said, from text that listener wrote of their sounds.
##
##   |---------------|------------------------------------------------|---------------------------|
##   | Code          | Meaning                                        | Example                   |
##   |---------------|------------------------------------------------|---------------------------|
##   | `initHabits`  | which word follows which, counted in texts     |                           |
##   | `guesses`     | likeliest row of words, each with its chance   | `TAV,?a` -> `tavla`       |
##   | `CHANCE_SURE` | chance from which word needs no second look    |                           |
##   | `toText`      | guessed words as text                          | `mi tavla`                |
##   |---------------|------------------------------------------------|---------------------------|
##
##   Text heard is that of `tsicrepu`: comma parts syllables, `.` is pause, `?` is unclear sound.
##     Guess of listener for unclear sound stands between `¿` and `?`, as `e'¿e?` for `e'e`.
##       Each sound from `¿` to next `?` is guess, over comma too, so `¿dj?im` holds two.
##         Two vowels of diphthong are one sound there, as in clear text, so `¿a?¿i?` parts them.
##       `¿?` holds no guess, just as `?` alone.
##       Letter outside signs is clear one, so `e?` is `e` and then unclear sound.
##     Guess is right for two of three sounds said, so search takes it as hint and never as sound.
##     Parser reads clear words beside unclear sound alone, and four of ten of those are wrong.
##       So this module reads letters themselves, and takes no word from tree of parser.
##   Search weighs each row of words by two chances, and takes likeliest row.
##     Listener's chance: how often it marks, mistakes, loses or adds sound, as `tsicrepu` measured.
##     Speaker's chance: how often word follows word before it in texts that caller gives.
##       Library ships no text, so caller picks texts like speech that it hears.
##       Cost: habits of other texts than speaker's give fewer words back.
##   Word is one of parser's lists, one of texts, or compound that search builds from rafsi (4.6).
##     Cost: name that no text holds comes out as other words, since any row of letters can be name.
##   Sentence that parser refuses takes its likeliest row that parser reads.
##     Row up to 400 times less likely than first one counts, and else first one stays.
##     Word that erases other words hides fault, so no row takes one for grammar's sake.
##     Cost: what speaker said against grammar can come out as other words, nearly all unsure.
##     Live speech stops anywhere, so its last sentence can lack its end.
##   Capital letters are read as small ones, since listener finds stress of two syllables in three.
##     `PROVENANCE.md` gives what stress and longer memory of words would add: under 1%, or loss.
##   Chance of word is share of all rows found that hold it at its place in speech.
##     So it falls where other words sound alike, and reader checks those words alone.
##   Weights are rounded to grain, so that last bit of `ln` chooses no row and no chance.
##     That bit differs by machine, so JavaScript would else give other bytes than native code.
##   Search keeps `PATHS_MOST` likeliest words under way at each sound, so its time grows with
##     length of text alone; row outside them is lost, though it can be likeliest at end.

{.experimental: "strictFuncs".}

import std/[algorithm, math, options, parseutils, sequtils, sets, strutils, tables]

import ricysoho
import ricysoho/lists/[cmavo, gismu]

import ./[queues, repairs]


const  #  Name sounds, nuclei first, since syllable holds one nucleus (3.4, 3.5), then signs.
  SOUNDS = [
    "a", "ai", "au", "e", "ei", "i", "o", "oi", "u", "y",
    "'", "b", "c", "d", "f", "g", "j", "k", "l", "m", "n", "p", "r", "s", "t", "v", "x", "z",
  ]
  COUNT_NUCLEI = 10
  LETTERS_NUCLEI = {'a', 'e', 'i', 'o', 'u', 'y'}  # Letters that open and close each nucleus.
  SIGN_GUESS = "¿"  # Sign that opens guess.
  SIGN_UNCLEAR = '?'  # Sign that closes guess, and that marks unclear sound where none is open.

type  #  Define what listener wrote, and what texts say of words.
  Sound = range[0..SOUNDS.high]  # Diphthong is one sound, as listener hears it.

  KindMark {.pure.} = enum  # Define what one mark of listener says.
    Clear, Pause
    Unclear  # Sound of either kind.
    UnclearNucleus, UnclearConsonant  # Sound whose kind its syllable shows.
    Guessed  # Unclear sound that listener guesses.

  Mark = object  # Define one sound or pause that listener wrote.
    kind: KindMark
    sound: Sound  # Sound of `Clear`, and guess of `Guessed`.
    span: Slice[int]  # Bytes of it in text, with signs that open and close guess.

  Node = object  # Define sounds of words from first one, each node with sounds that can follow.
    nexts: seq[tuple[sound: Sound, node: int]]
    word: Option[int]  # Word that ends here.
    joint: Option[int]  # Part of compound that ends here, and that other part follows.
    final: Option[int]  # Part that ends compound here.
    least: float  # Least weight of any word that starts so.

  Habits* = object  ## Define words, their sounds, and how often each follows other in texts.
    words: seq[string]  # First one is empty, and stands for start of text.
    indices: Table[string, int]
    counts: seq[int]  # Times that each word stands in texts.
    counts_followed: seq[int]  # Times that some word follows each; last word of text has none.
    follows: seq[int]  # Different words that follow each.
    pairs: Table[(int, int), int]  # Times that second word follows first.
    total: int  # Words of all texts.
    nodes: seq[Node]
    parts: seq[string]  # Rafsi that compound takes, with hyphen where it needs one.
    indices_parts: Table[string, int]
    counts_parts: seq[int]  # Compounds of texts that hold each part.
    total_parts: int  # Parts of all those compounds.

  Guess* = object  ## Define one word that speaker likely said.
    word*: string
    span*: Slice[int]  ## Hold bytes of text heard that word explains; empty where all are lost.
    chance*: int  ## Hold share of rows that hold word at that place, up to 100.

type  #  Define search: words under way, and places where one ended.
  Path = object  # Define word under way; weight is `-ln` of chance, so least one is likeliest.
    weight: float
    node: int
    origin: int  # Place where word starts.
    stem: int  # Parts of compound so far; `STEM_NONE` where word is no compound.
    word: int  # Word that just ended, where node is `ROOT`.
    is_paused, is_closing: bool

  Arrival = object  # Define one way into place.
    origin: int
    weight: float
    is_closing: bool  # Way ends word, and else skips pause or mark that stands for no sound.

  Place = object  # Define end of one word, before one mark.
    at: int  # Marks before it.
    word: int
    is_paused: bool
    weight: float  # Weight of first row that got here, from which each later step counts.
    arrivals: seq[Arrival]

  Lattice = object  # Define every row that search kept.
    places: seq[Place]  # Each place after each one that leads to it.
    coined: seq[string]  # Compounds that search built, numbered after words of habits.

  Step = tuple[place, way: int]  # Define one way that row takes into place.

  End = object  # Define end of row under way, from its last place back.
    done: float
    origin: int  # Place where end starts.
    link: int  # Last step taken; `LINK_NONE` where end has none.

const  #  Fix chance of each thing that listener and speaker do.
  #   Lower and higher values of each rate move at most 14 of 5,616 words that come back, i.e. half
  #       and twice for most of them (`PROVENANCE.md`, Numbers of speech).
  CHANCE_SURE* = 80
    ## Take word of as much chance as said; `PROVENANCE.md` gives share of right ones.
  RATE_UNCLEAR = 0.116  # First four fit listener before it was taught; newer ones gain nothing.
  RATE_WRONG = 0.013
  RATE_LOST = 0.020
  RATE_ADDED = 0.036  # Listener adds unclear sound alone, so each clear one stands for sound said.
  SOUNDS_ALIKE = 8  # Share wrong sound among as many; any from 4 to 27 moves 5 words at most.
  RATE_KIND_WRONG = 0.05  # Unclear vowel that is consonant, or reverse; quarter of it moves 5.
  RATE_GUESS_RIGHT = 0.65  # Guess that names sound said; other sounds share rest evenly.
  RATE_PAUSE_FORCED = 0.97
    # Pause before `i`, and after name, which must close with one (4.8); recordings hold 14 of 14.
  RATE_PAUSE_VOWEL = 0.8
    # Pause before other word that opens with vowel; 0.6 brings 5 words more, which is noise.
    #   None of 3 such words of recordings has pause, which this rate gives once in 125.
  RATE_PAUSE_OTHER = 0.12  # Pause before each other word; recordings hold 19 before 130.
  RATE_COINED = 0.006
    # Word that is compound outside lists and texts, i.e. half of share in texts of parser.
    #   Lower one brings up to 9 more words, and higher one gives chances that fit better.

const  #  Fix how texts weigh against sounds, and how far search looks.
  SHARE_HABITS = 0.6
    # Weigh words by as much of weight that texts give, since texts are few and sounds are plain.
    #   0.45 loses 44 of 5,616 words, 0.75 loses 5, and 1 loses 64.
  COUNT_UNSEEN = 0.3  # Count word that no text holds as often; half and twice move 7 words.
  DISCOUNT = 0.75
    # Take as much from each count of pair, for pairs that no text holds, as Kneser and Ney do.
    #   0.5 loses 6 words, and 0.9 brings 8, with chances that fit less.
  PARTS_MOST = 3
    # Bound parts of compound that search builds, so row of short words makes no false long one.
    #   Of 1,864 compounds of corpora and of two books, 24 hold more, which texts can still give.
  PATHS_MOST = 1500  # Bound words under way at each mark; twice as many bring back 1 more.
  STEPS_MOST = 50_000  # Bound steps through rows of one sentence; slowest seen took 1.5 s.
  GRAIN = float(1 shl 20)  # Round weight to one part of so many; 2^10 to 2^30 give same words.
  WEIGHT_READ_MOST = 6.0
    # Take row that parser reads where it is up to 400 times less likely than first one.
  SHARE_COMPOUNDS = 4
    # Leave one path of as many to compounds; else name crowds words out with rows of rafsi that
    #   parser never takes, and no word ends after it; one of 2 and one of 8 move 2 words.
  ROOT = 0  # Node where each word starts.
  STEM = 1  # Node where each part of compound starts.
  STEM_NONE = 0
  STEM_EMPTY = 1  # Compound that has no part yet.
  PLACE_START = 0
  START = 0  # Word that stands for start of text.
  LINK_NONE = -1

func grained(weight: float): float = round(weight * GRAIN) / GRAIN
  ## Round weight to grain, so that sums of weights are exact and rows that tie stay tied.


func weight(rate: float): float = grained(-ln(rate))
  ## Turn chance into weight, so that chances multiply where weights add.



#[ Sounds ]#

func isNucleus(sound: Sound): bool = sound < COUNT_NUCLEI
  ## Test whether sound makes syllable.


const  #  Find sound by its letters, with no copy of them, since texts and lists hold thousands.
  LUT_SOUND_BY_LETTER = block:
    var lut: array[char, Option[Sound]]
    for sound, letters in SOUNDS:
      if letters.len == 1: lut[letters[0]] = some(Sound(sound))
    lut
  DIPHTHONGS = toSeq(SOUNDS.low..SOUNDS.high).filterIt(SOUNDS[it].len == 2)


func soundAt(letters: string, at: int): Option[Sound] =
  ## Give sound whose letters start there, diphthong before vowel; none where lojban lacks letter.
  if at < letters.high:
    for sound in DIPHTHONGS:
      if SOUNDS[sound][0] == letters[at] and SOUNDS[sound][1] == letters[at+1]:
        return some(Sound(sound))
  LUT_SOUND_BY_LETTER[letters[at]]


func toSounds(letters: string): seq[Sound] =
  ## Read letters as sounds, and pass over each letter that lojban lacks.
  var at = 0
  while at < letters.len:
    let sound = letters.soundAt(at)
    if sound.isSome: result.add sound.get
    at += (if sound.isSome: SOUNDS[sound.get].len else: 1)


func toMarks(heard: string): seq[Mark] =
  ## Read text of listener as marks, without pauses at its ends.
  const partings = {'.', ','} + Whitespace
  let letters = heard.toLowerAscii
  var
    at = 0
    opening = none(int)  # Byte of sign that no sound follows yet.
    is_guess = false
  while at < letters.len:
    # Read pause, and pass over what parts syllables.
    let stop = at + letters.skipUntil(partings, at)
    if stop == at:
      if letters[at] == '.' and result.len > 0 and result[^1].kind != KindMark.Pause:
        result.add Mark(kind: KindMark.Pause, span: at..at)
      inc at
      continue

    # Read sounds of syllable, and take each letter after sign as guess until other sign closes it.
    #   Pair goes on over comma and pause, so letter inside it never reads as clear one.
    let first = result.len
    while at < stop:
      if letters.continuesWith(SIGN_GUESS, at):
        opening = some(at)
        is_guess = true
        at += SIGN_GUESS.len
        continue
      let
        sound = letters.soundAt(at)
        length = if sound.isSome: SOUNDS[sound.get].len else: 1
        span = opening.get(at) ..< at + length
      if sound.isSome:
        let kind = if is_guess: KindMark.Guessed else: KindMark.Clear
        result.add Mark(kind: kind, sound: sound.get, span: span)
        opening = none(int)
      elif letters[at] == SIGN_UNCLEAR:
        if is_guess and opening.isNone: result[^1].span.b = at
        else: result.add Mark(kind: KindMark.Unclear, span: span)
        opening = none(int)
        is_guess = false
      at += length

    # Tell kind of unclear sound by its syllable, which holds one nucleus.
    template marks: untyped = result.toOpenArray(first, result.high)
    let
      has_nucleus =
        marks.anyIt(it.kind in {KindMark.Clear, KindMark.Guessed} and it.sound.isNucleus)
      count_unclear = marks.countIt(it.kind == KindMark.Unclear)
    for mark in marks.mitems:
      if mark.kind != KindMark.Unclear: continue
      if has_nucleus: mark.kind = KindMark.UnclearConsonant
      elif count_unclear == 1: mark.kind = KindMark.UnclearNucleus
  if result.len > 0 and result[^1].kind == KindMark.Pause: discard result.pop



#[ Habits ]#

func addWord(habits: var Habits, word: string): int =
  ## Give number of word, new one where habits lack it.
  result = habits.indices.mgetOrPut(word, habits.words.len)
  if result == habits.words.len:
    habits.words.add word
    habits.counts.add 0
    habits.counts_followed.add 0
    habits.follows.add 0


func addSounds(nodes: var seq[Node], origin: int, letters: string): int =
  ## Give node that sounds of word lead to, with new nodes where none stand.
  result = origin
  for sound in letters.toSounds:
    var found = -1
    for next in nodes[result].nexts:
      if next.sound == sound: found = next.node
    if found < 0:
      found = nodes.len
      nodes.add Node()
      nodes[result].nexts.add (sound, found)
    result = found


func countText(habits: var Habits, text: string) =
  ## Count words of text, and each pair of them.
  ##   Parser reads no word in quotation of other language, so row of words starts again after it.
  var before = START
  for occurrence in text.readTextMarked.occurrences:
    if occurrence.reading.toTerminal.isNone:
      before = START
      continue
    let at = habits.addWord(occurrence.text)
    inc habits.counts[at]
    inc habits.counts_followed[before]
    inc habits.total
    if habits.pairs.mgetOrPut((before, at), 0) == 0: inc habits.follows[before]
    inc habits.pairs[(before, at)]
    before = at


func addPart(habits: var Habits, letters: string): (int, Option[int]) =
  ## Give node that part of compound leads to, and number of part.
  habits.indices_parts[letters] = habits.parts.len
  habits.parts.add letters
  habits.counts_parts.add 0
  (habits.nodes.addSounds(STEM, letters), some(habits.parts.high))


func addParts(habits: var Habits) =
  ## Put each part that compound can take into nodes (4.6).
  ##   Hyphens come by 4.11: `y` after consonant, and `r` or `n` after vowel.
  ##   Parser reads each compound that search builds, so parts that cannot stand together may pass.
  for entry in LIST_GISMU:
    for rafsi in entry.rafsi:
      let is_open = rafsi[^1] in LETTERS_NUCLEI
      for hyphen in (if is_open: @["", "n", "r"] else: @["", "y"]):
        let (node, part) = habits.addPart(rafsi & hyphen)
        habits.nodes[node].joint = part
        if is_open and hyphen == "": habits.nodes[node].final = part

    # Gismu itself ends compound, and stands before other part without its last vowel.
    if entry.word.readWord.toTerminal != some(TERMINAL_BRIVLA): continue
    let (joint, part) = habits.addPart(entry.word[0..^2] & "y")
    habits.nodes[joint].joint = part
    let (final, whole) = habits.addPart(entry.word)
    habits.nodes[final].final = whole


func countParts(habits: var Habits) =
  ## Count parts of each compound that texts hold, once for each compound.
  ##   Take first split where compound has several, as parser lists them.
  for word in habits.words:
    let splits = word.splitLujvo
    if splits.len == 0: continue
    for piece in splits[0]:
      let
        letters = piece.rafsi & LUT_LETTER_BY_HYPHEN[piece.hyphen]
        part = habits.indices_parts.getOrDefault(letters, -1)
      if part < 0: continue
      inc habits.counts_parts[part]
      inc habits.total_parts


func weightCount(count: int, total, kinds: int): float =
  ## Weigh thing by its count among all, so that thing that no text holds keeps some chance.
  let share = (float(count) + COUNT_UNSEEN) / (float(total) + COUNT_UNSEEN * float(kinds))
  grained(SHARE_HABITS * share.weight)


func weightWord(habits: Habits, word: int): float =
  ## Weigh word by how often it stands in texts.
  weightCount(habits.counts[word], habits.total, habits.words.len)


func weightPart(habits: Habits, part: int): float =
  ## Weigh part of compound by how many compounds of texts hold it.
  weightCount(habits.counts_parts[part], habits.total_parts, habits.parts.len)


func weightAfter(habits: Habits, before, word: int): float =
  ## Weigh word by how often it follows word before it, and else by how often it stands alone.
  let alone = habits.weightWord(word)
  if before > habits.counts.high or habits.counts_followed[before] == 0: return alone
  let
    count = float(habits.counts_followed[before])
    kept = max(0.0, float(habits.pairs.getOrDefault((before, word))) - DISCOUNT) / count
    left = DISCOUNT * float(habits.follows[before]) / count
  grained(SHARE_HABITS * (kept + left * exp(-alone / SHARE_HABITS)).weight)


func fillLeast(habits: var Habits, node: int): float =
  ## Set least weight of words and parts that start at node, so search can compare paths.
  result = Inf
  if habits.nodes[node].word.isSome: result = habits.weightWord(habits.nodes[node].word.get)
  for part in [habits.nodes[node].joint, habits.nodes[node].final]:
    if part.isSome: result = min(result, habits.weightPart(part.get))
  for at in 0..habits.nodes[node].nexts.high:
    result = min(result, habits.fillLeast(habits.nodes[node].nexts[at].node))
  habits.nodes[node].least = result


func initHabits*(texts: openArray[string]): Habits =
  ## Count which word follows which in lojban texts, and learn sounds of each word.
  ##   Take texts like speech to hear, 20,000 words or more; habits serve every speech after that.
  ##   Words of other language count for nothing, where `zoi` or `la'o` quotes them.
  ##   Without texts, each word of parser's lists is as likely as other.
  result.nodes = newSeqWith(STEM + 1, Node())
  discard result.addWord("")
  for entry in LIST_CMAVO: discard result.addWord(entry.word)
  for entry in LIST_GISMU: discard result.addWord(entry.word)
  for text in texts: result.countText(text)

  # Spell each word in nodes.
  for word in START + 1 .. result.words.high:
    let node = result.nodes.addSounds(ROOT, result.words[word])
    result.nodes[node].word = some(word)
  result.addParts
  result.countParts
  for origin in [ROOT, STEM]: discard result.fillLeast(origin)
  result.nodes[ROOT].least = 0



#[ Search ]#

func name(habits: Habits, lattice: Lattice, word: int): string =
  ## Give letters of word, of habits or built in search.
  if word < habits.words.len: habits.words[word] else: lattice.coined[word-habits.words.len]


func weightPause(before, word: string, is_paused: bool): float =
  ## Weigh pause before word, or lack of one.
  if before.len == 0: return 0
  let rate =
    if word == "i" or before[^1] notin LETTERS_NUCLEI: RATE_PAUSE_FORCED
    elif word[0] in LETTERS_NUCLEI: RATE_PAUSE_VOWEL
    else: RATE_PAUSE_OTHER
  (if is_paused: rate else: 1 - rate).weight


func weightSaid(mark: Mark, sound: Sound): float =
  ## Weigh mark that listener wrote for sound that speaker said; infinite for pause.
  case mark.kind
  of KindMark.Clear:
    if mark.sound == sound: (1 - RATE_UNCLEAR - RATE_WRONG - RATE_LOST).weight
    elif mark.sound.isNucleus == sound.isNucleus: (RATE_WRONG / SOUNDS_ALIKE).weight
    else: Inf
  of KindMark.Pause: Inf
  of KindMark.Unclear: RATE_UNCLEAR.weight
  of KindMark.UnclearNucleus, KindMark.UnclearConsonant:
    let is_kind = sound.isNucleus == (mark.kind == KindMark.UnclearNucleus)
    RATE_UNCLEAR.weight + (if is_kind: 0.0 else: RATE_KIND_WRONG.weight)
  of KindMark.Guessed:
    let rate_other = (1 - RATE_GUESS_RIGHT) / float(SOUNDS.len - 1)
    RATE_UNCLEAR.weight + (if mark.sound == sound: RATE_GUESS_RIGHT else: rate_other).weight


func weightAdded(mark: Mark): float =
  ## Weigh mark that listener wrote for no sound; infinite where no such mark comes.
  ##   Guess says nothing there, so each sound is as likely as other.
  case mark.kind
  of KindMark.Clear, KindMark.Pause: Inf
  of KindMark.Unclear, KindMark.UnclearNucleus, KindMark.UnclearConsonant: RATE_ADDED.weight
  of KindMark.Guessed: RATE_ADDED.weight + (1 / SOUNDS.len).weight


func search(habits: Habits, marks: openArray[Mark]): Lattice =
  ## Find likely rows of words for marks, likeliest words under way first at each mark.
  ##   `PATHS_MOST` paths go on at most from each mark, and each starts one for each next sound.
  ##     Paths die with their mark; places and parts of compounds alone stay to end.
  ##   Long routine keeps moves of one path in one place, since they share its weight.
  var
    queues: array[2, Queue[Path]]  # Paths before this mark, and those past it, in turn.
    stems = newSeq[tuple[before, part, count: int]](STEM_EMPTY + 1)
    coined: Table[string, int]
  queues[0].push(Path(node: ROOT, word: START), 0)
  for at in 0..marks.len:
    template now: untyped = queues[at and 1]
      ## Alias paths before this mark; `swap` of two queues would copy both on JavaScript.
    template after: untyped = queues[1 - (at and 1)]
      ## Alias paths past it.
    var
      count, count_compounds = 0
      places: Table[(int, bool), int]
      seen: Table[(int, int, int), bool]
    while now.len > 0 and count < PATHS_MOST:
      let taken = now.pop
      template path: untyped = now[taken]
        ## Alias path, which `let` would copy.
      var (origin, stem) = (path.origin, path.stem)
      if stem != STEM_NONE:
        inc count_compounds
        if count_compounds > PATHS_MOST div SHARE_COMPOUNDS: continue
      inc count

      # Record way into place, and go on from place once, since what follows is same.
      if path.node == ROOT:
        let
          arrival = Arrival(origin: origin, weight: path.weight, is_closing: path.is_closing)
          place = places.mgetOrPut((path.word, path.is_paused), result.places.len)
        if place < result.places.len:
          # Way from later place holds word whose sounds are all lost, and other way beats it.
          if origin < place: result.places[place].arrivals.add arrival
          continue
        result.places.add Place(
          at: at, word: path.word, is_paused: path.is_paused, weight: path.weight,
          arrivals: if place == PLACE_START: @[] else: @[arrival]
        )
        origin = place
        stem = STEM_NONE
      elif seen.hasKeyOrPut((path.node, origin, stem), true): continue

      # Close word, or part of compound.
      let before = result.places[origin].word
      template close(number: int, weight_word: float) =
        let weight = path.weight + (weight_word + weightPause(
          habits.name(result, before), habits.name(result, number),
          result.places[origin].is_paused
        ))
        now.push(
          Path(
            weight: weight, node: ROOT, origin: origin, stem: stem, word: number, is_closing: true
          ),
          weight
        )
      template node: untyped = habits.nodes[path.node]
      if node.word.isSome:
        close(node.word.get, habits.weightAfter(before, node.word.get))
      if node.final.isSome and stem > STEM_EMPTY:
        var
          word = habits.parts[node.final.get]
          part = stem
        while part > STEM_EMPTY:
          word = habits.parts[stems[part].part] & word
          part = stems[part].before
        if word notin habits.indices and word.readWord.toTerminal == some(TERMINAL_BRIVLA):
          let number = coined.mgetOrPut(word, habits.words.len + result.coined.len)
          if number == habits.words.len + result.coined.len: result.coined.add word
          close(number, habits.weightPart(node.final.get))

      # Go on: to other part, past pause or added mark, and past each sound that can follow.
      template go(
        queue: var Queue[Path], target: int, weight_step: float, base = stem,
        paused = path.is_paused
      ) =
        let weight = path.weight + weight_step
        queue.push(
          Path(
            weight: weight, node: target, origin: origin, stem: base, word: path.word,
            is_paused: paused
          ),
          weight + habits.nodes[target].least
        )
      if path.node == ROOT: go(now, STEM, grained(SHARE_HABITS * RATE_COINED.weight), STEM_EMPTY)
      if node.joint.isSome and stems[stem].count < PARTS_MOST - 1:
        stems.add (stem, node.joint.get, stems[stem].count + 1)
        go(now, STEM, habits.weightPart(node.joint.get), stems.high)
      if at < marks.len:
        let added = marks[at].weightAdded
        if added < Inf: go(after, path.node, added)
        elif marks[at].kind == KindMark.Pause and path.node == ROOT:
          go(after, ROOT, 0, paused = true)
      for number in 0..node.nexts.high:
        template next: untyped = node.nexts[number]
          ## Alias sound that can follow, since item of `for` is copy on JavaScript.
        go(now, next.node, RATE_LOST.weight)
        if at < marks.len:
          let said = marks[at].weightSaid(next.sound)
          if said < Inf: go(after, next.node, said)
    now.clear



#[ Rows ]#

func way(lattice: Lattice, step: Step): lent Arrival = lattice.places[step.place].arrivals[step.way]
  ## Give way that step takes.


func weightStep(lattice: Lattice, way: Arrival): float =
  ## Weigh way alone, without rows before it.
  way.weight - lattice.places[way.origin].weight


func words(habits: Habits, lattice: Lattice, row: openArray[Step]): seq[string] =
  ## List words that row closes.
  for step in row:
    if not lattice.way(step).is_closing: continue
    result.add habits.name(lattice, lattice.places[step.place].word)


func likeliest(lattice: Lattice): seq[Step] =
  ## Give likeliest row from start of speech to its end.
  template places: untyped = lattice.places  # `let` would copy them all.
  var
    weights = newSeqWith(places.len, Inf)  # Weight of likeliest row up to each place.
    ways = newSeq[int](places.len)  # Last way of that row.
    last = PLACE_START
  weights[PLACE_START] = 0
  for at, place in places:
    for number, way in place.arrivals:
      let weight = weights[way.origin] + lattice.weightStep(way)
      if weight < weights[at]: (weights[at], ways[at]) = (weight, number)
    let is_end = place.at == places[^1].at
    if is_end and (last == PLACE_START or weights[at] < weights[last]): last = at

  # Walk back from end of speech.
  while last != PLACE_START:
    result.add (last, ways[last])
    last = lattice.way(result[^1]).origin
  result.reverse


iterator rows(lattice: Lattice, source: int, sinks: openArray[int]): seq[Step] =
  ## Give rows from source to one of sinks, likeliest first.
  ##   Weight from source to each place is known, so no likelier row comes after other one.
  ##   Stop where row is too unlikely to take, or after `STEPS_MOST` steps.
  template places: untyped = lattice.places  # `let` would copy them all.

  # Weigh likeliest row from source to each place.
  var weights = newSeqWith(places.len, Inf)
  weights[source] = 0
  for at in source + 1 .. sinks.max:
    for way in places[at].arrivals:
      if way.origin < source: continue
      weights[at] = min(weights[at], weights[way.origin] + lattice.weightStep(way))

  # Walk back from sinks, along likeliest row first.
  var
    ends: Queue[End]
    links: seq[tuple[step: Step, link: int]]  # Each step, with one after it in its row.
  for sink in sinks: ends.push(End(origin: sink, link: LINK_NONE), weights[sink])
  let weight_most = ends.least + WEIGHT_READ_MOST
  for _ in 1..STEPS_MOST:
    if ends.len == 0: break
    let last = ends[ends.pop]
    if last.origin == source:
      var
        row: seq[Step]
        link = last.link
      while link != LINK_NONE:
        row.add links[link].step
        link = links[link].link
      yield row
      continue
    for number, way in places[last.origin].arrivals:
      if way.origin < source: continue
      let
        done = last.done + lattice.weightStep(way)
        weight = weights[way.origin] + done
      if weight > weight_most: continue
      links.add ((last.origin, number), last.link)
      ends.push(End(done: done, origin: way.origin, link: links.high), weight)


func isRead(texts: var TextsKept, sentence: string, is_open: bool): bool =
  ## Test whether parser reads sentence, or could read open one once it goes on.
  ##   Grammar stops at end of text that lacks words, and `sa`, `ba'e` or quotation lacks word too.
  ##     Cost: `bu` that joins no word passes in open sentence, until sentence ends.
  let reading = texts.readText(sentence)
  if reading.is_read: return true
  is_open and (reading.refusal in {RefusalText.Construct, RefusalText.Quotation} or
      (reading.refusal == RefusalText.Grammar and reading.start == sentence.len))


func rowRead(
    habits: Habits, texts: var TextsKept, lattice: Lattice, opener: string, source: int,
    sinks: openArray[int], has_next, is_open: bool
): Option[seq[Step]] =
  ## Find likeliest row of one sentence that parser reads; none where no likely one does.
  ##   `opener` stands before row, and last word of row opens next sentence where there is one.
  var seen: HashSet[string]  # Same words come from many rows, as pause parts them elsewhere.
  for row in lattice.rows(source, sinks):
    var words = habits.words(lattice, row)
    if has_next:
      if words.len == 0: continue  # Row that takes next opener as noise joins two sentences.
      words.setLen words.high
    let sentence = (opener & words).join(" ")
    if seen.containsOrIncl(sentence) or not texts.isRead(sentence, is_open): continue
    if not words.anyIt(it.isErasing): return some(row)


func keptGrammar(
    habits: Habits, lattice: Lattice, likeliest: seq[Step], is_live: bool
): seq[Step] =
  ## Put likeliest row that parser reads in place of each sentence that it refuses.
  ##   Words that open sentences stay, so sentence stays where search put it.
  ##   Go from last sentence to first one, so steps before sentence keep their numbers.
  ##   Keep words and sentences that parser read, since two rows differ in few words.
  result = likeliest
  var
    text = ""
    owners: seq[int]  # Step that closes word of each byte.
  for at, step in likeliest:
    if not lattice.way(step).is_closing: continue
    if text.len > 0: text.add ' '
    text.add habits.name(lattice, lattice.places[step.place].word)
    while owners.len < text.len: owners.add at
  let sentences = text.sentences
  var texts: TextsKept
  for at in countdown(sentences.high, 0):
    let is_open = is_live and at == sentences.high
    if not sentences[at].is_faulty or texts.isRead(text[sentences[at].span], is_open): continue

    # Bound sentence by word that opens it, and by one that opens next sentence.
    let
      opening = owners[sentences[at].span.a]
      word = habits.name(lattice, lattice.places[result[opening].place].word)
      first = if word.isOpening: opening + 1 else: opening
      source = if first == 0: PLACE_START else: result[first-1].place
      has_next = at < sentences.high
      last = if has_next: owners[sentences[at+1].span.a] else: result.high
      sinks =
        if has_next: @[result[last].place]
        else: toSeq(0..lattice.places.high).filterIt(
          lattice.places[it].at == lattice.places[^1].at
        )
      row = habits.rowRead(
        texts, lattice, (if word.isOpening: word else: ""), source, sinks, has_next, is_open
      )
    if row.isSome: result = result[0..<first] & row.get & result[last+1..^1]



#[ Guesses ]#

func plus(a, b: float): float =
  ## Add two chances by their logarithms.
  let (most, least) = (max(a, b), min(a, b))
  if least == -Inf: most else: most + ln(1 + exp(least - most))


func chances(lattice: Lattice): Table[(int, int), seq[tuple[first: int, chance: float]]] =
  ## Give chance of each word that ends before each mark, by mark where it starts.
  ##   Sum all rows up to each place, and from it to end of speech.
  ##   Sums are logarithms, so chance of long speech stays above zero.
  template places: untyped = lattice.places  # `let` would copy them all.
  var before, after = newSeqWith(places.len, -Inf)
  before[PLACE_START] = 0
  for at, place in places:
    for way in place.arrivals:
      before[at] = plus(before[at], before[way.origin] - lattice.weightStep(way))
    if place.at == places[^1].at: after[at] = 0
  for at in countdown(places.high, 0):
    for way in places[at].arrivals:
      after[way.origin] = plus(after[way.origin], after[at] - lattice.weightStep(way))

  # Give each word its chance by where it ends.
  for at, place in places:
    for way in place.arrivals:
      if not way.is_closing: continue
      let chance = before[way.origin] - lattice.weightStep(way) + after[at]
      result.mgetOrPut((place.word, place.at), @[]).add(
        (places[way.origin].at, exp(chance - after[PLACE_START]))
      )


func guesses*(habits: Habits, heard: string, is_live = false): seq[Guess] =
  ## Give likeliest row of words for text heard that parser reads, in order of speech.
  ##   Set `is_live` while speech goes on, so that last sentence can lack its end.
  ##   Give likeliest row of all for sentence where parser reads no likely one.
  ##   Show person each word under `CHANCE_SURE`, since most of those are wrong.
  ##     Word that only grammar asks for is nearly always among them, but no law holds that.
  let marks = heard.toMarks
  if marks.len == 0: return
  let
    lattice = habits.search(marks)
    chances = lattice.chances
  for step in habits.keptGrammar(lattice, lattice.likeliest, is_live):
    template place: untyped = lattice.places[step.place]
    let way = lattice.way(step)
    if not way.is_closing: continue

    # Sum chance of word wherever its first sound stands.
    let
      first = lattice.places[way.origin].at
      length = place.at - first
    var chance = 0.0
    for stop in place.at - length .. place.at + length:
      for other in chances.getOrDefault((place.word, stop)):
        let common = min(place.at, stop) - max(first, other.first)
        if 2 * common >= max(length, stop - other.first): chance += other.chance
    let
      start = marks[min(first, marks.high)].span.a
      stop = if length > 0: marks[place.at-1].span.b else: start - 1
    result.add Guess(
      word: habits.name(lattice, place.word), span: start..stop,
      chance: min(100, int(grained(100 * chance)))
    )


func toText*(guesses: openArray[Guess]): string = guesses.mapIt(it.word).join(" ")
  ## Write guessed words as text, with one space between two.
