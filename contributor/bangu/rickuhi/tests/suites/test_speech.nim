## Hold words that search gives back for text that listener wrote.
##   No authority numbers these laws, so suites take names of behaviour.
##   `speaker.nim` speaks texts of corpora, and blurs their sounds.
##     Habits come from other corpora than speech, so search knows no sentence that it hears.
##     Cost: floors hold for that speaker alone. `PROVENANCE.md` gives figures of real recordings.
##   Not covered: row that search loses since it keeps `PATHS_MOST` paths alone.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[math, options, random, sequtils, strutils, unicode, unittest]

import ricysoho
import ricysoho/lists/gismu

import ../../src/rickuhi
import ../../src/rickuhi/repairs
import ./speaker


const  #  Fix floors under what comes back.
  SPEECHES_CAPITAL = 40  ## Read as many speeches again without capitals.
  TEXTS_NOISE = 40  ## Read as many rows of random letters.
  LETTERS_NOISE = 40  ## Bound length of each.
  LETTERS_NAME = 100  ## Fix length of rows that hold no word of lojban.
  COUNT_WORDS_LEAST = 1500  ## Require as many words spoken.
  SHARE_CLEAR_LEAST = 92  ## Require as many words of clear speech, in percent; run gave 93.1.
    ##   Rest are mostly names and compounds that no list and no other corpus holds.
  SHARE_BACK_LEAST = 73  ## Require as many words of blurred speech; run gave 74.8.
  SHARE_BACK_GUESSED_LEAST = 82  ## Require as many where listener guesses; run gave 83.0.
  LETTERS_WORD_MOST = 40  ## Bound length of word that search builds from noise.
  CHANCE_BESIDE_LEAST = 95  ## Require as much for word whose mark can be no vowel; run gave 97.
  POWER_TEXTS_MOST = 6  ## Give word in up to `2^6` texts, until habits beat sound heard.
  ENDS_SHARE = 40  ## Take one gismu of about as many, since each takes habits of its own.
  POINTS_CHANCE_MOST = 5  ## Bound gap of mean chance and share of right words; run gave 1.0.
  LETTERS_LEFT_MOST = 10  ## Bound letters after last word, whose sounds search can take as added.
  SHARE_RIGHT_LEAST = 92  ## Require as many right ones among sure words; run gave 94.4.
  SHARE_SURE_LEAST = 62  ## Require as many sure words for words spoken; run gave 63.8.
  SHARE_REFUSED_MOST = 14  ## Bound sentences that parser refuses, in percent; run gave 11.6.
    ##   Likeliest row alone gave 49.
  COUNT_SENTENCES_LEAST = 150  ## Require as many guessed sentences; run gave 164.


type Tally = tuple[words, back, sure, right: int]
  ## Define count of words said, of those that come back, and of sure words with right ones.


func kept(said, given: openArray[string]): seq[bool] =
  ## Tell which words given stand in words said, in same order, as many as can.
  var lengths = newSeqWith(said.len + 1, newSeq[int](given.len + 1))
  for i in countdown(said.high, 0):
    for j in countdown(given.high, 0):
      lengths[i][j] =
        if said[i] == given[j]: lengths[i+1][j+1] + 1 else: max(lengths[i+1][j], lengths[i][j+1])
  result = newSeq[bool](given.len)
  var i, j = 0
  while i < said.len and j < given.len:
    if said[i] == given[j]:
      result[j] = true
      inc i
      inc j
    elif lengths[i+1][j] >= lengths[i][j+1]: inc i
    else: inc j


func tally(speeches: openArray[Speech], guesses: openArray[seq[Guess]]): Tally =
  ## Count what guesses give back of speeches.
  for at, row in guesses:
    let kept = speeches[at].words.kept(row.mapIt(it.word))
    result.words += speeches[at].words.len
    result.back += kept.countIt(it)
    for number, guess in row:
      if guess.chance < CHANCE_SURE: continue
      inc result.sure
      if kept[number]: inc result.right


let  #  Hold habits and guesses once, since search is slow part of suite.
  HABITS = texts(["CLL", "Wikipedia"]).initHabits
  SPEECHES = speeches(is_blurred = true)
  GUESSES = SPEECHES.mapIt(HABITS.guesses(it.heard))



suite "Words of speech":
  test "Clear speech gives its words back":
    var count, count_back = 0
    for (words, heard) in speeches(is_blurred = false):
      count += words.len
      count_back += words.kept(HABITS.guesses(heard).mapIt(it.word)).countIt(it)
    checkpoint $count_back & " back of " & $count
    check count >= COUNT_WORDS_LEAST
    check 100 * count_back >= SHARE_CLEAR_LEAST * count


  test "Blurred speech gives most words back, and sure ones are right":
    let tally = SPEECHES.tally(GUESSES)
    checkpoint $tally
    check tally.words >= COUNT_WORDS_LEAST
    check 100 * tally.back >= SHARE_BACK_LEAST * tally.words
    check 100 * tally.right >= SHARE_RIGHT_LEAST * tally.sure
    check 100 * tally.sure >= SHARE_SURE_LEAST * tally.words


  test "Each guess is word to parser, on letters of its own, in order":
    for at, guesses in GUESSES:
      var stop = -1
      for guess in guesses:
        check guess.word.readWord.toTerminal.isSome
        check guess.chance in 0..100
        check guess.span.a > stop or guess.span.len == 0
        check guess.span.b < SPEECHES[at].heard.len
        stop = max(stop, guess.span.b)


  test "Search goes on to end of speech, past names that it cannot read":
    # Name crowds words out where compounds have no bound, and row then ends at name.
    for at, guesses in GUESSES:
      check SPEECHES[at].heard.len - guesses[^1].span.b <= LETTERS_LEFT_MOST
    var random = initRand(SEED)
    for _ in 1..TEXTS_NOISE:
      let heard = newSeqWith(LETTERS_NAME, random.sample("bcdfgjklmnprstvxzaeiou,?")).join
      check heard.len - HABITS.guesses(heard)[^1].span.b <= LETTERS_LEFT_MOST


  test "Capitals change nothing, since listener finds stress too seldom":
    for at in 0..<SPEECHES_CAPITAL:
      check HABITS.guesses(SPEECHES[at].heard.toLowerAscii) == GUESSES[at]


  test "Syllables that listener marks give words of real recordings":
    check HABITS.guesses("MI,na,??im,pei.").mapIt(it.word)[0..2] == @["mi", "na", "jimpe"]
    check HABITS.guesses("ma,stu,zi,lo,VIM,ku'a").mapIt(it.word) ==
        @["ma", "stuzi", "lo", "vimku'a"]


  test "Chance of words matches share of right ones":
    var sum, count, count_right = 0
    for at, guesses in GUESSES:
      let kept = SPEECHES[at].words.kept(guesses.mapIt(it.word))
      count += guesses.len
      count_right += kept.countIt(it)
      for guess in guesses: sum += guess.chance
    checkpoint "mean chance " & $(sum / count) & ", right " & $(100 * count_right / count)
    check abs(sum - 100 * count_right) <= POINTS_CHANCE_MOST * count


  test "Compound that no list holds comes back, with each hyphen":
    let habits = initHabits([])
    for (heard, word) in [
      ("lo,GEN,vla", "genvla"), ("lo,GER,ny,kla", "gernykla"), ("lo,CA,ky,JDI,ka", "cakyjdika")
    ]:
      check habits.guesses(heard).mapIt(it.word) == @["lo", word]


  test "Row of noise makes no endless word, and no endless search":
    for noise in ["nr", "x", "kla,"]:
      for guess in HABITS.guesses(noise.repeat(LETTERS_NAME)):
        check guess.word.len <= LETTERS_WORD_MOST


  test "Text without sound gives no word":
    for heard in ["", " ", ".", ",", ".,. .", "8", "\n", "w"]:
      check HABITS.guesses(heard).len == 0


  test "Letters at random give words within text, and never fail":
    let letters = "aeiouy'bcdfgjklmnprstvxz???¿¿¿,,,..hqw ".toRunes.mapIt($it) &
        @["\xC3", "\xA9"]
    var random = initRand(SEED)
    for _ in 1..TEXTS_NOISE:
      var heard = ""
      for _ in 1..random.rand(LETTERS_NOISE): heard.add random.sample(letters)
      for guess in HABITS.guesses(heard):
        check guess.span.a in 0..heard.high
        check guess.span.b in -1..heard.high



suite "Guess for unclear sound":
  let habits = initHabits([])


  test "Speech with guesses gives more words back than speech with none":
    let
      speeches = speeches(is_blurred = true, is_guessed = true)
      tally = speeches.tally(speeches.mapIt(HABITS.guesses(it.heard)))
    checkpoint $tally
    check tally.words >= COUNT_WORDS_LEAST
    check tally.back > SPEECHES.tally(GUESSES).back
    check 100 * tally.back >= SHARE_BACK_GUESSED_LEAST * tally.words
    check 100 * tally.right >= SHARE_RIGHT_LEAST * tally.sure


  test "Each sound guessed gives its word":
    for vowel in "aeiou":
      check habits.guesses("e'¿" & vowel & "?").mapIt(it.word) == @["e'" & vowel]
    for word in ["nai", "rau", "rei", "coi"]:
      check habits.guesses(word[0] & "¿" & word[1..^1] & "?").mapIt(it.word) == @[word]
    # Speech goes on here, since no sentence ends at `ga`, `ka`, `la` or `sa`.
    for consonant in "bcdfgjklmnprstvxz":
      check habits.guesses("¿" & consonant & "?a", is_live = true).mapIt(it.word) ==
          @[consonant & "a"]


  test "Texts overrule wrong guess, of vowel for consonant too":
    let habits = initHabits(["lo gerna cu cmalu", "mi viska lo gerna"])
    for guess in ["a", "e", "n", "t", "ai"]:
      check habits.guesses("l¿" & guess & "?,GER,na").mapIt(it.word) == @["lo", "gerna"]


  test "Guess ends at its `?`, and sounds after it are clear":
    for (word, first, rest) in [("ko'a", "k", "o'a"), ("nai", "n", "ai"), ("do", "d", "o")]:
      let
        guesses = habits.guesses("¿" & first & "?" & rest)
        guesses_all = habits.guesses("¿" & first & rest & "?")
      check guesses.mapIt(it.word) == @[word]
      check guesses[0].chance > guesses_all.mapIt(if it.word == word: it.chance else: 0).max


  test "Guess yields to texts later than bare mark, and sooner than letter outside signs":
    var counts: array[3, int]  # Texts with `e'u` that make it likeliest word.
    for at, heard in ["e'?", "e'¿e?", "e'e?"]:
      for power in 0..POWER_TEXTS_MOST:
        let habits = initHabits(newSeqWith(2^power, "e'u"))
        if habits.guesses(heard).mapIt(it.word) != @["e'u"]: continue
        counts[at] = 2^power
        break
    checkpoint $counts
    check counts[0] in 1..<counts[1]
    check counts[1] < counts[2]


  test "Mark with no guess reads same with `¿` and without":
    for at in 0..<SPEECHES_CAPITAL:
      let guesses = HABITS.guesses(SPEECHES[at].heard.replace("?", "¿?"))
      check guesses.mapIt((it.word, it.chance)) == GUESSES[at].mapIt((it.word, it.chance))


  test "Guess of letter that lojban lacks is no guess":
    for letter in ["h", "q", "w", "\xC3\xA9"]:
      for parts in [("", ",mi"), ("mi,", ",do"), ("mi,kl", ",ma"), ("mi.", "")]:
        let
          guesses = HABITS.guesses(parts[0] & "¿" & letter & "?" & parts[1])
          guesses_none = HABITS.guesses(parts[0] & "¿?" & parts[1])
        check guesses.mapIt((it.word, it.chance)) == guesses_none.mapIt((it.word, it.chance))


  test "Neighbours share one pair of signs, or have one each":
    for (shared, own) in [
      ("MI,na,¿dj?im,pei", "MI,na,¿d?¿j?im,pei"), ("¿ko?", "¿k?¿o?"),
      ("mi,k¿la,m?a", "mi,k¿l?¿a?,¿m?a"), ("mi.¿e.d?o", "mi.¿e?.¿d?o"),
    ]:
      check HABITS.guesses(shared).mapIt((it.word, it.chance)) ==
          HABITS.guesses(own).mapIt((it.word, it.chance))


  test "Bare mark beside guessed vowel is consonant, and beside guessed consonant is vowel":
    # Syllable holds one vowel, so mark of either kind would take chance from word.
    for word in ["la", "le", "lo"]:
      let habits = initHabits([word & " gerna"])
      for heard in ["?¿" & word[1] & "?", "¿l??"]:
        let guesses = habits.guesses(heard & ",GER,na")
        check guesses.mapIt(it.word) == @[word, "gerna"]
        checkpoint heard & $guesses
        check guesses[0].chance >= CHANCE_BESIDE_LEAST


  test "Word spans signs of its guesses":
    for heard in ["e'¿e?", "¿e?'e", "¿e'e?", "e'¿?", "¿e?'¿?", "¿k,la,ma?"]:
      let guesses = habits.guesses(heard)
      check guesses.len == 1
      check guesses[0].span == 0..heard.high



suite "Grammar of guessed words":
  # Texts put `li` after `klama`, and `li` takes number, so parser refuses `li zarci`.
  let habits = initHabits(["mi klama li", "do klama li", "ko klama li", "lo zarci"])


  test "Parser refuses few of guessed sentences":
    var count, count_refused = 0
    for guesses in GUESSES:
      for sentence in guesses.toText.sentences:
        inc count
        count_refused += ord(sentence.is_faulty)
    checkpoint $count_refused & " refused of " & $count
    check count >= COUNT_SENTENCES_LEAST
    check 100 * count_refused <= SHARE_REFUSED_MOST * count


  test "Word that parser takes stands in for likelier one that it refuses":
    let guesses = habits.guesses("mi,KLA,ma,l?,ZAR,ci")
    check habits.guesses("mi,KLA,ma,l?", is_live = true).mapIt(it.word) == @["mi", "klama", "li"]
    check guesses.mapIt(it.word) == @["mi", "klama", "lo", "zarci"]
    check guesses[2].chance < CHANCE_SURE
    check guesses[2].span == 10..11
    # Live sentence can lack its end alone, so word in its middle gives way too.
    check habits.guesses("mi,KLA,ma,l?,ZAR,ci", is_live = true) == guesses


  test "Other sentences stay, whatever word opens them":
    for (first, last) in [("i", "i"), ("ni'o", "no'i"), ("i", "ni'o")]:
      let guesses = habits.guesses(
        "do,KLA,ma." & first & ",mi,KLA,ma,l?,ZAR,ci." & last & ",do,KLA,ma"
      )
      check guesses.mapIt(it.word) ==
          @["do", "klama", first, "mi", "klama", "lo", "zarci", last, "do", "klama"]


  test "Sentence reads with word that opens it":
    # `bo` stands after `.i` alone, and speech can start with both.
    check not "bo do klama lo zarci".readText.is_read
    check habits.guesses("i,bo,do,KLA,ma,l?,ZAR,ci").mapIt(it.word) ==
        @["i", "bo", "do", "klama", "lo", "zarci"]
    # Nothing opens first sentence here, so row with `bo` never reads.
    let guesses = habits.guesses("bo,do,KLA,ma,l?,ZAR,ci")
    check guesses.toText.readText.is_read
    check guesses[0].word != "bo"


  test "Each refused sentence gets row of its own":
    let guesses = habits.guesses("mi,KLA,ma,l?,ZAR,ci.i,do,KLA,ma,l?,ZAR,ci")
    check guesses.mapIt(it.word) ==
        @["mi", "klama", "lo", "zarci", "i", "do", "klama", "lo", "zarci"]


  test "Refused sentence between two same openers leaves both":
    # Row can take each sound there as one that nobody said, and then it holds no word.
    let habits = initHabits(
      ["mi klama le zarci i le gerna cu cmalu i mi viska le gerna i le zarci cu barda",
        "i mi klama i do klama"]
    )
    for is_live in [false, true]:
      let words = habits.guesses("mi,klama.i,¿le?¿i?,,mi", is_live).mapIt(it.word)
      check words[0..2] == @["mi", "klama", "i"]
      check words[^2..^1] == @["i", "mi"]
      check words.len > 5


  test "Clear speech that grammar refuses stays as said":
    check habits.guesses("mi,KLA,ma,li,ZAR,ci").mapIt(it.word) == @["mi", "klama", "li", "zarci"]
    # Limit counts from likeliest end of speech, where last sound may be none that anybody said.
    let habits = initHabits(["mi klama ba'e", "do klama le se", "lo zarci cu barda", "mi na jimpe"])
    check habits.guesses("vau,na,ZAR,ci,??")[0].word == "vau"


  test "No word that erases other one hides fault":
    # Row with `si` reads, since `si` takes `le` out, and no other likely row does.
    let habits = initHabits(["klama le se", "klama le se", "klama le si"])
    check "mi klama le si".readText.is_read
    check habits.guesses("mi,KLA,ma,le,s?").mapIt(it.word) == @["mi", "klama", "le", "se"]
    # Length of sentence changes nothing.
    let guesses = habits.guesses("do,ca,BAJ,ra,ko'a,ko'e,ko'i,ko'o,KLA,ma,le,s?")
    check guesses.mapIt(it.word)[^3..^1] == @["klama", "le", "se"]


  test "Live speech can stop before its sentence ends":
    for (heard, words) in [
      ("mi,KLA,ma,l?", @["mi", "klama", "li"]), ("do,KLA,ma.i,mi,KLA,ma,l?",
      @["do", "klama", "i", "mi", "klama", "li"])
    ]:
      check habits.guesses(heard, is_live = true).mapIt(it.word) == words
      check habits.guesses(heard).toText.readText.is_read
    # Parser gives reason of its own where speech stops after word that takes another one.
    for (word, heard) in [("zo", "z?"), ("ba'e", "ba,'?"), ("sa", "s?")]:
      let habits = initHabits(["mi cusku " & word, "do cusku " & word])
      check habits.guesses("mi,CUS,ku," & heard, is_live = true)[^1].word == word
      check habits.guesses("mi,CUS,ku," & heard)[^1].word != word


  test "Sentence before end of live speech is whole":
    let guesses = habits.guesses("mi,KLA,ma,l?.i,do,KLA,ma", is_live = true)
    check guesses.toText.readText.is_read



suite "Habits":
  var random = initRand(SEED)


  test "Unclear sound becomes word that texts put there":
    for word in ["lo", "le", "la"]:
      let habits = initHabits([word & " gerna cu cmalu", "mi viska " & word & " gerna"])
      check habits.guesses("l?,GER,na").mapIt(it.word) == @[word, "gerna"]


  test "Chance falls where other word sounds alike":
    let (clear, unclear) = (HABITS.guesses("lo,GER,na"), HABITS.guesses("l?,GER,na"))
    check clear[0].chance > unclear[0].chance
    check clear[1].word == unclear[1].word


  test "Order of words decides between words that sound alike":
    let habits = initHabits(["mi klama", "mi klama", "do krama", "do krama"])
    check habits.guesses("mi,K?A,ma").mapIt(it.word) == @["mi", "klama"]
    check habits.guesses("do,K?A,ma").mapIt(it.word) == @["do", "krama"]


  test "Word that ends each of its texts still takes any word after it":
    # Weight of no follower was infinite once, so search put false word in its place.
    for entry in LIST_GISMU:
      if entry.word.len != 5 or entry.word.readWord.toTerminal.isNone: continue
      if random.rand(ENDS_SHARE) > 0: continue
      let
        words = @["mi", entry.word, "i", "mi", entry.word]
        habits = initHabits(newSeqWith(3, "mi " & entry.word))
      check habits.guesses(words.speak(random, false)).mapIt(it.word) == words


  test "Part of compound that texts use often wins over rare one":
    # Without texts, `selkla` is as likely as each other compound, and any of them can come first.
    let
      texts = ["lo selgerna cu selvalsi", "lo selzarci cu selbajra", "lo selpinxe cu selcitka"]
      guesses = initHabits(texts).guesses("lo,s?l,kla")
      guesses_none = initHabits([]).guesses("lo,s?l,kla")
    check guesses[1].word == "selkla"
    check guesses[1].chance > 2 * guesses_none.mapIt(if it.word == "selkla": it.chance else: 0).max


  test "Unclear sound alone in its syllable is vowel":
    # Other reading makes it consonant of word beside it, and so takes chance from each word.
    let guesses = initHabits([]).guesses("mi,?,do")
    check guesses.mapIt(it.word) == @["mi", "do"]
    check guesses.allIt(it.chance > 50)


  test "Quotation of other language counts no word, and text goes on after it":
    let
      habits = initHabits(["mi cusku zoi gy. le the le gy. lo gerna", "la'o gy. le gy. lo gerna"])
      without = initHabits(["mi cusku zoi gy", "gy lo gerna", "la'o gy", "gy lo gerna"])
    check habits.guesses("l?,GER,na")[0].word == "lo"
    check habits.guesses("l?,GER,na") == without.guesses("l?,GER,na")


  test "Search needs no text":
    check initHabits([]).guesses("lo,GER,na,cu,CMA,lu").mapIt(it.word) ==
        @["lo", "gerna", "cu", "cmalu"]
